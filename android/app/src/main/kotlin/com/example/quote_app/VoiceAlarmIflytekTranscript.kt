package com.example.quote_app

import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.IOException

/** Rotate only the capture input on sustained digital silence. Outstanding transcriptions
 * and the current playback/window survive the handoff. */
internal class VoiceAlarmIflytekInputRecovery(initial: Profile = Profile.RECOGNITION) {
  enum class Profile { RECOGNITION, RAW, COMMUNICATION }
  var profile = initial
    private set
  private var attempts = 0
  private var nextAttemptAt = 0L

  fun rotate(now: Long, silenceBytes: Long): Boolean {
    if (!hasDigitalSilence(silenceBytes, 0) || now < nextAttemptAt) return false
    profile = when (profile) {
      Profile.RECOGNITION -> Profile.RAW
      Profile.RAW -> Profile.COMMUNICATION
      Profile.COMMUNICATION -> Profile.RECOGNITION
    }
    attempts++
    nextAttemptAt = now + if (attempts < 2) 3000L else 60000L
    return true
  }

  companion object {
    fun hasDigitalSilence(pcmReadBytes: Long, peak: Int): Boolean =
      pcmReadBytes >= 38400L && peak <= 2
  }
}

/** Keeps one continuous recording while the socket opens or its send cadence falls behind. */
internal class VoiceAlarmIflytekAudio : ByteArrayOutputStream() {
  data class Packet(val status: Int, val pcm: ByteArray)

  private val leadIn = ArrayDeque<ByteArray>()
  private var leadInBytes = 0
  private var leadInOutput = ""
  private val quietOnset = VoiceAlarmSpeechPolicy.StartWindow()
  private var spokenOnsetFrames = 0

  /** Keep first syllables locally. Do not run the provider on unqualified standby audio. */
  fun startOnVoice(pcm: ByteArray, output: String, voice: Boolean, nearEnd: Boolean): Boolean {
    if (output != leadInOutput) {
      leadIn.clear()
      leadInBytes = 0
      quietOnset.reset()
      spokenOnsetFrames = 0
      leadInOutput = output
    }
    if (output == "tail") return false
    leadIn.addLast(pcm)
    leadInBytes += pcm.size
    val leadInLimit = (if (output == "music") 240 else 480) * VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS
    while (leadInBytes > leadInLimit) leadInBytes -= leadIn.removeFirst().size
    val start = when (output) {
      "music" -> voice && nearEnd
      "voice" -> {
        spokenOnsetFrames = if (voice) spokenOnsetFrames + 1 else 0
        spokenOnsetFrames >= 2
      }
      else -> quietOnset.accept(voice)
    }
    if (!start) return false
    for (frame in leadIn) write(frame)
    leadIn.clear()
    leadInBytes = 0
    return true
  }

  fun nextSendAt(previousDue: Long, sentBytes: Int, now: Long): Long {
    // At normal cadence a packet is 40 ms. Drain the retained lead-in without
    // slipping another 20 ms each time a recorder callback arrives late.
    val interval = if (size() - sentBytes >= 5120) 20L else 40L
    return maxOf((previousDue.takeIf { it > 0L } ?: now) + interval, now + 1L)
  }

  companion object {
    fun allowsTranscript(evidence: VoiceAlarmCapture.Evidence): Boolean =
      evidence.spokenPlayback || evidence.quietSpeech ||
        (evidence.nearEndSpeech && evidence.playbackOverlap == VoiceAlarmConversationGate.PlaybackOverlap.MUSIC)

    fun shouldReportIncomplete(evidence: VoiceAlarmCapture.Evidence, draft: String): Boolean =
      evidence.quietSpeech && !evidence.spokenPlayback &&
        (!evidence.hasPlaybackOverlap || (draft.isNotBlank() && !evidence.isPlaybackEcho(draft)))
  }

  fun packet(offset: Int, finishing: Boolean): Packet? {
    val remaining = size() - offset
    if (remaining <= 0 || (!finishing && remaining < 2560)) return null
    val count = minOf(1280, remaining)
    val status = when {
      offset == 0 -> 0
      finishing && remaining == count -> 2
      else -> 1
    }
    return Packet(status, buf.copyOfRange(offset, offset + count))
  }
}

/** An early server final covers a prefix. Open a new stream for the unsent audio. */
internal object VoiceAlarmIflytekRecovery {
  data class Result(val text: String, val sentBytes: Int)
  class UntranscribedAudio(message: String) : IOException(message)

  fun verifyLocallyFirst(providerFinal: Boolean, draft: String): Boolean =
    providerFinal && !VoiceAlarmSpeechPolicy.isUsableTranscript(draft)

  private const val CHUNK_BYTES = 12 * 1000 * VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS
  private const val OVERLAP_BYTES = 400 * VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS
  private const val MIN_PROGRESS_BYTES = 800 * VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS

  // Called only after the retry supplied a final for this exact, previously uncovered interval.
  // A short endpoint noise spike may look voiced even when both decoders hear no more words.
  fun checkEmptyTail(pcm: ByteArray, voiced: Boolean, localDecode: (ByteArray) -> String): String {
    if (!voiced) return ""
    val words = localDecode(pcm)
    if (words.isBlank() && pcm.size > 32000) throw UntranscribedAudio("unresolved speech after provider final")
    return words
  }

  fun finish(pcm: ByteArray, prefix: Result, transcribe: (ByteArray) -> Result,
             merge: (String, String) -> String, recoverEmpty: (ByteArray) -> String): String {
    var text = prefix.text
    var covered = prefix.sentBytes.coerceIn(0, pcm.size)
    var attempts = 0
    while (covered < pcm.size && attempts++ < 8) {
      val overlap = if (text.isBlank()) 0 else OVERLAP_BYTES
      val start = (covered - overlap).coerceAtLeast(0)
      val end = minOf(start + CHUNK_BYTES, pcm.size)
      val result = transcribe(pcm.copyOfRange(start, end))
      val sentThrough = start + result.sentBytes.coerceIn(0, end - start)
      if (sentThrough < pcm.size && sentThrough - covered < MIN_PROGRESS_BYTES) {
        throw UntranscribedAudio("iFlytek ended before making progress on the unsent recording")
      }
      // Bytes accepted by the server are not proof that words in the new
      // interval were transcribed. Check only the unseen PCM, excluding overlap.
      val merged = merge(text, result.text)
      text = if (result.text.isBlank() || merged == text) {
        VoiceAlarmSpeechPolicy.appendSegment(text, recoverEmpty(pcm.copyOfRange(covered, sentThrough)))
      } else merged
      covered = sentThrough
    }
    if (covered < pcm.size) throw UntranscribedAudio("iFlytek retry did not cover all recorded speech")
    return text
  }
}

/** The IAT result envelope can terminate a stream without another word fragment. */
class VoiceAlarmIflytekTranscript {
  data class Update(val text: String, val code: Int, val sequence: Int, val correction: String, val complete: Boolean)

  private val transcript = VoiceAlarmTranscript()
  @Volatile var text = ""
    private set
  @Volatile var complete = false
    private set

  fun outcome(audioInterrupted: Boolean, voiceEndByte: Int, sentBytes: Int, transportFailure: String?,
              microphoneTimedOut: Boolean = false, quietSpeech: Boolean = false,
              speechExpected: Boolean = true): String = when {
    audioInterrupted -> "microphone_interrupted"
    complete && voiceEndByte > sentBytes -> "unsent_speech_tail"
    transportFailure != null -> transportFailure
    microphoneTimedOut -> "microphone_no_frames"
    !speechExpected && text.isBlank() -> "idle_no_words"
    !complete -> "missing_final"
    text.isBlank() && voiceEndByte > 0 && quietSpeech -> "empty_final_with_speech"
    text.isBlank() -> "empty_final"
    else -> "final"
  }

  @Synchronized fun accept(message: String): Update? {
    if (complete) return null
    val envelope = runCatching { JSONObject(message) }.getOrNull() ?: return null
    val code = envelope.optInt("code", -1)
    val data = envelope.optJSONObject("data")
    val result = data?.optJSONObject("result")
    val sequence = result?.optInt("sn", -1) ?: -1
    val correction = result?.optString("pgs", "").orEmpty()
    if (code == 0) {
      if (result != null && sequence >= 0) {
        val words = result.optJSONArray("ws")
        val fragment = buildString {
          for (i in 0 until (words?.length() ?: 0)) {
            val word = words?.optJSONObject(i)?.optJSONArray("cw")?.optJSONObject(0)?.optString("w", "").orEmpty()
            if (word.isNotBlank()) append(word)
          }
        }
        val range = if (correction == "rpl") replacement(result.opt("rg")) else null
        // A terminal envelope with no words must not erase an earlier fragment at the same sequence.
        if (fragment.isNotEmpty() || range != null) text = transcript.apply(sequence, fragment, range?.first, range?.last)
      }
      complete = data?.optInt("status", -1) == 2 || result?.optBoolean("ls", false) == true
    }
    return Update(text, code, sequence, correction, complete)
  }

  private fun replacement(raw: Any?): IntRange? {
    val numbers = when (raw) {
      is JSONArray -> if (raw.length() >= 2) listOf(raw.optInt(0, -1), raw.optInt(1, -1)) else emptyList()
      is String -> Regex("-?\\d+").findAll(raw).take(2).mapNotNull { it.value.toIntOrNull() }.toList()
      else -> emptyList()
    }
    if (numbers.size != 2 || numbers.any { it < 0 }) return null
    return minOf(numbers[0], numbers[1])..maxOf(numbers[0], numbers[1])
  }
}
