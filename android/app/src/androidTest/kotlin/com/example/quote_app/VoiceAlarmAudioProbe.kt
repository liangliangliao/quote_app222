package com.example.quote_app

import android.content.Context
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Drives the APK's offline decoders with synthetic Mandarin PCM, with device networking disabled. */
internal fun verifyVoiceAlarmAudio(app: Context, fixtures: Context) {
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
  }
}
