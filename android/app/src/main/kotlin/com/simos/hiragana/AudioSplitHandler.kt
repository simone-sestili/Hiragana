package com.simos.hiragana

import android.media.MediaExtractor
import android.media.MediaMuxer
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.*
import java.io.File
import java.io.FileInputStream
import java.nio.ByteBuffer

class AudioSplitHandler : MethodChannel.MethodCallHandler {

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "splitAudio" -> {
                val filePath = call.argument<String>("filePath")!!
                val chunkDurationSec = call.argument<Int>("chunkDurationSec")!!
                val overlapSec = call.argument<Int>("overlapSec")!!
                val outputDir = call.argument<String>("outputDir")!!

                scope.launch {
                    try {
                        val paths = splitAudio(filePath, chunkDurationSec, overlapSec, outputDir)
                        withContext(Dispatchers.Main) {
                            result.success(paths)
                        }
                    } catch (e: Exception) {
                        withContext(Dispatchers.Main) {
                            result.error("SPLIT_ERROR", e.message, null)
                        }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun splitAudio(
        filePath: String,
        chunkDurationSec: Int,
        overlapSec: Int,
        outputDir: String
    ): List<String> {
        val file = File(filePath)
        if (!file.exists()) throw IllegalArgumentException("File does not exist: $filePath")

        val outDir = File(outputDir)
        if (!outDir.exists()) outDir.mkdirs()

        val fis = FileInputStream(file)
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(fis.fd)

            val trackIndex = findAudioTrack(extractor)
                ?: throw IllegalArgumentException("No audio track found in $filePath (tracks: ${extractor.trackCount})")
            extractor.selectTrack(trackIndex)

            val format = extractor.getTrackFormat(trackIndex)
            val durationUs = format.getLong(android.media.MediaFormat.KEY_DURATION)
            val chunkDurationUs = chunkDurationSec.toLong() * 1_000_000L
            val overlapUs = overlapSec.toLong() * 1_000_000L

            val chunkPaths = mutableListOf<String>()
            var startUs = 0L
            var chunkIndex = 0

            while (startUs < durationUs) {
                val endUs = minOf(startUs + chunkDurationUs, durationUs)
                val outPath = File(outputDir, "chunk_${chunkIndex}.m4a").absolutePath
                extractChunk(filePath, trackIndex, startUs, endUs, outPath)
                chunkPaths.add(outPath)
                chunkIndex++
                startUs += chunkDurationUs - overlapUs
            }

            return chunkPaths
        } finally {
            extractor.release()
            fis.close()
        }
    }

    private fun extractChunk(
        filePath: String,
        trackIndex: Int,
        startUs: Long,
        endUs: Long,
        outputPath: String
    ) {
        val fis = FileInputStream(File(filePath))
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(fis.fd)
            extractor.selectTrack(trackIndex)

            val format = extractor.getTrackFormat(trackIndex)
            val muxer = MediaMuxer(outputPath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            val muxerTrackIndex = muxer.addTrack(format)
            muxer.start()

            val bufferSize = 1024 * 1024
            val buffer = ByteBuffer.allocate(bufferSize)
            val bufferInfo = android.media.MediaCodec.BufferInfo()

            extractor.seekTo(startUs, MediaExtractor.SEEK_TO_CLOSEST_SYNC)

            while (true) {
                val sampleSize = extractor.readSampleData(buffer, 0)
                if (sampleSize < 0) break

                val sampleTime = extractor.sampleTime
                if (sampleTime > endUs) break

                if (sampleTime >= startUs) {
                    bufferInfo.offset = 0
                    bufferInfo.size = sampleSize
                    bufferInfo.presentationTimeUs = sampleTime - startUs
                    bufferInfo.flags = extractor.sampleFlags
                    muxer.writeSampleData(muxerTrackIndex, buffer, bufferInfo)
                }

                extractor.advance()
            }

            muxer.stop()
            muxer.release()
        } finally {
            extractor.release()
            fis.close()
        }
    }

    private fun findAudioTrack(extractor: MediaExtractor): Int? {
        for (i in 0 until extractor.trackCount) {
            val mime = extractor.getTrackFormat(i).getString(android.media.MediaFormat.KEY_MIME)
            if (mime?.startsWith("audio/") == true) return i
        }
        return null
    }

    fun dispose() {
        scope.cancel()
    }
}
