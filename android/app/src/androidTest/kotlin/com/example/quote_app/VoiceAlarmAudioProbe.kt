package com.example.quote_app

import android.content.Context
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Drives the APK's offline decoders with synthetic Mandarin PCM, with device networking disabled. */
internal fun verifyVoiceAlarmAudio(app: Context, fixtures: Context): String {
  var outcome = ""
  fun audio(name: String) = fixtures.assets.open("voice_alarm/$name.pcm").use { it.readBytes() }
  val prompt = audio("prompt")
  val wake = audio("wake")
  val silence = ByteArray(64000)
  val reference = VoiceAlarmPlaybackReference.Snapshot(active = listOf(
    "早上好，新的一天开始了。愿你平静、专注、充满力量。困倦和抵触不代表今天无法行动。你也可以先做一个小实验，双脚落地，站起来洗脸，不必等到心情变好。"))
  val mixed = ByteArray(prompt.size)
  val output = ByteBuffer.wrap(mixed).order(ByteOrder.LITTLE_ENDIAN)
  val reminder = ByteBuffer.wrap(prompt).order(ByteOrder.LITTLE_ENDIAN)
  val interjection = ByteBuffer.wrap(wake).order(ByteOrder.LITTLE_ENDIAN)
  while (reminder.hasRemaining()) {
    val user = if (output.position() >= 64000 && interjection.hasRemaining()) interjection.short * 0.75 else 0.0
    output.putShort((reminder.short * 0.18 + user).toInt().coerceIn(-32768, 32767).toShort())
  }

  VoiceAlarmOfflineSpeech.decode(app, wakeOnly = true) { recognizer ->
    val detector = VoiceAlarmWakeDecoder(recognizer)
    var window = 0L
    fun wakeAtMs(bytes: ByteArray, playback: VoiceAlarmPlaybackReference.Snapshot): List<Int> {
      val stamp = VoiceAlarmFrameStamp(++window, window, "voice", playback = playback)
      val input = bytes + silence
      return (input.indices step 640).mapNotNull { i ->
        val frame = input.copyOfRange(i, minOf(i + 640, input.size))
        if (detector.accept(frame, stamp, i.toLong() / 640)) i / 32 else null
      }
    }
    check(wakeAtMs(silence, reference).isEmpty()) { "silence triggered wake" }
    check(wakeAtMs(prompt, reference).isEmpty()) { "spoken reminder triggered wake" }
    val quoted = reference.copy(active = listOf("你可以说闹钟助手，然后再继续提问。"))
    check(wakeAtMs(audio("quote"), quoted).isEmpty()) { "quoted wake triggered interruption" }
    check(wakeAtMs(mixed, reference).single() in 2000..5400) { "user wake not detected during playback" }
  }

  // Exercise the actual microphone observer, including cold startup during the music intro.
  val events = java.util.concurrent.LinkedBlockingQueue<Long>()
  val ready = java.util.concurrent.CountDownLatch(1)
  val problems = java.util.concurrent.atomic.AtomicReference<Throwable?>()
  VoiceAlarmWakeDetector(app, { events.offer(it.windowId) }, { ready.countDown() }, {
    problems.set(it); ready.countDown()
  }).use { observer ->
    check(ready.await(30, java.util.concurrent.TimeUnit.SECONDS) && problems.get() == null)
    fun feed(id: Long, pcm: ByteArray, output: String, ref: VoiceAlarmPlaybackReference.Snapshot) {
      val stamp = VoiceAlarmFrameStamp(id, id, output, playback = ref)
      for (start in pcm.indices step 640)
        observer.offer(pcm.copyOfRange(start, minOf(start + 640, pcm.size)), stamp, stamp)
    }
    val empty = VoiceAlarmPlaybackReference.Snapshot()
    // Instrumental backing remains present both before and during the recorded wake.
    val intro = ByteBuffer.allocate(96000).order(ByteOrder.LITTLE_ENDIAN)
    val words = ByteBuffer.wrap(wake).order(ByteOrder.LITTLE_ENDIAN)
    for (i in 0 until intro.capacity() / 2) {
      val music = kotlin.math.sin(2.0 * Math.PI * 330 * i / 16000) * 220
      val voice = if (i >= 16000 && words.hasRemaining()) words.short.toInt() else 0
      intro.putShort((music + voice).toInt().coerceIn(-32768, 32767).toShort())
    }
    feed(1, intro.array().copyOf(32000), "music", empty)
    feed(2, audio("quote"), "tail", empty.copy(recent = listOf("请说闹钟助手")))
    feed(3, intro.array() + silence, "music", empty)
    check(events.poll(20, java.util.concurrent.TimeUnit.SECONDS) == 3L) { "single music-intro wake missed or echoed" }
    feed(4, wake + silence, "quiet", empty)
    check(events.poll(20, java.util.concurrent.TimeUnit.SECONDS) == 4L) { "quiet wake missed or duplicated" }
  }

  val proposals = java.util.concurrent.LinkedBlockingQueue<Long>()
  val stops = java.util.concurrent.LinkedBlockingQueue<Long>()
  val checked = java.util.concurrent.LinkedBlockingQueue<String>()
  val commandReady = java.util.concurrent.CountDownLatch(1)
  VoiceAlarmWakeDetector(app, {}, { commandReady.countDown() }, { throw it },
    { proposals.offer(it.windowId) }, { stops.offer(it.windowId) }, { words, _ -> checked.offer(words) }).use { detector ->
    check(commandReady.await(20, java.util.concurrent.TimeUnit.SECONDS))
    fun feed(id: Long, pcm: ByteArray, output: String, ref: VoiceAlarmPlaybackReference.Snapshot) {
      val stamp = VoiceAlarmFrameStamp(id, id, output, playback = ref, spokenEpoch = if (output == "voice") 1 else 2)
      for (i in pcm.indices step 640) detector.offer(pcm.copyOfRange(i, minOf(i + 640, pcm.size)), stamp, stamp)
    }
    val quoted = reference.copy(active = listOf("你可以说关闭闹钟来结束提醒"))
    feed(1, audio("quote_stop") + silence, "voice", quoted)
    feed(2, audio("negated_stop") + silence, "quiet", VoiceAlarmPlaybackReference.Snapshot())
    val command = ByteBuffer.wrap(audio("stop")).order(ByteOrder.LITTLE_ENDIAN)
    val track = ByteBuffer.wrap(prompt).order(ByteOrder.LITTLE_ENDIAN)
    var paused = false
    val tail = reference.copy(active = emptyList(), recent = reference.active)
    for (ms in 0 until 3000 step 20) {
      val chunk = ByteBuffer.allocate(640).order(ByteOrder.LITTLE_ENDIAN)
      repeat(320) {
        val nearby = if (ms >= 1000 && command.hasRemaining()) command.short * .75 else 0.0
        val speaker = track.short * if (paused) 0.0 else .18
        chunk.putShort((speaker + nearby).toInt().coerceIn(-32768, 32767).toShort())
      }
      feed(3, chunk.array(), if (paused) "quiet" else "voice", if (paused) tail else reference)
      if (!paused) {
        val id = proposals.poll(20, java.util.concurrent.TimeUnit.MILLISECONDS)
        check(id == null || id == 3L) { "paused on a negation or on the speaker" }
        paused = id != null
      }
    }
    check(paused) { "single spoken stop did not pause reminder" }
    feed(3, silence, "quiet", reference.copy(active = emptyList(), recent = reference.active))
    check(stops.poll(20, java.util.concurrent.TimeUnit.SECONDS) == 3L) { "did not verify stop over the reminder: ${checked.toList()}" }
  }

  // The device log had a live recorder returning exactly 38,400 zero bytes per
  // window. Drive the same input policy, then say the wake word only once on
  // the replacement source while the same reminder is still playing.
  val inputHealth = VoiceAlarmIflytekInputRecovery()
  VoiceAlarmOfflineSpeech.decode(app, wakeOnly = true) { recognizer ->
    val wakeDetector = VoiceAlarmWakeDecoder(recognizer)
    val stamp = VoiceAlarmFrameStamp(1, 1, "voice", playback = reference)
    var sequence = 0L
    fun feed(pcm: ByteArray): Int {
      var hits = 0
      for (i in pcm.indices step 640) {
        val frame = pcm.copyOfRange(i, minOf(i + 640, pcm.size))
        if (wakeDetector.accept(frame, stamp, ++sequence)) hits++
      }
      return hits
    }
    check(feed(ByteArray(38400)) == 0)
    check(inputHealth.rotate(1200, 38400) && inputHealth.profile == VoiceAlarmIflytekInputRecovery.Profile.RAW)
    check(feed(mixed + silence) == 1) { "single wake after zero input was lost" }
  }

  check(VoiceAlarmOfflineSpeech.confirmStop(app, audio("stop") + silence))
  check(!VoiceAlarmOfflineSpeech.confirmStop(app, audio("negated_stop") + silence))
  check(!VoiceAlarmOfflineSpeech.confirmStop(app, audio("quote_stop") + silence))
  VoiceAlarmOfflineSpeech.decode(app) { decoder ->
    val capture = VoiceAlarmCapture(1, false)
    val input = audio("weekday") + silence
    var credited = false
    for (offset in input.indices step 640) {
      val frame = input.copyOfRange(offset, minOf(offset + 640, input.size))
      val pcm = ByteBuffer.wrap(frame).order(ByteOrder.LITTLE_ENDIAN)
      var peak = 0
      while (pcm.remaining() >= 2) peak = maxOf(peak, kotlin.math.abs(pcm.short.toInt()))
      capture.notePcmVoice(peak >= 300, frame.size)
      if (!decoder.acceptWaveForm(frame, frame.size)) continue
      val words = VoiceAlarmOfflineSpeech.text(decoder.result, true)
      if (words.isBlank()) continue
      check(VoiceAlarmConversationGate.ending(words) == VoiceAlarmConversationGate.Ending.COMPLETE)
      val observed = capture.finish(1, false).observedSilenceMs
      val remaining = VoiceAlarmSpeechPolicy.TranscriptCommit().accept(10000, 2000, false, 1000, observed)
      check(observed >= 500 && remaining < 1000) { "Recorded pause was ignored: $observed / $remaining" }
      credited = true
      break
    }
    check(credited) { "No natural endpoint to test for the weekday question" }
  }
  VoiceAlarmOfflineSpeech.decode(app) { decoder ->
    val spoken = VoiceAlarmFrameStamp(1, 1, "voice", playback = reference)
    val quiet = VoiceAlarmFrameStamp(1, 2, "quiet", playback = reference.copy(active = emptyList(), recent = reference.active))
    val mixedTurn = VoiceAlarmCapture(1, true, "voice", 1, acceptedFramesOnly = true)
    mixedTurn.noteFrame(spoken, spoken)
    mixedTurn.noteAcceptedFrame()
    decoder.acceptWaveForm(prompt, minOf(prompt.size, 64000))
    mixedTurn.noteLocalWake()
    mixedTurn.noteFrame(quiet, quiet)
    val clean = checkNotNull(mixedTurn.cleanSegmentAfterPlayback())
    decoder.finalResult
    val question = audio("direct")
    decoder.acceptWaveForm(question, question.size)
    val words = VoiceAlarmOfflineSpeech.text(decoder.finalResult, true)
    check(words == "请问现在几点了") { "first question after playback was lost or mixed with narration: $words" }
    check(!clean.finish(2, false).spokenPlayback)
  }
  for ((fixture, expected) in listOf(
      "spring" to "现在离春节还有多少天",
      "compound" to "从现在开始计算距离上一届冬奥会开幕已经过去了多少天")) {
    val question = audio(fixture)
    val withPlayback = audio("music_lead") + question + audio("music_tail")
    val raw = VoiceAlarmOfflineSpeech.transcribe(app, withPlayback)
    check(raw != expected) { "fixture did not produce a contaminated transcript: $raw" }

    val capture = VoiceAlarmQuietAudio()
    val source = audio("music_lead")
    capture.append(source, source.size, quiet = false, voiced = true)
    repeat(10) { capture.append(ByteArray(640), 640, quiet = true, voiced = false) }
    for (start in question.indices step 640) {
      val frame = question.copyOfRange(start, minOf(start + 640, question.size))
      val samples = ByteBuffer.wrap(frame).order(ByteOrder.LITTLE_ENDIAN)
      var peak = 0
      while (samples.remaining() >= 2) peak = maxOf(peak, kotlin.math.abs(samples.short.toInt()))
      capture.append(frame, frame.size, quiet = true, voiced = peak >= 300)
    }
    repeat(35) { capture.append(ByteArray(640), 640, quiet = true, voiced = false) }
    val tail = audio("music_tail")
    capture.append(tail, tail.size, quiet = false, voiced = true)
    val isolated = capture.finish()
    val decoded = VoiceAlarmOfflineSpeech.transcribe(app, isolated.pcm, requireConfidentWords = true)
    check(isolated.boundedByQuiet && decoded == expected) { "quiet replay lost words in $fixture: $decoded" }
  }
  val reply = listOf("你好，你是想关闭什么功能？")
  val echoPcm = audio("music_lead") + audio("reply_echo") + audio("music_tail")
  val misheardReply = VoiceAlarmOfflineSpeech.transcribe(app, echoPcm)
  check(misheardReply.isNotBlank())
  val echoRoute = VoiceAlarmConversationGate.decide(misheardReply, reply, mixed = true, final = true,
    reliable = true, armed = true, localCommand = false, passive = false, nearEndSpeech = true, spokenPlayback = true,
    playbackOverlap = VoiceAlarmConversationGate.PlaybackOverlap.SPOKEN, requireCleanSystemAudio = true)
  check(echoRoute.route in setOf(VoiceAlarmConversationGate.Route.ECHO, VoiceAlarmConversationGate.Route.IGNORE)) {
    "The system-mode route accepted spoken AI output: $misheardReply / ${echoRoute.route}"
  }
  val pausedSpeech = audio("direct") + ByteArray(7 * 32000) + audio("weather")
  val recovered = VoiceAlarmOfflineSpeech.transcribe(app, pausedSpeech)
  check(recovered == "请问现在几点了明天会下雨吗") { "retained PCM lost part of the user turn: $recovered" }
  VoiceAlarmOfflineSpeech.decode(app) { recognizer ->
    val commit = VoiceAlarmSpeechPolicy.TranscriptCommit()
    val submitted = mutableListOf<String>()
    var pending = ""
    val input = pausedSpeech + ByteArray(14 * 32000)
    for (i in input.indices step 640) {
      val frame = input.copyOfRange(i, minOf(i + 640, input.size))
      val ms = i.toLong() / 32
      val final = recognizer.acceptWaveForm(frame, frame.size)
      if (final) {
        val text = VoiceAlarmOfflineSpeech.text(recognizer.result, true)
        if (text.isNotBlank()) {
          pending = commit.append(pending, text)
          commit.accept(10000L, ms, false)
        }
      } else if (ms % 200L == 0L && VoiceAlarmOfflineSpeech.text(recognizer.partialResult, false).isNotBlank()) {
        commit.progress(ms)
      }
      if (pending.isNotBlank() && commit.nextCheckDelay(ms, false) == 0L) {
        submitted.add(pending)
        pending = ""
        commit.reset()
      }
    }
    check(submitted == listOf(recovered)) { "7s pause produced partial or duplicate submissions: $submitted" }

    recognizer.reset()
    val movieInput = audio("movie") + ByteArray(16 * 32000)
    val movieCommit = VoiceAlarmSpeechPolicy.TranscriptCommit()
    val sent = mutableListOf<String>()
    var movie = ""
    var emptyEndpoints = 0
    for (i in movieInput.indices step 640) {
      val frame = movieInput.copyOfRange(i, minOf(i + 640, movieInput.size))
      val ms = i / 32L
      if (recognizer.acceptWaveForm(frame, frame.size)) {
        val json = recognizer.result
        val words = VoiceAlarmOfflineSpeech.text(json, true)
        if (words.isNotEmpty()) {
          check(!VoiceAlarmOfflineSpeech.weakFinal(json))
          movie = movieCommit.append(movie, words)
          movieCommit.accept(10000, ms, false)
        } else if (movie.isNotBlank()) {
          emptyEndpoints++
          check(!movieCommit.incomplete(unresolved = false))
        }
      }
      if (movie.isNotBlank() && movieCommit.nextCheckDelay(ms, false) == 0L) {
        sent.add(movie)
        movie = ""
        movieCommit.reset()
      }
    }
    check(emptyEndpoints > 0 && sent == listOf("推荐一部电影给我")) {
      "movie request followed by silence: empty=$emptyEndpoints submitted=$sent"
    }

    fun transcript(name: String): String {
      recognizer.reset()
      val input = audio(name) + silence
      val words = StringBuilder()
      for (i in input.indices step 640) {
        val frame = input.copyOfRange(i, minOf(i + 640, input.size))
        if (recognizer.acceptWaveForm(frame, frame.size)) words.append(VoiceAlarmOfflineSpeech.text(recognizer.result, true))
      }
      return words.append(VoiceAlarmOfflineSpeech.text(recognizer.finalResult, true)).toString()
    }
    val day = transcript("weekday")
    val admitted = VoiceAlarmConversationGate.decide(day, emptyList(), mixed = true, final = true, reliable = true,
      armed = true, localCommand = false, passive = false, overlapConfirmed = true)
    check(day.contains("星期几") && admitted.route == VoiceAlarmConversationGate.Route.SEND) {
      "weekday question did not survive offline recognition: $day / ${admitted.route}"
    }
    fun route(text: String) = VoiceAlarmConversationGate.decide(text, reference.active, mixed = true,
      final = true, reliable = true, armed = false, localCommand = VoiceAlarmCommands.isStop(text), passive = true,
      spokenPlayback = true, playbackOverlap = VoiceAlarmConversationGate.PlaybackOverlap.SPOKEN).route
    check(route(transcript("prompt")) in setOf(VoiceAlarmConversationGate.Route.ECHO, VoiceAlarmConversationGate.Route.IGNORE))
    val command = transcript("stop")
    check(route(command) == VoiceAlarmConversationGate.Route.LOCAL) { "stop routed incorrectly: $command" }
    val question = transcript("direct")
    check(question == "请问现在几点了" && route(question) == VoiceAlarmConversationGate.Route.SEND) { "question lost: $question" }

    // Replay two simultaneous tracks; stop only the speaker when the actual partial policy admits an interruption.
    // The recognizer continues with the same PCM stream until its final. The question never includes the prompt.
    recognizer.reset()
    var pausedAt = -1
    val userTrack = ByteBuffer.wrap(audio("direct")).order(ByteOrder.LITTLE_ENDIAN)
    val speakerTrack = ByteBuffer.wrap(prompt).order(ByteOrder.LITTLE_ENDIAN)
    val capture = VoiceAlarmCapture(1, true, "voice", 1, startedDuringSpokenOutput = true)
    capture.notePlayback(reference)
    val finals = mutableListOf<String>()
    for (ms in 0 until 10000 step 20) {
      val frame = ByteBuffer.allocate(640).order(ByteOrder.LITTLE_ENDIAN)
      repeat(320) {
        val speaker = if (pausedAt < 0 && speakerTrack.hasRemaining()) speakerTrack.short * 0.18 else 0.0
        val user = if (ms >= 2000 && userTrack.hasRemaining()) userTrack.short * 0.75 else 0.0
        frame.putShort((speaker + user).toInt().coerceIn(-32768, 32767).toShort())
      }
      val final = recognizer.acceptWaveForm(frame.array(), 640)
      if (!final && ms % 200 != 0) continue
      val text = VoiceAlarmOfflineSpeech.text(if (final) recognizer.result else recognizer.partialResult, final)
      val isolated = capture.userSpeech(text, reference)
      if (final && isolated.isNotBlank()) finals += isolated
      if (!final && pausedAt < 0 && capture.confirmedPause(isolated, ms.toLong(), reference.active, requireDistinctSpeech = true)) {
        pausedAt = ms
      }
    }
    check(pausedAt in 2000..4400) { "direct speech did not pause the reminder: $pausedAt" }
    check(finals.singleOrNull()?.let {
      it.startsWith("请问") && it.contains("几点") && it.length <= 12 && route(it) == VoiceAlarmConversationGate.Route.SEND
    } == true) { "mixed audio did not yield one user-only question: $finals" }
    outcome = "voice_audio wake, weekday question, mixed stop, negated and quoted stop, silence and direct speech passed; " +
      "single wake after zero input; 7s pause, one submission: $recovered; " +
      "simulated interruption after ${pausedAt - 2000}ms, admitted only: ${finals.single()}"
  }
  return outcome
}
