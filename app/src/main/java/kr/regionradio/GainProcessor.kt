package kr.regionradio

import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.exp

/**
 * 재생되는 소리를 앱 안에서 키운다.
 * 키우지 않을 때(gain = 1)는 원음을 한 비트도 건드리지 않고 그대로 내보낸다.
 * 키울 때는 파형을 깎지 않고, 소리가 한계를 넘는 순간에만 전체 음량을 잠깐 낮췄다가
 * 천천히 되돌리는 방식(리미터)이라 음악이 찌그러지지 않는다.
 */
class GainProcessor : BaseAudioProcessor() {
    @Volatile
    var gain: Float = 1f

    private var channels = 2
    private var release = 0.0001f
    private var env = 1f // 현재 적용 중인 감쇠(1 = 감쇠 없음)

    override fun onConfigure(inputAudioFormat: AudioProcessor.AudioFormat): AudioProcessor.AudioFormat {
        if (inputAudioFormat.encoding != C.ENCODING_PCM_16BIT) {
            throw AudioProcessor.UnhandledAudioFormatException(inputAudioFormat)
        }
        channels = inputAudioFormat.channelCount.coerceAtLeast(1)
        release = 1f - exp(-1.0 / (RELEASE_SEC * inputAudioFormat.sampleRate)).toFloat()
        return inputAudioFormat
    }

    override fun onFlush() {
        env = 1f
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        val size = inputBuffer.remaining()
        if (size == 0) return
        val out = replaceOutputBuffer(size)
        val g = gain
        if (g <= 1.0001f && env >= 0.9999f) {
            out.put(inputBuffer) // 원음 그대로
            out.flip()
            return
        }
        val frame = FloatArray(channels)
        val frameBytes = channels * 2
        while (inputBuffer.remaining() >= frameBytes) {
            var peak = 0f
            for (c in 0 until channels) {
                val x = inputBuffer.short * g / 32768f
                frame[c] = x
                val a = abs(x)
                if (a > peak) peak = a
            }
            val need = if (peak > CEILING) CEILING / peak else 1f
            env = if (need < env) need else env + (1f - env) * release
            for (c in 0 until channels) {
                out.putShort((frame[c] * env * 32767f).toInt().coerceIn(-32768, 32767).toShort())
            }
        }
        inputBuffer.position(inputBuffer.limit())
        out.flip()
    }

    companion object {
        private const val CEILING = 0.94f // 약 -0.5dB
        private const val RELEASE_SEC = 0.4
    }
}
