@file:OptIn(kotlinx.cinterop.ExperimentalForeignApi::class)

import kotlinx.cinterop.addressOf
import kotlinx.cinterop.convert
import kotlinx.cinterop.usePinned
import kotlin.math.floor
import kotlin.math.pow
import kotlin.math.sqrt
import kotlin.time.TimeSource
import platform.posix.fclose
import platform.posix.fopen
import platform.posix.fwrite

private data class Vector(val x: Double, val y: Double, val z: Double) {
    operator fun plus(v: Vector) = Vector(x + v.x, y + v.y, z + v.z)
    operator fun minus(v: Vector) = Vector(x - v.x, y - v.y, z - v.z)
    operator fun times(k: Double) = Vector(k * x, k * y, k * z)
    fun dot(v: Vector) = x * v.x + y * v.y + z * v.z
    fun length() = sqrt(dot(this))
    fun unit() = this * (1.0 / length())
    fun cross(v: Vector) = Vector(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x)
}

private data class Color(val r: Double, val g: Double, val b: Double) {
    operator fun plus(c: Color) = Color(r + c.r, g + c.g, b + c.b)
    operator fun times(c: Color) = Color(r * c.r, g * c.g, b * c.b)
    operator fun times(k: Double) = Color(k * r, k * g, k * b)
}

private val black = Color(0.0, 0.0, 0.0)
private val grey = Color(0.5, 0.5, 0.5)
private val white = Color(1.0, 1.0, 1.0)

private class Camera(val position: Vector, lookAt: Vector) {
    private val forward = (lookAt - position).unit()
    private val right = forward.cross(Vector(0.0, -1.0, 0.0)).unit() * 1.5
    private val up = forward.cross(right).unit() * 1.5

    fun ray(x: Int, y: Int, width: Int, height: Int): Ray {
        val dx = (x - width / 2.0) / 2.0 / height
        val dy = -(y - height / 2.0) / 2.0 / height
        return Ray(position, (right * dx + up * dy + forward).unit())
    }
}

private data class Ray(val start: Vector, val direction: Vector)
private data class Light(val position: Vector, val color: Color)
private data class Hit(val thing: Thing, val distance: Double)

private enum class Material(val specular: Color, val roughness: Double) {
    Shiny(grey, 250.0),
    Checkerboard(white, 150.0);

    private fun whiteTile(p: Vector) = (floor(p.x) + floor(p.z)).toInt() % 2 != 0

    fun diffuse(p: Vector) = if (this == Shiny || whiteTile(p)) white else black
    fun reflect(p: Vector) = if (this == Checkerboard && whiteTile(p)) 0.1 else 0.7
}

private interface Thing {
    val material: Material
    fun distance(ray: Ray): Double
    fun normal(position: Vector): Vector
}

private class Sphere(private val center: Vector, radius: Double) : Thing {
    private val radiusSquared = radius * radius
    override val material = Material.Shiny

    override fun distance(ray: Ray): Double {
        val offset = center - ray.start
        val projection = offset.dot(ray.direction)
        if (projection < 0.0) return Double.NaN
        val discriminant = radiusSquared - (offset.dot(offset) - projection * projection)
        if (discriminant < 0.0) return Double.NaN
        val distance = projection - sqrt(discriminant)
        return if (distance == 0.0) Double.NaN else distance
    }

    override fun normal(position: Vector) = (position - center).unit()
}

private class Plane(private val normal: Vector, private val offset: Double) : Thing {
    override val material = Material.Checkerboard

    override fun distance(ray: Ray): Double {
        val denominator = normal.dot(ray.direction)
        return if (denominator > 0.0) Double.NaN else (normal.dot(ray.start) + offset) / -denominator
    }

    override fun normal(position: Vector) = normal
}

private class Scene {
    val camera = Camera(Vector(3.0, 2.0, 4.0), Vector(-1.0, 0.5, 0.0))
    private val things = arrayOf<Thing>(
        Plane(Vector(0.0, 1.0, 0.0), 0.0),
        Sphere(Vector(0.0, 1.0, -0.25), 1.0),
        Sphere(Vector(-1.0, 0.5, 1.5), 0.5),
    )
    private val lights = arrayOf(
        Light(Vector(-2.0, 2.5, 0.0), Color(0.49, 0.07, 0.07)),
        Light(Vector(1.5, 2.5, 1.5), Color(0.07, 0.07, 0.49)),
        Light(Vector(1.5, 2.5, -1.5), Color(0.07, 0.49, 0.071)),
        Light(Vector(0.0, 3.5, 0.0), Color(0.21, 0.21, 0.35)),
    )

    private fun closestHit(ray: Ray): Hit? {
        var closest: Thing? = null
        var closestDistance = Double.POSITIVE_INFINITY
        for (thing in things) {
            val distance = thing.distance(ray)
            if (distance <= closestDistance) {
                closest = thing
                closestDistance = distance
            }
        }
        return closest?.let { Hit(it, closestDistance) }
    }

    private fun isShadowed(ray: Ray, lightDistance: Double): Boolean {
        for (thing in things) {
            if (thing.distance(ray) <= lightDistance) return true
        }
        return false
    }

    fun trace(ray: Ray, depth: Int = 0): Color {
        val hit = closestHit(ray) ?: return black
        val position = ray.direction * hit.distance + ray.start
        val normal = hit.thing.normal(position)
        val reflection = ray.direction - (normal * normal.dot(ray.direction)) * 2.0
        val reflectionUnit = reflection.unit()
        val material = hit.thing.material
        val diffuse = material.diffuse(position)
        var color = black
        for (light in lights) {
            val offset = light.position - position
            val lightDistance = offset.length()
            val direction = offset * (1.0 / lightDistance)
            if (isShadowed(Ray(position, direction), lightDistance)) continue
            val illumination = direction.dot(normal)
            val highlight = direction.dot(reflectionUnit)
            val diffuseLight = if (illumination > 0.0) light.color * illumination else black
            val specularLight = if (highlight > 0.0) light.color * highlight.pow(material.roughness) else black
            color = color + diffuseLight * diffuse + specularLight * material.specular
        }
        val reflected = if (depth >= 5) grey else trace(Ray(position, reflection), depth + 1) * material.reflect(position)
        return color + reflected
    }
}

private class Bitmap(private val width: Int, height: Int) {
    private val bytes = ByteArray(54 + width * height * 4)

    init {
        bytes[0] = 'B'.code.toByte()
        bytes[1] = 'M'.code.toByte()
        writeInt(2, bytes.size)
        writeInt(10, 54)
        writeInt(14, 40)
        writeInt(18, width)
        writeInt(22, -height)
        bytes[26] = 1
        bytes[28] = 32
        writeInt(34, bytes.size - 54)
    }

    private fun writeInt(offset: Int, value: Int) {
        for (index in 0..3) bytes[offset + index] = (value ushr (index * 8)).toByte()
    }

    fun setPixel(x: Int, y: Int, color: Color) {
        val offset = 54 + (y * width + x) * 4
        bytes[offset] = channel(color.b)
        bytes[offset + 1] = channel(color.g)
        bytes[offset + 2] = channel(color.r)
        bytes[offset + 3] = 255.toByte()
    }

    private fun channel(value: Double) = (value.coerceIn(0.0, 1.0) * 255.0).toInt().toByte()

    fun save(path: String) {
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
}

fun main(args: Array<String>) {
    var width = 500
    var height = 500
    var output = "kotlin-native-raytracer.bmp"
    require(args.size % 2 == 0) { "Each option must have a value" }
    for (i in args.indices step 2) {
        val value = args[i + 1]
        when (args[i]) {
            "--width" -> width = value.toInt()
            "--height" -> height = value.toInt()
            "--output" -> output = value
            else -> error("Unknown option ${args[i]}")
        }
    }
    require(width > 0 && height > 0 && width.toLong() * height <= (Int.MAX_VALUE - 54) / 4) {
        "Invalid bitmap dimensions"
    }
    val image = Bitmap(width, height)
    val scene = Scene()
    val start = TimeSource.Monotonic.markNow()
    for (y in 0 until height) {
        for (x in 0 until width) image.setPixel(x, y, scene.trace(scene.camera.ray(x, y, width, height)))
    }
    val elapsed = start.elapsedNow().inWholeNanoseconds / 1_000_000.0
    image.save(output)
    println("render time_ms=$elapsed width=$width height=$height output=\"$output\"")
}
