## Ada implementation

This requires some Ada 202x features.

The sample builds from five Ada source files. `main.adb` handles command-line options and timing. `raytracer.ads` exposes the renderer, and `raytracer.adb` contains the scene, geometry, and lighting. `bitmap.ads` and `bitmap.adb` define the pixel buffer and write the BMP file.

The original implementation explored four representations of `Thing_Type`. The `objects.ad?_*` files preserve those implementations for reference:

* `fptr` uses function pointers, much the same way some other languages implement object-oriented programming (C, Oberon).
* `nondiscriminated` uses a kludge to implement the same thing without variant.
* `tagged` uses "tagged records", Ada's mechanism for object-oriented programming.
* `variant` uses "variant records", akin to what other languages call "union" types. These are also known as "discriminated" records on account of the discriminant used to define `Thing_Type`.

The active renderer uses the variant record in its nested `Objects` package.
