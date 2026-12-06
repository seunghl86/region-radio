package kr.regionradio

import androidx.media3.common.C
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.BaseAudioProcessor
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.tanh

/**
 * 재생되는 소리 자체를 앱 안에서 키운다(기기 음향 효과에 기대지 않음).
 * 너무 커진 부분은 부드럽게 눌러 찢어지는 소리를 줄인다.
 */
class GainProcessor : BaseAudioProcessor() {
    @Volatile
    var gain: Float = 1f

    override fun onConfigure(inputAudioFormat: AudioProcessor.AudioFormat): AudioProcessor.AudioFormat {
        if (inputAudioFormat.encoding != C.ENCODING_PCM_16BIT) {
            throw AudioProcessor.UnhandledAudioFormatException(inputAudioFormat)
        }
        return inputAudioFormat
    }

    override fun queueInput(inputBuffer: ByteBuffer) {
        val size = inputBuffer.remaining()
        if (size == 0) return
        val out = replaceOutputBuffer(size)
        val g = gain
        while (inputBuffer.remaining() >= 2) {
            var x = inputBuffer.short * g / 32768f
            val a = abs(x)
            if (a > KNEE) {
                val y = KNEE + (1f - KNEE) * tanh(((a - KNEE) / (1f - KNEE)).toDouble()).toFloat()
                x = if (x < 0) -y else y
            }
            out.putShort((x * 32767f).toInt().coerceIn(-32768, 32767).toShort())
        }
        inputBuffer.position(inputBuffer.limit())
        out.flip()
    }

    companion object {
        private const val KNEE = 0.8f
    }
}
