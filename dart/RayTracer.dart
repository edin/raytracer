import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

class Vector {
  const Vector(this.x, this.y, this.z);

  final double x, y, z;

  Vector operator +(Vector v) => Vector(x + v.x, y + v.y, z + v.z);
  Vector operator -(Vector v) => Vector(x - v.x, y - v.y, z - v.z);
  Vector operator *(double k) => Vector(k * x, k * y, k * z);
  Vector multiply(Vector v) => Vector(x * v.x, y * v.y, z * v.z);
  double dot(Vector v) => x * v.x + y * v.y + z * v.z;
  double get length => math.sqrt(dot(this));
  Vector get unit => this * (1.0 / length);
  Vector cross(Vector v) =>
      Vector(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x);
}

const black = Vector(0, 0, 0);
const grey = Vector(0.5, 0.5, 0.5);
const white = Vector(1, 1, 1);

sealed class Thing {
  const Thing();

  // A miss is NaN so it never satisfies a distance comparison.
  double distance(Vector origin, Vector direction);
  Vector normalAt(Vector point);
}

class Sphere extends Thing {
  const Sphere(this.center, this.radiusSquared);

  final Vector center;
  final double radiusSquared;

  @override
  double distance(Vector origin, Vector direction) {
    final offset = center - origin;
    final projection = offset.dot(direction);
    if (projection < 0) return double.nan;
    final discriminant =
        radiusSquared - (offset.dot(offset) - projection * projection);
    if (discriminant < 0) return double.nan;
    final hit = projection - math.sqrt(discriminant);
    return hit == 0 ? double.nan : hit;
  }

  @override
  Vector normalAt(Vector point) => (point - center).unit;
}

class Plane extends Thing {
  const Plane(this.normal, this.offset);

  final Vector normal;
  final double offset;

  @override
  double distance(Vector origin, Vector direction) {
    final denominator = normal.dot(direction);
    return denominator > 0
        ? double.nan
        : (normal.dot(origin) + offset) / -denominator;
  }

  @override
  Vector normalAt(Vector point) => normal;
}

const things = <Thing>[
  Plane(Vector(0, 1, 0), 0),
  Sphere(Vector(0, 1, -0.25), 1),
  Sphere(Vector(-1, 0.5, 1.5), 0.25),
];

const lights = [
  (Vector(-2, 2.5, 0), Vector(0.49, 0.07, 0.07)),
  (Vector(1.5, 2.5, 1.5), Vector(0.07, 0.07, 0.49)),
  (Vector(1.5, 2.5, -1.5), Vector(0.07, 0.49, 0.071)),
  (Vector(0, 3.5, 0), Vector(0.21, 0.21, 0.35)),
];

bool isShadowed(Vector point, Vector direction, double lightDistance) {
  for (final thing in things) {
    if (thing.distance(point, direction) <= lightDistance) return true;
  }
  return false;
}

Vector trace(Vector origin, Vector direction, int depth) {
  Thing? closest;
  var distance = double.infinity;
  for (final thing in things) {
    final hit = thing.distance(origin, direction);
    if (hit <= distance) {
      closest = thing;
      distance = hit;
    }
  }
  if (closest == null) return black;

  final point = direction * distance + origin;
  final normal = closest.normalAt(point);
  final reflection = direction - (normal * normal.dot(direction)) * 2.0;
  final reflectionUnit = reflection.unit;
  final checkerboard = closest is Plane;
  final whiteTile = checkerboard && (point.x.floor() + point.z.floor()).isOdd;
  final diffuse = checkerboard && !whiteTile ? black : white;
  final specular = checkerboard ? white : grey;
  final roughness = checkerboard ? 150.0 : 250.0;

  var color = black;
  for (final (position, tint) in lights) {
    final offset = position - point;
    final lightDistance = offset.length;
    final lightDirection = offset * (1.0 / lightDistance);
    if (isShadowed(point, lightDirection, lightDistance)) continue;
    final illumination = lightDirection.dot(normal);
    final highlight = lightDirection.dot(reflectionUnit);
    final diffuseLight = illumination > 0 ? tint * illumination : black;
    final specularLight = highlight > 0
        ? tint * math.pow(highlight, roughness).toDouble()
        : black;
    color =
        color +
        diffuseLight.multiply(diffuse) +
        specularLight.multiply(specular);
  }

  final reflected = depth >= 5
      ? grey
      : trace(point, reflection, depth + 1) * (whiteTile ? 0.1 : 0.7);
  return color + reflected;
}

class Bitmap {
  Bitmap(this.width, int height) : bytes = Uint8List(54 + width * height * 4) {
    final header = ByteData.sublistView(bytes, 0, 54);
    const endian = Endian.little;
    header.setUint8(0, 0x42);
    header.setUint8(1, 0x4d);
    header.setUint32(2, bytes.length, endian);
    header.setUint32(10, 54, endian);
    header.setUint32(14, 40, endian);
    header.setInt32(18, width, endian);
    header.setInt32(22, -height, endian);
    header.setUint16(26, 1, endian);
    header.setUint16(28, 32, endian);
    header.setUint32(34, bytes.length - 54, endian);
  }

  final int width;
  final Uint8List bytes;

  static int channel(double value) => (value.clamp(0.0, 1.0) * 255.0).floor();

  void setPixel(int x, int y, Vector color) {
    final offset = 54 + (y * width + x) * 4;
    bytes[offset] = channel(color.z);
    bytes[offset + 1] = channel(color.y);
    bytes[offset + 2] = channel(color.x);
    bytes[offset + 3] = 255;
  }

  void save(String path) => File(path).writeAsBytesSync(bytes);
}

void main(List<String> args) {
  var width = 500;
  var height = 500;
  var output = 'dart-raytracer.bmp';
  if (args.length.isOdd) throw FormatException('Each option must have a value');
  for (var i = 0; i < args.length; i += 2) {
    final value = args[i + 1];
    switch (args[i]) {
      case '--width':
        width = int.parse(value);
      case '--height':
        height = int.parse(value);
      case '--output':
        output = value;
      default:
        throw FormatException('Unknown option ${args[i]}');
    }
  }
  if (width <= 0 || height <= 0 || width > ((0xffffffff - 54) ~/ 4) ~/ height) {
    throw FormatException('Invalid bitmap dimensions');
  }

  final bitmap = Bitmap(width, height);
  const camera = Vector(3, 2, 4);
  final forward = (const Vector(-1, 0.5, 0) - camera).unit;
  final right = forward.cross(const Vector(0, -1, 0)).unit * 1.5;
  final up = forward.cross(right).unit * 1.5;
  final timer = Stopwatch()..start();
  for (var y = 0; y < height; y++) {
    final dy = -(y - height / 2.0) / 2.0 / height;
    for (var x = 0; x < width; x++) {
      final dx = (x - width / 2.0) / 2.0 / height;
      final direction = (right * dx + up * dy + forward).unit;
      bitmap.setPixel(x, y, trace(camera, direction, 0));
    }
  }
  timer.stop();
  bitmap.save(output);
  final elapsed = (timer.elapsedMicroseconds / 1000.0).toStringAsFixed(3);
  print('render time_ms=$elapsed width=$width height=$height output="$output"');
}
