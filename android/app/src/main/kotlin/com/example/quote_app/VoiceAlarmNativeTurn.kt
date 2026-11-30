package com.example.quote_app

/** Switch once per alarm so cloud retries and the Android recognizer never share the microphone. */
internal class VoiceAlarmCloudRecovery {
  @Volatile var useSystem = false
    private set
  private var failures = 0

  fun failed(attempts: Int = 1): Boolean {
    failures += attempts
    if (failures >= 2) useSystem = true
    return useSystem
  }

  fun success() { failures = 0 }
}

/** Which Android engine can consume recorded PCM during this alarm. */
internal class VoiceAlarmRecordedInputs {
  enum class Engine { DEFAULT, ON_DEVICE }
  private val retryAt = mutableMapOf<Engine, Long>()

  fun next(now: Long, available: (Engine) -> Boolean): Engine? =
    Engine.entries.firstOrNull { now >= (retryAt[it] ?: 0L) && available(it) }

  fun result(engine: Engine, outcome: String, now: Long) {
    retryAt[engine] = when (outcome) {
      "android_pcm", "no_words", "low_confidence", "error_6", "error_7" -> 0L
      "input_not_consumed", "no_service", "error_12", "error_13" -> Long.MAX_VALUE
      else -> now + 30000L
    }
  }
}

/** A system recognizer owns its microphone until a terminal result/error, not onEndOfSpeech. */
class VoiceAlarmNativeTurn {
  var active = false; private set
  var ready = false; private set
  var hasSpeech = false; private set
  var awaitingFinal = false; private set
  private var speechEndedAt: Long? = null
  private var draft = ""
  private var corroborated = ""
  private var draftSince = 0L
  private var draftStable = false
  val hasDraft: Boolean get() = draft.isNotBlank()
  val hasStableEndpointDraft: Boolean get() = awaitingFinal && draftStable
  private val overlappingSources = linkedSetOf<String>()
  val playbackSources: List<String> get() = overlappingSources.toList()

  fun notePlayback(sources: List<String>) {
    if (active && !awaitingFinal) overlappingSources.addAll(sources.filter { it.isNotBlank() })
  }
  fun shouldWaitForFinal(bufferIsFinal: Boolean): Boolean =
    active && (hasDraft || (hasSpeech && !bufferIsFinal))

  fun timeoutMs(maxUtteranceMs: Long, hasLevelCallbacks: Boolean = true): Long = when {
    awaitingFinal && draft.isNotBlank() -> 2500L
    awaitingFinal || !ready -> 8000L
    hasSpeech -> maxOf(65000L, maxUtteranceMs + 5000L)
    !hasLevelCallbacks -> 10000L
    else -> 18000L
  }

  companion object {
    fun lowConfidence(text: String, candidates: List<String>?, scores: FloatArray?): Boolean {
      val index = candidates?.indexOfFirst { it.trim() == text } ?: -1
      val score = scores?.getOrNull(index) ?: return false
      return score >= 0f && score < 0.4f
    }

    fun bestCandidate(candidates: List<String>?, scores: FloatArray? = null, corroboration: String = "",
                      isControl: (String) -> Boolean = VoiceAlarmCommands::isStop): String {
      val words = candidates.orEmpty()
      val first = words.indexOfFirst { it.isNotBlank() }
      if (first < 0) return ""
      val preferred = words[first].trim()
      val reference = VoiceAlarmSpeechPolicy.normalized(corroboration)
      if (reference.length < 4 || scores == null || scores.size != words.size ||
          scores[first] !in 0f..1f) return preferred
      // Only break a close confidence tie with words independently heard in the same audio.
      // Never promote an alternative into a device command.
      val match = words.indices.firstOrNull { i ->
        scores[i] in 0f..1f && scores[i] >= scores[first] - 0.08f &&
          VoiceAlarmSpeechPolicy.normalized(words[i]) == reference &&
          !isControl(words[i]) && !isControl(preferred)
      }
      return match?.let { words[it].trim() } ?: preferred
    }
  }

  fun finalCandidate(words: List<String>?, scores: FloatArray?, isControl: (String) -> Boolean) =
    bestCandidate(words, scores, corroborated, isControl)

  fun begin(): Boolean {
    if (active) return false
    overlappingSources.clear()
    active = true; ready = false; hasSpeech = false; awaitingFinal = false
    speechEndedAt = null
    draft = ""; corroborated = ""; draftSince = 0L; draftStable = false
    return true
  }
  fun ready() { if (active) ready = true }
  fun endSpeech(now: Long? = null) {
    if (active && !awaitingFinal) {
      speechEndedAt = now
      awaitingFinal = true
    }
  }

  fun observedSilence(now: Long): Long = speechEndedAt?.let { (now - it).coerceAtLeast(0L) } ?: 0L
  fun speechStarted() { if (active) hasSpeech = true }
  fun partial(text: String, now: Long = 0L) {
    if (!active || text.isBlank()) return
    val previous = VoiceAlarmSpeechPolicy.normalized(draft)
    val next = VoiceAlarmSpeechPolicy.normalized(text)
    if (previous.length < 4 || !next.startsWith(previous)) {
      draftSince = now
      draftStable = false
    } else if (now - draftSince >= 120L) {
      draftStable = true
    }
    // Keep only words independently present in consecutive hypotheses. An
    // unrelated revision invalidates the old prefix, including its negations.
    corroborated = previous.commonPrefixWith(next)
    draft = text
    hasSpeech = true
  }
  fun finish(text: String = "", cleanAudio: Boolean = false): String? {
    if (!active) return null
    active = false; ready = false; hasSpeech = false; awaitingFinal = false
    if (text.isBlank()) return draft
    val final = VoiceAlarmSpeechPolicy.normalized(text)
    val negationDropped = corroborated.length == final.length + 1 &&
      corroborated.firstOrNull() in listOf('别', '不', '没') && corroborated.endsWith(final)
    if (cleanAudio && final.length >= 2 && (corroborated.length >= final.length + 2 || negationDropped) &&
        (corroborated.startsWith(final) || corroborated.endsWith(final))) {
      // Only recover a corroborated edge of the *same* hypothesis. A different
      // final (new words, changed digits, etc.) keeps its authoritative correction.
      var count = 0
      val end = draft.indexOfFirst { it.isLetterOrDigit() && ++count == corroborated.length }
      if (end >= 0) return draft.substring(0, end + 1)
    }
    return text
  }
  fun cancel() {
    overlappingSources.clear()
    active = false; ready = false; hasSpeech = false; awaitingFinal = false
    draft = ""; draftStable = false
  }
}

/** Recovery decisions are scoped to one alarm. Network loss and an empty recognition are distinct. */
class VoiceAlarmNativeRecovery {
  enum class Failure { NETWORK, NO_MATCH, BUSY, LANGUAGE, PERMISSION, DISCONNECTED, OTHER }
  data class Retry(val delayMs: Long, val replaceEngine: Boolean = false)
  var onDevice = false
    private set
  private var triedOnDevice = false
  private var triedDefaultOffline = false
  var preferOffline = false
    private set
  private var disconnects = 0
  private var networkFailures = 0
  private var missedSpeech = 0
  private var trialEmptyResults = 0
  private var offlineVerified = false
  private var interferenceMisses = 0
  private var lastQuietRetryAt: Long? = null
  enum class LocalReason { STANDBY, PLAYBACK_EXIT, SERVICE_UNAVAILABLE, NETWORK, MISSED_SPEECH }
  var localReason: LocalReason? = null
    private set
  private var localRetryAt = 0L
  private var networkErrorsSinceResult = 0
  private var emptyMusicTurns = 0

  fun useBundled(reason: LocalReason, now: Long = 0L): Boolean {
    if (now < localRetryAt) return false
    localReason = reason
    return true
  }
  fun retryLiveFromButton() {
    localReason = null
    disconnects = 0
    missedSpeech = 0
    networkErrorsSinceResult = 0
    networkFailures = 0
  }
  fun bundledUnavailable(retryAt: Long = Long.MAX_VALUE) { localReason = null; localRetryAt = retryAt }

  fun fallbackFor(failure: Failure, spoken: Boolean, localEngineAvailable: Boolean,
                  expectedSpeech: Boolean, unusableMusicTurn: Boolean = false, requested: Boolean = false): LocalReason? {
    emptyMusicTurns = if (unusableMusicTurn && failure == Failure.NO_MATCH) emptyMusicTurns + 1 else 0
    if (failure == Failure.NETWORK) networkErrorsSinceResult++
    return when {
      failure == Failure.PERMISSION -> null
      failure == Failure.DISCONNECTED && disconnects >= 2 -> LocalReason.SERVICE_UNAVAILABLE
      failure == Failure.LANGUAGE -> LocalReason.SERVICE_UNAVAILABLE
      spoken && failure in setOf(Failure.NO_MATCH, Failure.NETWORK, Failure.BUSY, Failure.OTHER) -> LocalReason.PLAYBACK_EXIT
      failure == Failure.NETWORK && networkErrorsSinceResult >= 2 && (!localEngineAvailable || triedOnDevice) -> LocalReason.NETWORK
      requested && failure == Failure.NO_MATCH && unusableMusicTurn && networkErrorsSinceResult > 0 -> LocalReason.MISSED_SPEECH
      failure == Failure.NO_MATCH && (emptyMusicTurns >= 3 || (expectedSpeech && missedSpeech >= 2)) -> LocalReason.MISSED_SPEECH
      else -> null
    }
  }

  fun retryInQuiet(musicInterference: Boolean, now: Long): Boolean {
    interferenceMisses = if (musicInterference) (interferenceMisses + 1).coerceAtMost(2) else 0
    if (interferenceMisses < 2 || lastQuietRetryAt?.let { now - it < 25000L } == true) return false
    interferenceMisses = 0
    lastQuietRetryAt = now
    return true
  }

  fun success() {
    disconnects = 0
    networkFailures = 0
    networkErrorsSinceResult = 0
    emptyMusicTurns = 0
    missedSpeech = 0
    trialEmptyResults = 0
    offlineVerified = onDevice || preferOffline
  }
  fun localUnavailable() { onDevice = false }

  // The default recognizer may use a remote service even in system mode.
  // Only request offline proactively when it reports installed Chinese.
  fun preferInstalledChinese() {
    if (!onDevice && !triedDefaultOffline) {
      triedDefaultOffline = true
      preferOffline = true
      offlineVerified = true
    }
  }

  private fun tryOnDevice(localAvailable: Boolean): Retry? {
    if (!localAvailable || triedOnDevice) return null
    triedOnDevice = true
    onDevice = true
    missedSpeech = 0
    return Retry(100, replaceEngine = true)
  }

  fun failed(kind: Failure, localAvailable: Boolean, expectedSpeech: Boolean = false,
             allowDefaultOffline: Boolean = false, recoverEmptyQuietTurn: Boolean = false): Retry? {
    if (kind == Failure.DISCONNECTED) {
      disconnects++
      return Retry(if (disconnects == 1) 250L else 8000L, replaceEngine = true)
    }
    if (kind == Failure.PERMISSION) return null
    if (kind == Failure.NO_MATCH && (expectedSpeech || recoverEmptyQuietTurn)) missedSpeech++
    else if (kind != Failure.NETWORK) missedSpeech = 0
    val repeatMiss = missedSpeech >= 2
    if ((onDevice || preferOffline) && !offlineVerified && kind == Failure.NO_MATCH) trialEmptyResults++
    val failedTrial = trialEmptyResults >= 2
    val engineFailed = kind == Failure.LANGUAGE || kind == Failure.OTHER || kind == Failure.NETWORK
    if ((onDevice || preferOffline) && (engineFailed || repeatMiss || failedTrial)) {
      localUnavailable()
      preferOffline = false
      offlineVerified = false
      trialEmptyResults = 0
      missedSpeech = 0
      if (kind == Failure.NETWORK || repeatMiss) tryOnDevice(localAvailable)?.let { return it }
      return Retry(120, replaceEngine = true)
    }
    if (kind == Failure.NETWORK || repeatMiss) {
      tryOnDevice(localAvailable)?.let { return it }
      if (!triedDefaultOffline && allowDefaultOffline && !onDevice) {
        triedDefaultOffline = true
        preferOffline = true
        missedSpeech = 0
        return Retry(100)
      }
      if (repeatMiss) {
        // Rebind once per missed-speech streak, not on every silence timeout.
        if (missedSpeech == 2) return Retry(180, replaceEngine = true)
      }
    }
    return when (kind) {
      Failure.NETWORK -> {
        networkFailures = (networkFailures + 1).coerceAtMost(4)
        Retry(400L shl (networkFailures - 1), replaceEngine = networkFailures == 2)
      }
      Failure.LANGUAGE, Failure.PERMISSION, Failure.DISCONNECTED -> null
      Failure.BUSY -> Retry(1000)
      Failure.NO_MATCH -> Retry(100)
      Failure.OTHER -> Retry(350)
    }
  }
}

/** RMS is a capture diagnostic, never evidence of who spoke. Some engines omit it entirely. */
class VoiceAlarmNativeSignal {
  var rmsCallbacks = 0; private set
  var peakDb: Float? = null; private set
  var earlyBegin = false; private set
  var detected = false; private set
  val onlyEarlyBegin get() = earlyBegin && rmsCallbacks == 0 && !detected
  private var consecutive = 0

  fun began(ready: Boolean): Boolean {
    if (!ready) earlyBegin = true
    if (ready) detected = true
    return ready
  }

  fun sample(db: Float, ready: Boolean): Boolean {
    if (!db.isFinite()) return false
    rmsCallbacks++
    peakDb = maxOf(peakDb ?: db, db)
    if (!ready || detected) return false
    consecutive = if (db >= 2f) consecutive + 1 else 0
    if (consecutive < 2) return false
    detected = true
    return true
  }
}

/** A person gets a full response interval once the mic is ready, bounded even if callbacks repeat. */
class VoiceAlarmListenWindow(private val idleMs: Long, private val connectingMs: Long = 12000L,
                            private val reconnectBudgetMs: Long = 15000L) {
  private var readyAt: Long? = null
  private var openedAt = 0L
  private var finalGraceUsed = false
  private var recoveryGraceUsed = false
  private var waitingForReconnect = false
  var expiresAt = 0L; private set
  fun open(now: Long) {
    openedAt = now
    readyAt = null
    expiresAt = now + connectingMs
    finalGraceUsed = false
    recoveryGraceUsed = false
    waitingForReconnect = false
  }
  fun ready(now: Long) {
    if (readyAt == null) {
      readyAt = now
      val initialDeadline = now + idleMs
      expiresAt = if (waitingForReconnect) maxOf(expiresAt, minOf(reconnectDeadline(), initialDeadline)) else initialDeadline
    }
    if (waitingForReconnect) {
      expiresAt = maxOf(expiresAt, minOf(reconnectDeadline(), now + 8000L))
      waitingForReconnect = false
    }
  }
  fun activity(now: Long) {
    if (readyAt != null) expiresAt = maxOf(expiresAt, minOf(openedAt + 75000L, now + 8000L))
  }
  fun awaitingFinal(now: Long) {
    if (readyAt == null || finalGraceUsed || expiresAt - now >= 3500L) return
    finalGraceUsed = true
    expiresAt = maxOf(expiresAt, minOf(openedAt + 75000L, now + 3500L))
  }
  fun mayFinishCloudTurn(now: Long) = now < openedAt + 130000L
  fun recovering(now: Long, delayMs: Long) {
    if (readyAt == null || recoveryGraceUsed || expiresAt - now >= delayMs + 6000L) return
    recoveryGraceUsed = true
    expiresAt = maxOf(expiresAt, minOf(openedAt + 75000L, now + delayMs + 6000L))
  }

  private fun reconnectDeadline() = openedAt + minOf(75000L, idleMs + connectingMs + reconnectBudgetMs)

  fun reconnecting(now: Long, delayMs: Long) {
    if (now >= reconnectDeadline()) return
    waitingForReconnect = true
    expiresAt = maxOf(expiresAt, minOf(reconnectDeadline(), now + delayMs + connectingMs))
  }
}

/** One local decoder endpoint. Keep a short lead-in while idle, then every sample.
 * If it exceeds the bound, use the local final rather than sending a truncated recording. */
internal class VoiceAlarmEndpointAudio(private val leadInBytes: Int = 16000) {
  private val lead = ArrayDeque<ByteArray>()
  private var leadBytes = 0
  private var recording: java.io.ByteArrayOutputStream? = null
  private var tooLong = false
  private var lastVoiceEnd = 0

  fun append(buffer: ByteArray, count: Int, speech: Boolean) {
    if (tooLong) return
    if (recording == null && speech) {
      recording = java.io.ByteArrayOutputStream().also { out -> lead.forEach { out.write(it) } }
      lead.clear()
    }
    val out = recording
    if (out == null) {
      lead.addLast(buffer.copyOf(count))
      leadBytes += count
      while (leadBytes > leadInBytes) leadBytes -= lead.removeFirst().size
    } else if (out.size() + count <= 60 * 32000) {
      out.write(buffer, 0, count)
      if (speech) lastVoiceEnd = out.size()
    } else {
      recording = null
      tooLong = true
    }
  }

  fun finish(trimTrailingQuiet: Boolean = false): ByteArray {
    val pcm = recording?.toByteArray() ?: return ByteArray(0)
    if (!trimTrailingQuiet) return pcm
    // Keep the last consonants and a short pause without forcing the service
    // to ingest seconds of silence, or the audio from a resumed reminder.
    val length = minOf(pcm.size, lastVoiceEnd + 480 * VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS)
    return if (length == pcm.size) pcm else pcm.copyOf(length)
  }
}

/** Keep a single quiet span of a decoder turn. Playback samples never reach Android. */
internal class VoiceAlarmQuietAudio {
  data class Recording(val pcm: ByteArray, val boundedByQuiet: Boolean, val trailingMs: Long)

  private var span = VoiceAlarmEndpointAudio(leadInBytes = 16000)
  private var leadingMs = 0L
  private var trailingMs = 0L
  private var voicedMs = 0L
  private var finished: Recording? = null
  private var multipleSpans = false
  private var elapsedMs = 0L
  private var lastNearbySpeechWithPlayback: Long? = null
  private var speechMayStartInPlayback = false

  fun append(buffer: ByteArray, bytes: Int, quiet: Boolean, voiced: Boolean, nearbyOverPlayback: Boolean = false) {
    val duration = bytes.toLong() / VoiceAlarmSpeechPolicy.PCM_BYTES_PER_MS
    elapsedMs += duration
    if (!quiet) {
      if (nearbyOverPlayback) {
        lastNearbySpeechWithPlayback = elapsedMs
        if (finished != null || voicedMs >= 60L) multipleSpans = true
      }
      if (voicedMs >= 60L) finished = finished ?: current()
      if (leadingMs != 0L || voicedMs != 0L) {
        span = VoiceAlarmEndpointAudio(leadInBytes = 16000)
        leadingMs = 0L
        trailingMs = 0L
        voicedMs = 0L
        speechMayStartInPlayback = false
      }
      return
    }
    if (voiced) {
      if (voicedMs == 0L) speechMayStartInPlayback =
        lastNearbySpeechWithPlayback?.let { elapsedMs - it < 500L } == true
      voicedMs += duration
      trailingMs = 0L
      if (finished != null && voicedMs >= 60L) multipleSpans = true
    } else if (voicedMs == 0L) {
      leadingMs += duration
    } else {
      trailingMs += duration
    }
    span.append(buffer, bytes, voiced)
  }

  private fun current() = Recording(span.finish(trimTrailingQuiet = true),
    !speechMayStartInPlayback && leadingMs >= 180L && trailingMs >= 260L && voicedMs >= 160L, trailingMs)

  fun finish(): Recording {
    val recording = finished ?: current()
    return if (multipleSpans) recording.copy(boundedByQuiet = false) else recording
  }
}
