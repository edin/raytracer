import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public class RayTracer {
    public static void main(String[] args) throws IOException {
        BenchmarkOptions options = BenchmarkOptions.parse(args);
        long start = System.nanoTime();
        Image image = new Image(options.width, options.height);
        Scene scene = new Scene();
        RayTracerEngine tracer = new RayTracerEngine();
        tracer.render(scene, image);
        long t = System.nanoTime() - start;

        image.save(options.output);
        double timeMs = t / 1000000.0;
        System.out.printf(Locale.US, "render time_ms=%.4f width=%d height=%d output=\"%s\"%n", timeMs, options.width, options.height, options.output);
    }
}

class BenchmarkOptions {
    public int width = 500;
    public int height = 500;
    public String output = "java-ray.bmp";

    public static BenchmarkOptions parse(String[] args) {
        BenchmarkOptions options = new BenchmarkOptions();

        for (int i = 0; i < args.length; i++) {
            String name = args[i];
            String value = i + 1 < args.length ? args[i + 1] : "";

            if (name.equals("--width") && !value.isEmpty()) {
                options.width = Integer.parseInt(value);
                i++;
            } else if (name.equals("--height") && !value.isEmpty()) {
                options.height = Integer.parseInt(value);
                i++;
            } else if (name.equals("--output") && !value.isEmpty()) {
                options.output = value;
                i++;
            }
        }

        return options;
    }
}

class Vector {
    public double x;
    public double y;
    public double z;

    public Vector(double x, double y, double z) {
        this.x = x;
        this.y = y;
        this.z = z;
    }

    public Vector times(double k) {
        return new Vector(k * x, k * y, k * z);
    }

    public Vector minus(Vector v) {
        return new Vector(x - v.x, y - v.y, z - v.z);
    }

    public Vector plus(Vector v) {
        return new Vector(x + v.x, y + v.y, z + v.z);
    }

    public double dot(Vector v) {
        return x * v.x + y * v.y + z * v.z;
    }

    public double mag() {
        return Math.sqrt(x * x + y * y + z * z);
    }

    public Vector norm() {
        double mag = this.mag();
        double div = (mag == 0) ? Double.POSITIVE_INFINITY : 1.0 / mag;
        return this.times(div);
    }

    public Vector cross(Vector v) {
        return new Vector(y * v.z - z * v.y, z * v.x - x * v.z, x * v.y - y * v.x);
    }
}

class Color {
    public double r;
    public double g;
    public double b;

    public Color(double r, double g, double b) {
        this.r = r;
        this.g = g;
        this.b = b;
    }

    public Color scale(double k) {
        return new Color(k * r, k * g, k * b);
    }

    public Color plus(Color v) {
        return new Color(r + v.r, g + v.g, b + v.b);
    }

    public Color times(Color v) {
        return new Color(r * v.r, g * v.g, b * v.b);
    }

    static Color white = new Color(1.0, 1.0, 1.0);
    static Color grey = new Color(0.5, 0.5, 0.5);
    static Color black = new Color(0.0, 0.0, 0.0);
    static Color background = Color.black;
    static Color defaultColor = Color.black;

}

class Camera {
    public Vector forward;
    public Vector right;
    public Vector up;
    public Vector pos;

    public Camera(Vector pos, Vector lookAt) {
        Vector down = new Vector(0.0, -1.0, 0.0);
        this.pos = pos;
        this.forward = lookAt.minus(this.pos).norm();
        this.right = this.forward.cross(down).norm().times(1.5);
        this.up = this.forward.cross(right).norm().times(1.5);
    }

    public Vector getPoint(int x, int y, int screenWidth, int screenHeight) {
        double recenterX = (x - (screenWidth / 2.0)) / 2.0 / screenHeight;
        double recenterY = -(y - (screenHeight / 2.0)) / 2.0 / screenHeight;
        return forward.plus(right.times(recenterX)).plus(up.times(recenterY)).norm();
    }
}

class Ray {
    public Vector start;
    public Vector dir;

    public Ray() {
    }

    public Ray(Vector start, Vector dir) {
        this.start = start;
        this.dir = dir;
    }
}

class Intersection {
    public Thing thing;
    public Ray ray;
    public double dist;

    public Intersection(Thing thing, Ray ray, double dist) {
        this.thing = thing;
        this.ray = ray;
        this.dist = dist;
    }
}

interface Surface {
    public Color diffuse(Vector pos);

    public Color specular(Vector pos);

    public double reflect(Vector pos);

    public double roughness();
}

interface Thing {
    public Intersection intersect(Ray ray);

    public Vector normal(Vector pos);

    public Surface surface();
}

class Light {
    Vector pos;
    Color color;

    public Light(Vector pos, Color color) {
        this.pos = pos;
        this.color = color;
    }
}

class Sphere implements Thing {
    public double radius2;
    public Vector center;
    public Surface surface;

    public Sphere(Vector center, double radius, Surface surface) {
        this.radius2 = radius * radius;
        this.center = center;
        this.surface = surface;
    }

    public Vector normal(Vector pos) {
        return pos.minus(this.center).norm();
    }

    public Intersection intersect(Ray ray) {
        Vector eo = this.center.minus(ray.start);
        double v = eo.dot(ray.dir);
        double dist = 0;
        if (v >= 0) {
            double disc = this.radius2 - (eo.dot(eo) - v * v);
            if (disc >= 0) {
                dist = v - Math.sqrt(disc);
                return new Intersection(this, ray, dist);
            }
        }
        return null;
    }

    @Override
    public Surface surface() {
        return this.surface;
    }
}

class Plane implements Thing {
    private Vector norm;
    public Surface surface;
    private double offset;

    public Vector normal(Vector pos) {
        return this.norm;
    }

    public Intersection intersect(Ray ray) {
        double denom = norm.dot(ray.dir);
        if (denom > 0) {
            return null;
        }
        double dist = (norm.dot(ray.start) + offset) / (-denom);
        return new Intersection(this, ray, dist);
    }

    public Plane(Vector norm, double offset, Surface surface) {
        this.surface = surface;
        this.norm = norm;
        this.offset = offset;
    }

    @Override
    public Surface surface() {
        return surface;
    }
}

class Surfaces {
    public static Surface shiny = new Surface() {
        @Override
        public Color diffuse(Vector pos) {
            return Color.white;
        }

        @Override
        public Color specular(Vector pos) {
            return Color.grey;
        }

        @Override
        public double reflect(Vector pos) {
            return 0.7;
        }

        @Override
        public double roughness() {
            return 250;
        }
    };

    public static Surface checkerboard = new Surface() {
        @Override
        public Color diffuse(Vector pos) {
            if ((Math.floor(pos.z) + Math.floor(pos.x)) % 2 != 0) {
                return Color.white;
            }
            return Color.black;
        }

        @Override
        public Color specular(Vector pos) {
            return Color.white;
        }

        @Override
        public double reflect(Vector pos) {
            if ((Math.floor(pos.z) + Math.floor(pos.x)) % 2 != 0) {
                return 0.1;
            }
            return 0.7;
        }

        @Override
        public double roughness() {
            return 150;
        }
    };
}

class Scene {
    public List<Thing> things = new ArrayList<Thing>();
    public List<Light> lights = new ArrayList<Light>();
    public Camera camera;

    public Scene() {
        things.add(new Plane(new Vector(0.0, 1.0, 0.0), 0.0, Surfaces.checkerboard));
        things.add(new Sphere(new Vector(0.0, 1.0, -0.25), 1.0, Surfaces.shiny));
        things.add(new Sphere(new Vector(-1.0, 0.5, 1.5), 0.5, Surfaces.shiny));

        lights.add(new Light(new Vector(-2.0, 2.5, 0.0), new Color(0.49, 0.07, 0.07)));
        lights.add(new Light(new Vector(1.5, 2.5, 1.5), new Color(0.07, 0.07, 0.49)));
        lights.add(new Light(new Vector(1.5, 2.5, -1.5), new Color(0.07, 0.49, 0.071)));
        lights.add(new Light(new Vector(0.0, 3.5, 0.0), new Color(0.21, 0.21, 0.35)));

        camera = new Camera(new Vector(3.0, 2.0, 4.0), new Vector(-1.0, 0.5, 0.0));
    }
}

class RayTracerEngine {
    private int maxDepth = 5;

    private Intersection intersections(Ray ray, Scene scene) {
        double closest = Double.POSITIVE_INFINITY;
        Intersection closestInter = null;
        for (Thing thing : scene.things) {
            Intersection inter = thing.intersect(ray);
            if (inter != null && inter.dist < closest) {
                closestInter = inter;
                closest = inter.dist;
            }
        }
        return closestInter;
    }

    private Color traceRay(Ray ray, Scene scene, int depth) {
        Intersection isect = intersections(ray, scene);
        if (isect == null) {
            return Color.background;
        }
        return shade(isect, scene, depth);
    }

    private Color shade(Intersection isect, Scene scene, int depth) {
        Vector d = isect.ray.dir;
        Vector pos = d.times(isect.dist).plus(isect.ray.start);
        Vector normal = isect.thing.normal(pos);

        Vector reflectDir = d.minus(normal.times(normal.dot(d)).times(2));
        Color naturalColor = Color.background.plus(getNaturalColor(isect.thing, pos, normal, reflectDir, scene));

        Color reflectedColor = Color.grey;
        if (depth < this.maxDepth) {
            reflectedColor = getReflectionColor(isect.thing, pos, normal, reflectDir, scene, depth);
        }
        return naturalColor.plus(reflectedColor);
    }

    private Color getReflectionColor(Thing thing, Vector pos, Vector normal, Vector rd, Scene scene, int depth) {
        Color color = traceRay(new Ray(pos, rd), scene, depth + 1);
        double reflect = thing.surface().reflect(pos);
        return color.scale(reflect);
    }

    private Color getNaturalColor(Thing thing, Vector pos, Vector norm, Vector rd, Scene scene) {
        Color color = Color.black;
        for (Light light : scene.lights) {
            Vector ldis = light.pos.minus(pos);
            Vector livec = ldis.norm();
            Ray ray = new Ray(pos, livec);

            Intersection neatIsect = intersections(ray, scene);
            boolean isInShadow = (neatIsect != null) && (neatIsect.dist <= ldis.mag());

            if (!isInShadow) {
                double illum = livec.dot(norm);
                double specular = livec.dot(rd.norm());

                Color lcolor = Color.defaultColor;
                Color scolor = Color.defaultColor;

                if (illum > 0) {
                    lcolor = light.color.scale(illum);
                }

                if (specular > 0) {
                    scolor = light.color.scale(Math.pow(specular, thing.surface().roughness()));
                }
                Color surfDiffuse = thing.surface().diffuse(pos);
                Color surfSpecular = thing.surface().specular(pos);
                color = color.plus(lcolor.times(surfDiffuse)).plus(scolor.times(surfSpecular));
            }

        }
        return color;
    }

    public void render(Scene scene, Image img) {
        int h = img.getHeight();
        int w = img.getWidth();
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                Vector point = scene.camera.getPoint(x, y, w, h);
                Ray ray = new Ray(scene.camera.pos, point);
                Color color = this.traceRay(ray, scene, 0);
                img.setColor(x, y, color);
            }
        }
    }
}

class Image {
    private static final int HEADER_SIZE = 54;
    private final int width;
    private final int height;
    private final byte[] pixels;

    public Image(int width, int height) {
        this.width = width;
        this.height = height;
        this.pixels = new byte[Math.multiplyExact(Math.multiplyExact(width, height), 4)];
    }

    public int getWidth() {
        return width;
    }

    public int getHeight() {
        return height;
    }

    public void setColor(int x, int y, Color color) {
        int offset = (y * width + x) * 4;
        pixels[offset] = legalize(color.b);
        pixels[offset + 1] = legalize(color.g);
        pixels[offset + 2] = legalize(color.r);
        pixels[offset + 3] = (byte) 255;
    }

    private static byte legalize(double c) {
        int x = (int) (c * 255);
        if (x < 0) {
            x = 0;
        } else if (x > 255) {
            x = 255;
        }
        return (byte) x;
    }

    public void save(String fileName) throws IOException {
        var header = ByteBuffer.allocate(HEADER_SIZE).order(ByteOrder.LITTLE_ENDIAN);
        header.put((byte) 'B').put((byte) 'M');
        header.putInt(Math.addExact(HEADER_SIZE, pixels.length));
        header.putInt(0); // Reserved
        header.putInt(HEADER_SIZE); // Pixel data offset

        header.putInt(40); // BITMAPINFOHEADER size
        header.putInt(width);
        header.putInt(-height); // Top-down rows
        header.putShort((short) 1); // Planes
        header.putShort((short) 32); // Bits per pixel
        header.putInt(0); // Uncompressed
        header.putInt(pixels.length);
        // The remaining resolution and palette fields are zero-initialized.

        try (var output = new FileOutputStream(fileName)) {
            output.write(header.array());
            output.write(pixels);
        }
    }
}
