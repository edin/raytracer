from std.collections import List
from std.math import floor, sqrt
from std.sys import argv
from std.time import perf_counter_ns
from std.utils.numerics import inf, nan


@fieldwise_init
struct Vec(ImplicitlyCopyable, Movable):
    var x: Float64
    var y: Float64
    var z: Float64

    def __add__(self, other: Self) -> Self:
        return Self(self.x + other.x, self.y + other.y, self.z + other.z)

    def __sub__(self, other: Self) -> Self:
        return Self(self.x - other.x, self.y - other.y, self.z - other.z)

    def scale(self, k: Float64) -> Self:
        return Self(k * self.x, k * self.y, k * self.z)

    def multiply(self, other: Self) -> Self:
        return Self(self.x * other.x, self.y * other.y, self.z * other.z)

    def dot(self, other: Self) -> Float64:
        return self.x * other.x + self.y * other.y + self.z * other.z

    def length(self) -> Float64:
        return sqrt(self.dot(self))

    def unit(self) -> Self:
        return self.scale(1.0 / self.length())

    def cross(self, other: Self) -> Self:
        return Self(
            self.y * other.z - self.z * other.y,
            self.z * other.x - self.x * other.z,
            self.x * other.y - self.y * other.x,
        )


@fieldwise_init
struct Thing(Copyable, Movable):
    var is_plane: Bool
    var vector: Vec  # Plane normal or sphere center.
    var radius_squared: Float64

    def distance(self, origin: Vec, direction: Vec) -> Float64:
        # NaN marks a miss and fails both the closest-hit and shadow comparisons.
        if self.is_plane:
            var denominator = self.vector.dot(direction)
            if denominator > 0.0:
                return nan[DType.float64]()
            return (self.vector.dot(origin) + 0.0) / -denominator

        var offset = self.vector - origin
        var projection = offset.dot(direction)
        if projection < 0.0:
            return nan[DType.float64]()
        var discriminant = self.radius_squared - (
            offset.dot(offset) - projection * projection
        )
        if discriminant < 0.0:
            return nan[DType.float64]()
        var hit = projection - sqrt(discriminant)
        return hit if hit != 0.0 else nan[DType.float64]()


@fieldwise_init
struct Light(Copyable, Movable):
    var position: Vec
    var color: Vec


@fieldwise_init
struct Scene(Movable):
    var things: List[Thing]
    var lights: List[Light]

    def shadowed(
        self, point: Vec, direction: Vec, light_distance: Float64
    ) -> Bool:
        for thing in self.things:
            if thing.distance(point, direction) <= light_distance:
                return True
        return False

    def trace(self, origin: Vec, direction: Vec, depth: Int) -> Vec:
        var black = Vec(0.0, 0.0, 0.0)
        var grey = Vec(0.5, 0.5, 0.5)
        var white = Vec(1.0, 1.0, 1.0)
        var closest = -1
        var distance = inf[DType.float64]()
        for i in range(len(self.things)):
            var hit = self.things[i].distance(origin, direction)
            if hit <= distance:
                closest = i
                distance = hit
        if closest < 0:
            return black

        var thing = self.things[closest].copy()
        var point = direction.scale(distance) + origin
        var normal = thing.vector if thing.is_plane else (
            point - thing.vector
        ).unit()
        var reflection = direction - normal.scale(normal.dot(direction)).scale(
            2.0
        )
        var reflection_unit = reflection.unit()
        var white_tile = (
            thing.is_plane
            and (Int(floor(point.x)) + Int(floor(point.z))) % 2 != 0
        )
        var diffuse = black if thing.is_plane and not white_tile else white
        var specular = white if thing.is_plane else grey
        var roughness: Float64 = 150.0 if thing.is_plane else 250.0
        var color = black
        for light in self.lights:
            var offset = light.position - point
            var light_distance = offset.length()
            var light_direction = offset.scale(1.0 / light_distance)
            if self.shadowed(point, light_direction, light_distance):
                continue
            var illumination = light_direction.dot(normal)
            var highlight = light_direction.dot(reflection_unit)
            var diffuse_light = (
                light.color.scale(illumination) if illumination > 0.0 else black
            )
            var specular_light = (
                light.color.scale(highlight**roughness) if highlight
                > 0.0 else black
            )
            color = (
                color
                + diffuse_light.multiply(diffuse)
                + specular_light.multiply(specular)
            )

        if depth >= 5:
            return color + grey
        var reflectivity: Float64 = 0.1 if white_tile else 0.7
        return color + self.trace(point, reflection, depth + 1).scale(
            reflectivity
        )


def write_le(mut bytes: List[UInt8], offset: Int, value: Int, count: Int):
    for i in range(count):
        bytes[offset + i] = UInt8((value >> (8 * i)) & 255)


def channel(value: Float64) -> UInt8:
    return UInt8(Int(min(1.0, max(0.0, value)) * 255.0))


def main() raises:
    var args = argv()
    var width = 500
    var height = 500
    var output = String("mojo-raytracer.bmp")
    if (len(args) - 1) % 2 != 0:
        raise Error("Each option must have a value")
    for i in range(1, len(args), 2):
        if args[i] == "--width":
            width = Int(args[i + 1])
        elif args[i] == "--height":
            height = Int(args[i + 1])
        elif args[i] == "--output":
            output = String(args[i + 1])
        else:
            raise Error("Unknown option: " + String(args[i]))

    if width <= 0 or height <= 0 or width > ((0xFFFFFFFF - 54) // 4) // height:
        raise Error("Invalid bitmap dimensions")

    var scene = Scene(
        List[Thing](
            [
                Thing(True, Vec(0.0, 1.0, 0.0), 0.0),
                Thing(False, Vec(0.0, 1.0, -0.25), 1.0),
                Thing(False, Vec(-1.0, 0.5, 1.5), 0.25),
            ]
        ),
        List[Light](
            [
                Light(Vec(-2.0, 2.5, 0.0), Vec(0.49, 0.07, 0.07)),
                Light(Vec(1.5, 2.5, 1.5), Vec(0.07, 0.07, 0.49)),
                Light(Vec(1.5, 2.5, -1.5), Vec(0.07, 0.49, 0.071)),
                Light(Vec(0.0, 3.5, 0.0), Vec(0.21, 0.21, 0.35)),
            ]
        ),
    )
    var camera = Vec(3.0, 2.0, 4.0)
    var forward = (Vec(-1.0, 0.5, 0.0) - camera).unit()
    var right = forward.cross(Vec(0.0, -1.0, 0.0)).unit().scale(1.5)
    var up = forward.cross(right).unit().scale(1.5)

    var pixel_bytes = width * height * 4
    var bytes = List[UInt8](length=54 + pixel_bytes, fill=0)
    bytes[0] = 0x42
    bytes[1] = 0x4D
    write_le(bytes, 2, len(bytes), 4)
    write_le(bytes, 10, 54, 4)
    write_le(bytes, 14, 40, 4)
    write_le(bytes, 18, width, 4)
    write_le(bytes, 22, -height, 4)
    write_le(bytes, 26, 1, 2)
    write_le(bytes, 28, 32, 2)
    write_le(bytes, 34, pixel_bytes, 4)

    var started = perf_counter_ns()
    var w = Float64(width)
    var h = Float64(height)
    for y in range(height):
        var dy = -(Float64(y) - h / 2.0) / 2.0 / h
        for x in range(width):
            var dx = (Float64(x) - w / 2.0) / 2.0 / h
            var direction = (right.scale(dx) + up.scale(dy) + forward).unit()
            var color = scene.trace(camera, direction, 0)
            var offset = 54 + (y * width + x) * 4
            bytes[offset] = channel(color.z)
            bytes[offset + 1] = channel(color.y)
            bytes[offset + 2] = channel(color.x)
            bytes[offset + 3] = 255
    var elapsed = Float64(perf_counter_ns() - started) / 1_000_000.0

    with open(output, "w") as file:
        file.write_all(bytes[:])
    print(
        "render time_ms=",
        elapsed,
        " width=",
        width,
        " height=",
        height,
        ' output="',
        output,
        '"',
        sep="",
    )
