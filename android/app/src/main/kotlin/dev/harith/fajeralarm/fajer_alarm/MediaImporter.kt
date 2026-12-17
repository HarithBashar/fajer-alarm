package dev.harith.fajeralarm.fajer_alarm

import android.content.Context
import android.media.MediaMetadataRetriever
import android.os.Handler
import android.os.Looper
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.transformer.Composition
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.Transformer
import java.io.File

/** Saves the audio of any audio or video file as AAC in an m4a file. */
object MediaImporter {
    private const val MAX_MS = 10 * 60 * 1000L

    fun import(
        context: Context,
        source: String,
        target: String,
        done: (Long) -> Unit,
        failed: (String) -> Unit,
    ) {
        val retriever = MediaMetadataRetriever()
        val length: Long
        val hasAudio: Boolean
        try {
            retriever.setDataSource(source)
            length = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: 0
            hasAudio = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_HAS_AUDIO) == "yes"
        } catch (_: Exception) {
            return failed("failed")
        } finally {
            retriever.release()
        }
        if (!hasAudio) return failed("no_audio")
        if (length > MAX_MS) return failed("too_long")

        Handler(Looper.getMainLooper()).post {
            val transformer = Transformer.Builder(context)
                .setAudioMimeType(MimeTypes.AUDIO_AAC)
                .addListener(object : Transformer.Listener {
                    override fun onCompleted(composition: Composition, result: ExportResult) = done(length)

                    override fun onError(composition: Composition, result: ExportResult, exception: ExportException) {
                        File(target).delete()
                        failed("failed")
                    }
                })
                .build()
            val item = EditedMediaItem.Builder(MediaItem.fromUri(File(source).toURI().toString()))
                .setRemoveVideo(true)
                .build()
            transformer.start(item, target)
        }
    }
}
