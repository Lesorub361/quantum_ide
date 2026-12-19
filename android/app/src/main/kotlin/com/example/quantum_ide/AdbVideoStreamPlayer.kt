package com.example.quantum_ide

import android.media.MediaCodec
import android.media.MediaFormat
import android.os.Build
import android.util.Log
import android.view.Surface
import io.flutter.view.TextureRegistry
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.net.InetSocketAddress
import java.net.Socket
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Real-time low-latency hardware H.264 ADB screen streamer backed by Flutter's
 * [TextureRegistry.SurfaceProducer].
 *
 * Streams `exec:screenrecord --output-format=h264 --bit-rate <bps> --size <WxH> -`
 * straight through the local ADB smart-socket (`127.0.0.1:5037`), parses Annex-B
 * NAL units, decodes via Android [MediaCodec] directly onto a GPU [Surface],
 * and seamlessly re-opens `screenrecord` across the 180-second Android cap.
 */
class AdbVideoStreamPlayer(
    private val textureRegistry: TextureRegistry,
    private val ensureAdbDaemon: () -> Boolean = { true }
) {
    companion object {
        private const val TAG = "AdbVideoStreamPlayer"
        private const val ADB_HOST = "127.0.0.1"
        private const val ADB_PORT = 5037
        private const val MAX_LONG_SIDE = 960
        private const val MIN_DIM = 256
        private const val FIRST_FRAME_TIMEOUT_MS = 3500L
    }

    private val lock = Any()
    private val running = AtomicBoolean(false)
    private val firstFrameRendered = AtomicBoolean(false)
    private val fallbackNeeded = AtomicBoolean(false)
    private val rollingFps = AtomicInteger(0)
    private val lastFrameAtMs = AtomicLong(0L)

    @Volatile
    private var lastError: String = ""

    @Volatile
    private var activeSocket: Socket? = null

    @Volatile
    private var activeCodec: MediaCodec? = null

    private var surfaceProducer: TextureRegistry.SurfaceProducer? = null
    private var workerThread: Thread? = null
    private var streamWidth: Int = 544
    private var streamHeight: Int = 960
    private var currentTextureId: Long = -1L

    /**
     * MUST be called on the Android main/UI thread because [TextureRegistry.createSurfaceProducer]
     * touches the Flutter renderer directly.
     */
    fun start(
        serial: String,
        deviceWidth: Int,
        deviceHeight: Int,
        bitRate: Int = 4_000_000
    ): Map<String, Any> {
        stop()

        val dims = computeStreamSize(deviceWidth, deviceHeight)
        streamWidth = dims.first
        streamHeight = dims.second

        val producer = textureRegistry.createSurfaceProducer()
        producer.setSize(streamWidth, streamHeight)
        val outputSurface = producer.surface
        val textureId = producer.id()

        synchronized(lock) {
            surfaceProducer = producer
            currentTextureId = textureId
            firstFrameRendered.set(false)
            fallbackNeeded.set(false)
            rollingFps.set(0)
            lastFrameAtMs.set(0L)
            lastError = ""
            running.set(true)

            val safeBitRate = bitRate.coerceIn(1_000_000, 12_000_000)
            val thread = Thread({
                streamLoop(
                    serial = serial.trim(),
                    width = streamWidth,
                    height = streamHeight,
                    bitRate = safeBitRate,
                    outputSurface = outputSurface
                )
            }, "AdbH264Stream").apply {
                isDaemon = true
                priority = Thread.MAX_PRIORITY - 1
            }
            workerThread = thread
            thread.start()
        }

        return mapOf(
            "textureId" to textureId,
            "width" to streamWidth,
            "height" to streamHeight
        )
    }

    fun getStats(): Map<String, Any> = mapOf(
        "active" to running.get(),
        "firstFrame" to firstFrameRendered.get(),
        "fps" to rollingFps.get(),
        "fallback" to fallbackNeeded.get(),
        "width" to streamWidth,
        "height" to streamHeight,
        "textureId" to currentTextureId,
        "lastFrameAtMs" to lastFrameAtMs.get(),
        "error" to lastError
    )

    fun stop() {
        running.set(false)
        val sock: Socket?
        val codec: MediaCodec?
        val producer: TextureRegistry.SurfaceProducer?
        val worker: Thread?
        synchronized(lock) {
            sock = activeSocket
            activeSocket = null
            codec = activeCodec
            activeCodec = null
            producer = surfaceProducer
            surfaceProducer = null
            worker = workerThread
            workerThread = null
            currentTextureId = -1L
            rollingFps.set(0)
        }
        try { sock?.close() } catch (_: Exception) {}
        try { worker?.join(350) } catch (_: Exception) {}
        releaseCodecQuietly(codec)
        try { producer?.release() } catch (_: Exception) {}
    }

    private fun computeStreamSize(rawW: Int, rawH: Int): Pair<Int, Int> {
        val w = if (rawW > 0) rawW.toDouble() else 1080.0
        val h = if (rawH > 0) rawH.toDouble() else 2400.0
        val longSide = max(w, h)
        val scale = if (longSide > MAX_LONG_SIDE) MAX_LONG_SIDE / longSide else 1.0
        val scaledW = align16((w * scale).roundToInt()).coerceAtLeast(MIN_DIM)
        val scaledH = align16((h * scale).roundToInt()).coerceAtLeast(MIN_DIM)
        return Pair(scaledW, scaledH)
    }

    private fun align16(value: Int): Int {
        val rounded = ((value + 8) / 16) * 16
        return rounded.coerceAtLeast(MIN_DIM)
    }

    private fun streamLoop(
        serial: String,
        width: Int,
        height: Int,
        bitRate: Int,
        outputSurface: Surface
    ) {
        var consecutiveFailures = 0
        while (running.get()) {
            var socket: Socket? = null
            var codec: MediaCodec? = null
            val sessionStartMs = System.currentTimeMillis()
            var sessionRenderedAny = false

            try {
                if (!ensureAdbDaemon()) {
                    throw IllegalStateException("ADB daemon is not listening on 127.0.0.1:$ADB_PORT")
                }

                socket = Socket()
                activeSocket = socket
                socket.tcpNoDelay = true
                socket.connect(InetSocketAddress(ADB_HOST, ADB_PORT), 2500)
                socket.soTimeout = 5000

                val out = socket.getOutputStream()
                val inp = socket.getInputStream()

                val transportCmd = if (serial.isEmpty()) "host:transport-any" else "host:transport:$serial"
                sendAdbCmd(out, transportCmd)
                readAdbStatus(inp, transportCmd)

                val recCmd =
                    "exec:screenrecord --output-format=h264 --bit-rate $bitRate --size ${width}x${height} -"
                sendAdbCmd(out, recCmd)
                readAdbStatus(inp, recCmd)

                // Read Annex-B stream cleanly, feeding SPS/PPS + video NALUs into MediaCodec
                var sps: ByteArray? = null
                var pps: ByteArray? = null
                var ptsUs = 0L
                val fpsWindowStart = longArrayOf(System.currentTimeMillis())
                val fpsCounter = intArrayOf(0)
                val bufferInfo = MediaCodec.BufferInfo()
                val parser = AnnexBParser()
                val readBuf = ByteArray(16 * 1024)

                while (running.get()) {
                    val n = try {
                        inp.read(readBuf)
                    } catch (e: java.net.SocketTimeoutException) {
                        if (!firstFrameRendered.get() &&
                            (System.currentTimeMillis() - sessionStartMs) > FIRST_FRAME_TIMEOUT_MS
                        ) {
                            throw IllegalStateException("Timed out waiting for H.264 stream keyframes")
                        }
                        drainDecoder(codec, bufferInfo, fpsWindowStart, fpsCounter) {
                            sessionRenderedAny = true
                        }
                        continue
                    }
                    if (n <= 0) {
                        break
                    }

                    val nalus = parser.push(readBuf, n)
                    for (nalu in nalus) {
                        if (!running.get()) break
                        val nalType = extractNalType(nalu) ?: continue
                        if (nalType == 7) {
                            sps = nalu
                        } else if (nalType == 8) {
                            pps = nalu
                        }

                        if (codec == null && sps != null && pps != null) {
                            codec = createConfiguredDecoder(width, height, sps, pps, outputSurface)
                            activeCodec = codec
                            consecutiveFailures = 0
                        }

                        val active = codec
                        if (active != null) {
                            feedDecoder(active, nalu, ptsUs)
                            ptsUs += 16_667L
                            drainDecoder(active, bufferInfo, fpsWindowStart, fpsCounter) {
                                sessionRenderedAny = true
                            }
                        }
                    }

                    if (codec == null &&
                        !firstFrameRendered.get() &&
                        (System.currentTimeMillis() - sessionStartMs) > FIRST_FRAME_TIMEOUT_MS
                    ) {
                        throw IllegalStateException("No H.264 SPS/PPS received from screenrecord")
                    }
                }
            } catch (e: Exception) {
                if (running.get()) {
                    lastError = e.message ?: e.toString()
                    Log.w(TAG, "H.264 stream iteration error: $lastError")
                    consecutiveFailures++
                    if (!firstFrameRendered.get() || consecutiveFailures >= 2) {
                        fallbackNeeded.set(true)
                        running.set(false)
                    }
                }
            } finally {
                val oldSock = socket
                if (activeSocket === oldSock) activeSocket = null
                try { oldSock?.close() } catch (_: Exception) {}

                val oldCodec = codec
                if (activeCodec === oldCodec) activeCodec = null
                releaseCodecQuietly(oldCodec)
            }

            if (running.get()) {
                if (!sessionRenderedAny && !firstFrameRendered.get()) {
                    consecutiveFailures++
                    if (consecutiveFailures >= 2) {
                        fallbackNeeded.set(true)
                        running.set(false)
                        break
                    }
                }
                // Seamless restart after Android's 180-second screenrecord limit (SurfaceProducer stays alive!)
                try { Thread.sleep(80) } catch (_: InterruptedException) { break }
            }
        }
    }

    private fun createConfiguredDecoder(
        width: Int,
        height: Int,
        sps: ByteArray,
        pps: ByteArray,
        surface: Surface
    ): MediaCodec {
        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height)
        format.setByteBuffer("csd-0", java.nio.ByteBuffer.wrap(sps))
        format.setByteBuffer("csd-1", java.nio.ByteBuffer.wrap(pps))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            format.setInteger(MediaFormat.KEY_LOW_LATENCY, 1)
        }
        val codec = MediaCodec.createDecoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        codec.configure(format, surface, null, 0)
        codec.start()
        return codec
    }

    private fun feedDecoder(codec: MediaCodec, nalu: ByteArray, ptsUs: Long) {
        try {
            val inIdx = codec.dequeueInputBuffer(5_000L)
            if (inIdx >= 0) {
                val inBuf = codec.getInputBuffer(inIdx)
                if (inBuf != null && nalu.size <= inBuf.capacity()) {
                    inBuf.clear()
                    inBuf.put(nalu)
                    codec.queueInputBuffer(inIdx, 0, nalu.size, ptsUs, 0)
                } else {
                    codec.queueInputBuffer(inIdx, 0, 0, ptsUs, 0)
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun drainDecoder(
        codec: MediaCodec?,
        info: MediaCodec.BufferInfo,
        fpsWindowStart: LongArray,
        fpsCounter: IntArray,
        onRendered: () -> Unit
    ) {
        if (codec == null) return
        try {
            while (running.get()) {
                val outIdx = codec.dequeueOutputBuffer(info, 0L)
                if (outIdx >= 0) {
                    codec.releaseOutputBuffer(outIdx, true)
                    val now = System.currentTimeMillis()
                    lastFrameAtMs.set(now)
                    firstFrameRendered.set(true)
                    onRendered()
                    fpsCounter[0]++
                    val elapsed = now - fpsWindowStart[0]
                    if (elapsed >= 1000L) {
                        rollingFps.set(((fpsCounter[0] * 1000L) / elapsed).toInt())
                        fpsCounter[0] = 0
                        fpsWindowStart[0] = now
                    }
                } else if (outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val outFmt = codec.outputFormat
                    val w = if (outFmt.containsKey(MediaFormat.KEY_WIDTH)) outFmt.getInteger(MediaFormat.KEY_WIDTH) else streamWidth
                    val h = if (outFmt.containsKey(MediaFormat.KEY_HEIGHT)) outFmt.getInteger(MediaFormat.KEY_HEIGHT) else streamHeight
                    if (w > 0 && h > 0) {
                        streamWidth = w
                        streamHeight = h
                    }
                } else {
                    break
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseCodecQuietly(codec: MediaCodec?) {
        if (codec == null) return
        try { codec.stop() } catch (_: Exception) {}
        try { codec.release() } catch (_: Exception) {}
    }

    private fun sendAdbCmd(out: java.io.OutputStream, cmd: String) {
        val bytes = cmd.toByteArray(Charsets.UTF_8)
        val header = String.format("%04x", bytes.size).toByteArray(Charsets.US_ASCII)
        out.write(header)
        out.write(bytes)
        out.flush()
    }

    private fun readAdbStatus(inp: InputStream, contextCmd: String) {
        val status = readExact(inp, 4)
        val s = String(status, Charsets.US_ASCII)
        if (s == "OKAY") return
        if (s == "FAIL") {
            val lenBytes = readExact(inp, 4)
            val len = String(lenBytes, Charsets.US_ASCII).toIntOrNull(16) ?: 0
            val msg = if (len in 1..4096) String(readExact(inp, len), Charsets.UTF_8) else "unknown"
            throw IllegalStateException("ADB $contextCmd failed: $msg")
        }
        throw IllegalStateException("Unexpected ADB status '$s' for $contextCmd")
    }

    private fun readExact(inp: InputStream, count: Int): ByteArray {
        val buf = ByteArray(count)
        var offset = 0
        while (offset < count) {
            val r = inp.read(buf, offset, count - offset)
            if (r < 0) throw IllegalStateException("ADB stream closed unexpectedly")
            offset += r
        }
        return buf
    }

    private fun extractNalType(nalu: ByteArray): Int? {
        if (nalu.size < 5) return null
        val startOffset = when {
            nalu[0] == 0.toByte() && nalu[1] == 0.toByte() && nalu[2] == 0.toByte() && nalu[3] == 1.toByte() -> 4
            nalu[0] == 0.toByte() && nalu[1] == 0.toByte() && nalu[2] == 1.toByte() -> 3
            else -> return null
        }
        if (startOffset >= nalu.size) return null
        return nalu[startOffset].toInt() and 0x1F
    }

    /**
     * Stateful Annex-B H.264 start-code splitter that yields complete NAL units
     * (including their leading `00 00 00 01` or `00 00 01` start code).
     */
    private class AnnexBParser {
        private val buffer = ByteArrayOutputStream(64 * 1024)

        fun push(chunk: ByteArray, length: Int): List<ByteArray> {
            buffer.write(chunk, 0, length)
            val data = buffer.toByteArray()
            val starts = ArrayList<Int>(8)
            var i = 0
            val limit = data.size - 3
            while (i <= limit) {
                if (data[i] == 0.toByte() && data[i + 1] == 0.toByte()) {
                    if (i + 3 < data.size && data[i + 2] == 0.toByte() && data[i + 3] == 1.toByte()) {
                        starts.add(i)
                        i += 4
                        continue
                    } else if (data[i + 2] == 1.toByte()) {
                        starts.add(i)
                        i += 3
                        continue
                    }
                }
                i++
            }
            if (starts.size < 2) {
                return emptyList()
            }
            val result = ArrayList<ByteArray>(starts.size - 1)
            for (idx in 0 until starts.size - 1) {
                val from = starts[idx]
                val to = starts[idx + 1]
                if (to > from) {
                    result.add(data.copyOfRange(from, to))
                }
            }
            val tailStart = starts.last()
            buffer.reset()
            buffer.write(data, tailStart, data.size - tailStart)
            return result
        }
    }
}
