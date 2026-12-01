package com.example.quote_app

import android.content.Context
import android.content.Intent
import android.media.AudioFormat
import android.os.Bundle
import android.os.Handler
import android.os.ParcelFileDescriptor
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import java.util.concurrent.atomic.AtomicBoolean

/** Android 13+. All lifecycle calls and result delivery run on the main thread.
 * Accept system words only if the service drained the supplied utterance to EOF.
 * Some installed services silently ignore EXTRA_AUDIO_SOURCE and open the live mic. */
internal class VoiceAlarmSystemRecording(private val context: Context, private val handler: Handler,
                                        private val isControl: (String) -> Boolean,
                                        private val isAvailable: (Context) -> Boolean = SpeechRecognizer::isRecognitionAvailable,
                                        private val createEngine: (Context) -> SpeechRecognizer = SpeechRecognizer::createSpeechRecognizer) {
  private var cancelCurrent: (() -> Unit)? = null
  fun cancel() { cancelCurrent?.invoke() }

  fun recognize(pcm: ByteArray, local: String, hotwords: List<String> = emptyList(),
                done: (String, String) -> Unit) {
    check(cancelCurrent == null)
    val reader: ParcelFileDescriptor
    val writer: ParcelFileDescriptor
    val engine: SpeechRecognizer
    try {
      if (!isAvailable(context)) { done(local, "no_service"); return }
      engine = createEngine(context)
      val pipe = try { ParcelFileDescriptor.createPipe() } catch (e: Exception) { engine.destroy(); throw e }
      reader = pipe[0]
      writer = pipe[1]
    } catch (_: Exception) { done(local, "unavailable"); return }

    val input = ParcelFileDescriptor.AutoCloseInputStream(reader)
    val writerDone = AtomicBoolean(false)
    var active = true
    lateinit var timeout: Runnable
    fun finish(text: String, reason: String, notify: Boolean = true) {
      if (!active) return
      active = false
      handler.removeCallbacks(timeout)
      cancelCurrent = null
      runCatching { engine.destroy() }
      runCatching { input.close() }
      runCatching { writer.close() }
      if (notify) done(text, reason)
    }
    timeout = Runnable { finish(local, "timeout") }
    cancelCurrent = { finish("", "cancelled", false) }
    try {
      engine.setRecognitionListener(object : RecognitionListener {
        override fun onResults(results: Bundle?) {
          if (!active) return
          val consumed = writerDone.get() && runCatching { input.available() == 0 }.getOrDefault(false)
          val candidates = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
          val scores = results?.getFloatArray(SpeechRecognizer.CONFIDENCE_SCORES)
          val words = VoiceAlarmNativeTurn.bestCandidate(candidates, scores, local, isControl)
          when {
            !consumed -> finish(local, "input_not_consumed")
            !VoiceAlarmSpeechPolicy.isUsableTranscript(words) -> finish(local, "no_words")
            VoiceAlarmNativeTurn.lowConfidence(words, candidates, scores) -> finish(local, "low_confidence")
            else -> finish(words, "android_pcm")
          }
        }
        override fun onError(error: Int) = finish(local, "error_$error")
        override fun onReadyForSpeech(params: Bundle?) {}
        override fun onBeginningOfSpeech() {}
        override fun onEndOfSpeech() {}
        override fun onPartialResults(results: Bundle?) {}
        override fun onRmsChanged(rmsdB: Float) {}
        override fun onBufferReceived(buffer: ByteArray?) {}
        override fun onEvent(eventType: Int, params: Bundle?) {}
      })
      val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        putExtra(RecognizerIntent.EXTRA_LANGUAGE, "zh-CN")
        putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 5)
        if (hotwords.isNotEmpty()) putStringArrayListExtra(RecognizerIntent.EXTRA_BIASING_STRINGS, ArrayList(hotwords))
        putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, reader)
        putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_CHANNEL_COUNT, 1)
        putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_ENCODING, AudioFormat.ENCODING_PCM_16BIT)
        putExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE_SAMPLING_RATE, 16000)
      }
      engine.startListening(intent)
      handler.postDelayed(timeout, 4000L + (pcm.size / 32L).coerceAtMost(6000L))
      Thread({
        try {
          ParcelFileDescriptor.AutoCloseOutputStream(writer).use {
            it.write(pcm)
            // Set before close publishes EOF to the other process.
            writerDone.set(true)
          }
        } catch (_: Exception) { handler.post { finish(local, "audio_write_failed") } }
      }, "voice-alarm-system-pcm").apply { isDaemon = true; start() }
    } catch (_: Exception) { finish(local, "start_failed") }
  }
}
