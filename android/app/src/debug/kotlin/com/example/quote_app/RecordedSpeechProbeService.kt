package com.example.quote_app

import android.content.Intent
import android.os.Bundle
import android.os.ParcelFileDescriptor
import android.speech.RecognitionService
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import java.security.MessageDigest

/** Installed only on the disposable emulator. Echo a digest of the bytes received over Binder. */
class RecordedSpeechProbeService : RecognitionService() {
  override fun onStartListening(intent: Intent, listener: Callback) {
    val input = intent.getParcelableExtra(RecognizerIntent.EXTRA_AUDIO_SOURCE, ParcelFileDescriptor::class.java)
    if (input == null) { listener.error(SpeechRecognizer.ERROR_AUDIO); return }
    Thread {
      try {
        var uncertain = false
        val digest = ParcelFileDescriptor.AutoCloseInputStream(input).use { stream ->
          val first = stream.read()
          uncertain = first == 0x7c
          if (first == 0x7d) "words from a service that ignored the remaining samples"
          else MessageDigest.getInstance("SHA-256").apply {
            update(first.toByte())
            update(stream.readBytes())
          }.digest().joinToString("") { "%02x".format(it) }
        }
        listener.results(Bundle().apply {
          putStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION, arrayListOf(digest))
          if (uncertain) putFloatArray(SpeechRecognizer.CONFIDENCE_SCORES, floatArrayOf(0.25f))
        })
      } catch (_: Exception) { runCatching { listener.error(SpeechRecognizer.ERROR_AUDIO) } }
    }.start()
  }
  override fun onStopListening(listener: Callback) {}
  override fun onCancel(listener: Callback) {}
}
