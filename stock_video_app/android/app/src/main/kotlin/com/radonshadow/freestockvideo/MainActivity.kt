package com.radonshadow.freestockvideo

import android.graphics.Color
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.text.SpannableString
import android.text.style.AbsoluteSizeSpan
import android.text.style.BackgroundColorSpan
import android.text.style.ForegroundColorSpan
import androidx.media3.common.Effect
import androidx.media3.common.MediaItem
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.OverlayEffect
import androidx.media3.effect.OverlaySettings
import androidx.media3.effect.Presentation
import androidx.media3.effect.TextOverlay
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.EditedMediaItemSequence
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import com.google.common.collect.ImmutableList
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Hosts the "editor" platform channel: trim + 9:16 crop + text overlay + optional
 * background music, exported with Media3 Transformer (on-device, no FFmpeg).
 */
@UnstableApi
class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())
    private var transformer: Transformer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.radonshadow.freestockvideo/editor")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "export" -> export(channel, call.arguments as Map<*, *>, result)
                "cancel" -> {
                    transformer?.cancel()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun export(channel: MethodChannel, a: Map<*, *>, result: MethodChannel.Result) {
        try {
            val input = a["input"] as String
            val output = a["output"] as String
            val startMs = (a["startMs"] as Number).toLong()
            val endMs = (a["endMs"] as Number).toLong()
            val text = (a["text"] as String?)?.trim().orEmpty()
            val position = (a["position"] as String?) ?: "bottom"
            val audio = a["audio"] as String?
            val crop = (a["crop916"] as Boolean?) ?: true

            File(output).parentFile?.mkdirs()
            File(output).delete()

            val videoEffects = ArrayList<Effect>()
            if (crop) videoEffects.add(Presentation.createForAspectRatio(9f / 16f, Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP))
            if (text.isNotEmpty()) {
                val span = SpannableString(text)
                span.setSpan(ForegroundColorSpan(Color.WHITE), 0, text.length, 0)
                span.setSpan(BackgroundColorSpan(0x99000000.toInt()), 0, text.length, 0)
                span.setSpan(AbsoluteSizeSpan(64, false), 0, text.length, 0)
                val y = when (position) { "top" -> 0.7f; "middle" -> 0f; else -> -0.7f }
                val settings = OverlaySettings.Builder()
                    .setBackgroundFrameAnchor(0f, y)
                    .setOverlayFrameAnchor(0f, 0f)
                    .build()
                videoEffects.add(OverlayEffect(ImmutableList.of<androidx.media3.effect.TextureOverlay>(TextOverlay.createStaticTextOverlay(span, settings))))
            }

            val clip = MediaItem.ClippingConfiguration.Builder()
                .setStartPositionMs(startMs).setEndPositionMs(endMs).build()
            val video = EditedMediaItem.Builder(
                MediaItem.Builder().setUri(Uri.fromFile(File(input))).setClippingConfiguration(clip).build()
            ).setEffects(Effects(ArrayList<AudioProcessor>(), videoEffects))
                .setRemoveAudio(audio != null)
                .build()

            val sequences = ArrayList<EditedMediaItemSequence>()
            sequences.add(EditedMediaItemSequence.Builder(video).build())
            if (audio != null) {
                val aClip = MediaItem.ClippingConfiguration.Builder().setStartPositionMs(0).build()
                val music = EditedMediaItem.Builder(
                    MediaItem.Builder().setUri(Uri.fromFile(File(audio))).setClippingConfiguration(aClip).build()
                ).build()
                sequences.add(EditedMediaItemSequence.Builder(music).setIsLooping(true).build())
            }
            val composition = Composition.Builder(sequences).build()

            main.post {
                val t = Transformer.Builder(this)
                    .addListener(object : Transformer.Listener {
                        override fun onCompleted(c: Composition, r: ExportResult) {
                            main.removeCallbacksAndMessages(null)
                            result.success(output)
                        }

                        override fun onError(c: Composition, r: ExportResult, e: ExportException) {
                            main.removeCallbacksAndMessages(null)
                            result.error("export_failed", e.message, null)
                        }
                    }).build()
                transformer = t
                t.start(composition, output)
                val holder = ProgressHolder()
                val poll = object : Runnable {
                    override fun run() {
                        if (transformer !== t) return
                        if (t.getProgress(holder) != Transformer.PROGRESS_STATE_NOT_STARTED) {
                            channel.invokeMethod("progress", holder.progress / 100.0)
                        }
                        main.postDelayed(this, 300)
                    }
                }
                main.postDelayed(poll, 300)
            }
        } catch (e: Exception) {
            result.error("bad_args", e.message, null)
        }
    }
}
