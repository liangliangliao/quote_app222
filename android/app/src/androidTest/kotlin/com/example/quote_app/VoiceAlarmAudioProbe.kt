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

  VoiceAlarmOfflineSpeech.decode(app) { recognizer ->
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
    outcome = "voice_audio wake, quoted wake, silence, stop and direct speech passed; " +
      "simulated interruption after ${pausedAt - 2000}ms, admitted only: ${finals.single()}"
  }
  return outcome
}
