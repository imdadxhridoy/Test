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
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.ChannelMixingAudioProcessor
import androidx.media3.common.audio.ChannelMixingMatrix
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.effect.Contrast
import androidx.media3.effect.HslAdjustment
import androidx.media3.effect.RgbAdjustment
import androidx.media3.effect.RgbFilter
import androidx.media3.effect.SpeedChangeEffect
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.VideoEncoderSettings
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
            val mode = (a["mode"] as String?) ?: "edit" // edit | compress | audio
            val text = (a["text"] as String?)?.trim().orEmpty()
            val position = (a["position"] as String?) ?: "bottom"
            val audio = a["audio"] as String?
            val crop = (a["crop916"] as Boolean?) ?: true
            val speed = ((a["speed"] as Number?)?.toFloat() ?: 1f).coerceIn(0.25f, 4f)
            val filter = (a["filter"] as String?) ?: "none"
            val videoVolume = ((a["videoVolume"] as Number?)?.toFloat() ?: 1f).coerceIn(0f, 1f)
            val musicVolume = ((a["musicVolume"] as Number?)?.toFloat() ?: 1f).coerceIn(0f, 1f)
            val compressHeight = (a["compressHeight"] as Number?)?.toInt() ?: 720
            val compressBitrate = (a["compressBitrate"] as Number?)?.toInt() ?: 2_000_000

            File(output).parentFile?.mkdirs()
            File(output).delete()

            fun volumeProcessor(v: Float): ChannelMixingAudioProcessor {
                val p = ChannelMixingAudioProcessor()
                for (n in 1..2) p.putChannelMixingMatrix(ChannelMixingMatrix.create(n, n).scaleBy(v))
                return p
            }

            val videoEffects = ArrayList<Effect>()
            val audioProcessors = ArrayList<AudioProcessor>()

            if (mode == "edit") {
                if (speed != 1f) {
                    videoEffects.add(SpeedChangeEffect(speed))
                    audioProcessors.add(SonicAudioProcessor().apply { setSpeed(speed); setPitch(1f) })
                }
                when (filter) {
                    "grayscale" -> videoEffects.add(RgbFilter.createGrayscaleFilter())
                    "vivid" -> {
                        videoEffects.add(HslAdjustment.Builder().adjustSaturation(35f).build())
                        videoEffects.add(Contrast(0.2f))
                    }
                    "warm" -> videoEffects.add(RgbAdjustment.Builder().setRedScale(1.12f).setBlueScale(0.88f).build())
                    "cool" -> videoEffects.add(RgbAdjustment.Builder().setRedScale(0.88f).setBlueScale(1.12f).build())
                }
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
                if (videoVolume < 1f && audio == null) audioProcessors.add(volumeProcessor(videoVolume))
            } else if (mode == "compress") {
                videoEffects.add(Presentation.createForHeight(compressHeight))
            }

            val clip = MediaItem.ClippingConfiguration.Builder()
                .setStartPositionMs(startMs).setEndPositionMs(endMs).build()
            val videoBuilder = EditedMediaItem.Builder(
                MediaItem.Builder().setUri(Uri.fromFile(File(input))).setClippingConfiguration(clip).build()
            ).setEffects(Effects(audioProcessors, videoEffects))
            if (mode == "audio") videoBuilder.setRemoveVideo(true)
            if (mode == "edit" && audio != null) videoBuilder.setRemoveAudio(true)
            val video = videoBuilder.build()

            val sequences = ArrayList<EditedMediaItemSequence>()
            sequences.add(EditedMediaItemSequence.Builder(video).build())
            if (mode == "edit" && audio != null) {
                val aClip = MediaItem.ClippingConfiguration.Builder().setStartPositionMs(0).build()
                val music = EditedMediaItem.Builder(
                    MediaItem.Builder().setUri(Uri.fromFile(File(audio))).setClippingConfiguration(aClip).build()
                ).setEffects(Effects(arrayListOf<AudioProcessor>(volumeProcessor(musicVolume)), ArrayList<Effect>())).build()
                sequences.add(EditedMediaItemSequence.Builder(music).setIsLooping(true).build())
            }
            val composition = Composition.Builder(sequences).build()

            main.post {
                val builder = Transformer.Builder(this)
                if (mode == "audio") builder.setAudioMimeType(MimeTypes.AUDIO_AAC)
                if (mode == "compress") {
                    builder.setEncoderFactory(
                        DefaultEncoderFactory.Builder(this)
                            .setRequestedVideoEncoderSettings(VideoEncoderSettings.Builder().setBitrate(compressBitrate).build())
                            .build()
                    )
                }
                val t = builder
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
