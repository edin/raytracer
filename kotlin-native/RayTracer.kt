@file:OptIn(kotlinx.cinterop.ExperimentalForeignApi::class)

import kotlinx.cinterop.addressOf
import kotlinx.cinterop.convert
import kotlinx.cinterop.usePinned
import platform.posix.fclose
import platform.posix.fopen
import platform.posix.fwrite

fun main(args: Array<String>) = render(args, "kotlin-native-raytracer.bmp", ::writeBitmap)

private fun writeBitmap(path: String, bytes: ByteArray) {
    val file = fopen(path, "wb") ?: error("Could not open $path")
    try {
        bytes.usePinned {
            check(fwrite(it.addressOf(0), 1.convert(), bytes.size.convert(), file).toLong() == bytes.size.toLong()) {
                "Could not write $path"
            }
        }
    } finally {
        check(fclose(file) == 0) { "Could not close $path" }
    }
}
