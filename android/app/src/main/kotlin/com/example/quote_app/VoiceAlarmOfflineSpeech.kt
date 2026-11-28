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
        """["闹钟 助手","关闭 闹钟","暂停 播报","[unk]"]""") else Recognizer(acousticModel, 16000f)
      decoder.use { it.setWords(true); block(it) }
    } finally { release() }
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

  private val hanBoundary = Regex("""(?<=\p{IsHan})\s+(?=\p{IsHan})""")
  fun text(json: String, final: Boolean): String =
    JSONObject(json).optString(if (final) "text" else "partial").replace(hanBoundary, "").trim()
}

/** Independent wake grammar sees the same PCM as the selected provider, before its VAD/network.
 * It can only open a listening turn. It never transcribes questions or executes commands. */
internal class VoiceAlarmWakeDetector(private val context: Context,
                                     private val onWake: (VoiceAlarmFrameStamp) -> Unit,
                                     private val onError: (Throwable) -> Unit) : AutoCloseable {
  private data class Audio(val pcm: ByteArray, val stamp: VoiceAlarmFrameStamp, val sequence: Long)
  private val frames = ArrayBlockingQueue<Audio>(100)
  private var sequence = 0L
  @Volatile private var stopped = false
  private var worker: Thread? = null

  // Called by the sole microphone reader with an immutable frame. Never block the recorder.
  @Synchronized fun offer(pcm: ByteArray, before: VoiceAlarmFrameStamp, after: VoiceAlarmFrameStamp) {
    val number = ++sequence
    if (stopped || after.output != "voice" || before.spokenEpoch != after.spokenEpoch ||
        before.windowId != after.windowId || after.playback.active.isEmpty()) return
    val frame = Audio(pcm, after, number)
    if (!frames.offer(frame)) { frames.clear(); frames.offer(frame) }
    if (worker == null) worker = Thread(::run, "voice-alarm-local-wake").apply { isDaemon = true; start() }
  }

  private fun run() {
    try {
      VoiceAlarmOfflineSpeech.decode(context, wakeOnly = true) { decoder ->
        val wake = VoiceAlarmWakeDecoder(decoder)
        while (!stopped) {
          val frame = frames.take()
          if (wake.accept(frame.pcm, frame.stamp, frame.sequence)) onWake(frame.stamp)
        }
      }
    } catch (_: InterruptedException) {
      // Owner released the microphone.
    } catch (e: Exception) { if (!stopped) onError(e) }
      catch (e: LinkageError) { if (!stopped) onError(e) }
    finally { stopped = true; frames.clear() }
  }

  @Synchronized override fun close() { stopped = true; frames.clear(); worker?.interrupt() }
}

internal class VoiceAlarmWakeDecoder(private val decoder: Recognizer) {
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
      hits = 0
      fired = false
    }
    window = stamp.windowId
    spokenEpoch = stamp.spokenEpoch
    lastSequence = sequence
    if (fired) return false
    val final = decoder.acceptWaveForm(pcm, pcm.size)
    partialBytes += pcm.size
    if (!final && partialBytes < 5120) return false
    partialBytes = 0
    val result = JSONObject(if (final) decoder.result else decoder.partialResult)
    val detected = VoiceAlarmWakePhrase.containsTokens(result.optString(if (final) "text" else "partial"))
    hits = if (detected) hits + 1 else 0
    val words = result.optJSONArray("result")
    val confident = final && words != null && (1 until words.length()).any { i ->
      val a = words.getJSONObject(i - 1)
      val b = words.getJSONObject(i)
      a.optString("word") == "闹钟" && b.optString("word") == "助手" &&
        minOf(a.optDouble("conf"), b.optDouble("conf")) >= 0.85
    }
    fired = detected && (hits >= 2 || confident) && VoiceAlarmWakePhrase.absentFrom(stamp.playback)
    if (final) hits = 0
    return fired
  }
}
