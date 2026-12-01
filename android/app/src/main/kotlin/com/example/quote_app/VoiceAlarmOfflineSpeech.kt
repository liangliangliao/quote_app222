package com.example.quote_app

import android.content.Context
import org.json.JSONObject
import org.vosk.Model
import org.vosk.Recognizer
import java.io.File
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.util.concurrent.ArrayBlockingQueue
import java.util.zip.ZipInputStream

/** Both decoders share the immutable acoustic model. The last worker releases native memory. */
internal object VoiceAlarmOfflineSpeech {
  private const val MODEL = "vosk-model-small-cn-0.22"
  private var model: Model? = null
  private var users = 0

  @Synchronized private fun acquire(context: Context): Model {
    val loaded = model ?: Model(modelDirectory(context).absolutePath).also { model = it }
    users++
    return loaded
  }

  @Synchronized private fun release() {
    if (--users == 0) { model?.close(); model = null }
  }

  fun decode(context: Context, wakeOnly: Boolean = false, block: (Recognizer) -> Unit) {
    val acousticModel = acquire(context)
    try {
      val decoder = if (wakeOnly) Recognizer(acousticModel, 16000f,
        """["闹钟 助手","关闭 闹钟","不要 关闭 闹钟","别 关闭 闹钟","怎么 关闭 闹钟","暂停 播报","[unk]"]""") else Recognizer(acousticModel, 16000f)
      decoder.use { it.setWords(true); block(it) }
    } finally { release() }
  }

  /** Decode every retained sample, including all endpoints and the final unfinished segment. */
  fun transcribe(context: Context, pcm: ByteArray, requireConfidentWords: Boolean = false): String {
    val result = decodeRecording(context, pcm, commandGrammar = false, requireConfidentWords = requireConfidentWords)
    return result.takeIf(VoiceAlarmSpeechPolicy::isUsableTranscript).orEmpty()
  }

  fun confirmStop(context: Context, pcm: ByteArray): Boolean =
    Regex("(?:关闭闹钟){1,3}").matches(decodeRecording(context, pcm, true))

  private fun decodeRecording(context: Context, pcm: ByteArray, commandGrammar: Boolean,
                              requireConfidentWords: Boolean = false): String {
    var transcript = ""
    decode(context, wakeOnly = commandGrammar) { recognizer ->
      fun words(json: String): String {
        val heard = text(json, true)
        if (requireConfidentWords && heard.isNotEmpty() && weakFinal(json)) return "[unk]"
        if (commandGrammar && heard.isNotEmpty()) {
          val scores = JSONObject(json).optJSONArray("result") ?: return "[unk]"
          if (scores.length() == 0 || (0 until scores.length()).any {
              (scores.optJSONObject(it)?.optDouble("conf") ?: 0.0) !in 0.85..1.0
            }) return "[unk]"
        }
        return heard
      }
      val frame = ByteArray(3200)
      var offset = 0
      while (offset < pcm.size) {
        if (Thread.currentThread().isInterrupted) throw InterruptedException()
        val count = minOf(frame.size, pcm.size - offset)
        pcm.copyInto(frame, 0, offset, offset + count)
        if (recognizer.acceptWaveForm(frame, count)) {
          transcript = VoiceAlarmSpeechPolicy.appendSegment(transcript, words(recognizer.result))
        }
        offset += count
      }
      transcript = VoiceAlarmSpeechPolicy.appendSegment(transcript, words(recognizer.finalResult))
    }
    return transcript
  }

  private fun modelDirectory(context: Context): File {
    val root = context.createDeviceProtectedStorageContext().noBackupFilesDir
    val target = File(root, MODEL)
    if (target.isDirectory) return target
    val temp = Files.createTempDirectory(root.toPath(), "alarm-model-").toFile()
    try {
      ZipInputStream(context.assets.open("voice_alarm/$MODEL.zip").buffered()).use { zip ->
        while (true) {
          val entry = zip.nextEntry ?: break
          require(entry.name.startsWith("$MODEL/"))
          val relative = entry.name.removePrefix("$MODEL/")
          if (relative.isEmpty()) continue
          val file = File(temp, relative)
          require(file.canonicalPath.startsWith(temp.canonicalPath + File.separator))
          if (entry.isDirectory) file.mkdirs() else {
            file.parentFile?.mkdirs()
            file.outputStream().buffered().use { zip.copyTo(it) }
          }
        }
      }
      Files.move(temp.toPath(), target.toPath(), StandardCopyOption.ATOMIC_MOVE)
      return target
    } finally { if (temp.exists()) temp.deleteRecursively() }
  }

  // Missing word scores are common. Only flag a multiword result when a majority
  // of its scored words are weak, so a single name cannot reject an entire question.
  fun weakFinal(json: String): Boolean {
    val words = JSONObject(json).optJSONArray("result") ?: return false
    val scores = (0 until words.length()).mapNotNull { index ->
      words.optJSONObject(index)?.optDouble("conf")?.takeIf { it in 0.0..1.0 }
    }
    if (scores.size in 1..2) return scores.all { it < 0.55 }
    return scores.size >= 3 && scores.count { it < 0.55 } * 2 > scores.size
  }

  private val hanBoundary = Regex("""(?<=\p{IsHan})\s+(?=\p{IsHan})""")
  fun text(json: String, final: Boolean): String =
    JSONObject(json).optString(if (final) "text" else "partial").replace(hanBoundary, "").trim()
}

/** Independent wake grammar sees the same PCM as the selected provider, before its VAD/network.
 * A stop candidate also needs independent full-vocabulary verification on the retained PCM. */
internal class VoiceAlarmWakeDetector(private val context: Context,
                                     private val onWake: (VoiceAlarmFrameStamp) -> Unit,
                                     private val onReady: () -> Unit,
                                     private val onError: (Throwable) -> Unit,
                                     private val onStopCandidate: (VoiceAlarmFrameStamp) -> Unit = {},
                                     private val onVerifiedStop: (VoiceAlarmFrameStamp) -> Unit = {},
                                     private val onStopCheck: (String, Boolean) -> Unit = { _, _ -> }) : AutoCloseable {
  private data class Audio(val pcm: ByteArray, val stamp: VoiceAlarmFrameStamp, val sequence: Long, val stable: Boolean)
  private val frames = ArrayBlockingQueue<Audio>(600) // 12 s for the cold model load on slower phones
  private var sequence = 0L
  @Volatile private var stopped = false
  private val worker = Thread(::run, "voice-alarm-local-wake").apply { isDaemon = true; start() }

  // Called by the sole microphone reader with an immutable frame. Never block the recorder.
  @Synchronized fun offer(pcm: ByteArray, before: VoiceAlarmFrameStamp, after: VoiceAlarmFrameStamp) {
    val number = ++sequence
    if (stopped || before.windowId != after.windowId) return
    val frame = Audio(pcm, after, number, VoiceAlarmWakePhrase.admits(before, after))
    if (!frames.offer(frame)) { frames.clear(); frames.offer(frame) }
  }

  private fun run() {
    try {
      VoiceAlarmOfflineSpeech.decode(context, wakeOnly = true) { decoder ->
        val history = ArrayDeque<ByteArray>()
        var historyBytes = 0
        var previous: Audio? = null
        var candidate: VoiceAlarmFrameStamp? = null
        var lastRef: VoiceAlarmPlaybackReference.Snapshot? = null
        var stopAllowed = true
        var trailingBytes = 0
        val wake = VoiceAlarmWakeDecoder(decoder) { stamp ->
          if (candidate == null && VoiceAlarmCommands.stopAbsentFrom(stamp.playback)) {
            candidate = stamp
            trailingBytes = 0
            onStopCandidate(stamp)
          }
        }
        if (!stopped) onReady()
        while (!stopped) {
          val frame = frames.take()
          if (lastRef != frame.stamp.playback) {
            lastRef = frame.stamp.playback
            stopAllowed = VoiceAlarmCommands.stopAbsentFrom(frame.stamp.playback)
          }
          val last = previous
          previous = frame
          if (last == null || last.sequence + 1 != frame.sequence || last.stamp.windowId != frame.stamp.windowId ||
              !stopAllowed ||
              (frame.stamp.output == "voice" && last.stamp.spokenEpoch != frame.stamp.spokenEpoch)) {
            history.clear(); historyBytes = 0; candidate = null
          }
          history.addLast(frame.pcm)
          historyBytes += frame.pcm.size
          val pending = candidate
          if (pending == null) {
            while (historyBytes > 3 * 32000) historyBytes -= history.removeFirst().size
          } else {
            trailingBytes += frame.pcm.size
            if (trailingBytes >= 44800) {
              val recording = java.io.ByteArrayOutputStream(historyBytes)
              history.forEach { recording.write(it) }
              val words = VoiceAlarmOfflineSpeech.transcribe(context, recording.toByteArray())
              candidate = null
              val verified = VoiceAlarmCommands.verifiedRecordedStop(words, pending.playback)
              if (!stopped) {
                onStopCheck(words, verified)
                if (verified) onVerifiedStop(pending)
              }
            }
          }
          if (frame.stable && wake.accept(frame.pcm, frame.stamp, frame.sequence)) onWake(frame.stamp)
        }
      }
    } catch (_: InterruptedException) {
      // Owner released the microphone.
    } catch (e: Exception) { if (!stopped) onError(e) }
      catch (e: LinkageError) { if (!stopped) onError(e) }
    finally { stopped = true; frames.clear() }
  }

  @Synchronized override fun close() { stopped = true; frames.clear(); worker.interrupt() }
}

internal class VoiceAlarmWakeDecoder(private val decoder: Recognizer,
                                    private val onStopCandidate: (VoiceAlarmFrameStamp) -> Unit = {}) {
  private var stopHits = 0
  private var window = -1L
  private var spokenEpoch = -1L
  private var lastSequence = -1L
  private var partialBytes = 0
  private var hits = 0
  private var fired = false

  fun accept(pcm: ByteArray, stamp: VoiceAlarmFrameStamp, sequence: Long): Boolean {
    if (window != stamp.windowId || spokenEpoch != stamp.spokenEpoch || sequence != lastSequence + 1) {
      decoder.reset()
      partialBytes = 0
      stopHits = 0
      hits = 0
      fired = false
    }
    window = stamp.windowId
    spokenEpoch = stamp.spokenEpoch
    lastSequence = sequence
    val final = decoder.acceptWaveForm(pcm, pcm.size)
    if (fired) {
      if (final) { decoder.result; fired = false; hits = 0 }
      return false
    }
    partialBytes += pcm.size
    if (!final && partialBytes < 5120) return false
    partialBytes = 0
    val result = JSONObject(if (final) decoder.result else decoder.partialResult)
    val hypothesis = result.optString(if (final) "text" else "partial")
    val stopOnly = hypothesis.trim().removePrefix("[unk] ").trim() == "关闭 闹钟"
    stopHits = if (stopOnly) stopHits + 1 else 0
    if (stopOnly && stopHits == 1) onStopCandidate(stamp)
    if (final) stopHits = 0
    val detected = VoiceAlarmWakePhrase.containsTokens(hypothesis)
    hits = if (detected) hits + 1 else 0
    val words = result.optJSONArray("result")
    val confident = final && words != null && (1 until words.length()).any { i ->
      val a = words.getJSONObject(i - 1)
      val b = words.getJSONObject(i)
      a.optString("word") == "闹钟" && b.optString("word") == "助手" &&
        minOf(a.optDouble("conf"), b.optDouble("conf")) >= 0.85
    }
    fired = detected && (hits >= 2 || confident) && VoiceAlarmWakePhrase.absentFrom(stamp.playback)
    val notify = fired
    if (final) { hits = 0; fired = false }
    return notify
  }
}
