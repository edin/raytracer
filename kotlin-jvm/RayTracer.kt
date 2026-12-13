import java.io.File

fun main(args: Array<String>) = render(args, "kotlin-jvm-raytracer.bmp") { path, bytes ->
    File(path).writeBytes(bytes)
}
