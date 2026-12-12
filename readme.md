# About

Raytracer benchmarks based on [Typescript](http://www.typescriptlang.org) sample.

## Workflow

The camera keeps a fixed vertical field of view. At the same height, wider renders show more of the scene on either side, and objects keep their proportions.

The samples use double-precision floating-point arithmetic for ray tracing to match the precision of JavaScript's `Number` type, which the TypeScript reference uses. They use each language's standard square-root operation and avoid approximate shortcuts such as fast inverse square root. The default benchmark renders run on a single thread.

For pixel checks, render each sample at **200×200** and **300×200**. Compare the dimensions and every decoded RGB channel with the corresponding TypeScript reference. An exact match has zero differing pixels. Use **500×500** for benchmark timings. [200×200 reference](references/typescript-200x200.bmp) · [300×200 reference](references/typescript-300x200.bmp)

Use the root `ray` wrapper as the default way to build, run, compare, and benchmark samples. Per-language `run.bat` and `run.sh` scripts are intentionally not used; commands live in `projects.xml` so the same workflow can run locally and later inside Docker.

On Windows, build the D sample from an x64 Visual Studio developer shell with LDC 1.43.0 on `PATH`.

The Lua samples need `lua` and `luajit` on `PATH`. Both run the same renderer and write BMPs with the Lua standard library.

The FreeBASIC sample uses `fbc64` from the Windows WinLibs bundle or `fbc` on Linux. Put the compiler on `PATH`.

The Dart sample needs the Dart SDK on `PATH`. The runner uses `dart compile exe` to build a native executable.

The OCaml sample needs `ocamlopt` and its configured C toolchain on `PATH`.

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

The table reports 500×500 benchmarks for all 33 samples on 12 December 2026 on Windows 11 Pro x64 with an AMD Ryzen 7 5700X. OCaml used compiler version 5.4.1. Dart used SDK 3.14.3. FreeBASIC used compiler version 1.10.1. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

The PHP runner requests tracing JIT through OPcache. On Windows with PHP 8.0–8.4, load OPcache in the CLI `php.ini` with `zend_extension=php_opcache.dll` if it is not already loaded. PHP 8.5 includes OPcache in the executable.

```cmd
ray time-all --width 500 --height 500
```

The table is sorted by render time. The timing columns show the second of two runs, rounded to the nearest millisecond. Render time comes from the sample's timer. Process time covers the full invocation, including startup and image output. Peak memory is the highest committed memory recorded for the Windows job, including child processes, across both runs. Timing and memory exclude the build step.

The Windows D build used LDC 1.43.0 with `-O3` and the Visual Studio linker.

Java, Scala, and JRuby used a 16 MB initial heap and Serial GC. Java and JRuby use a 64 MB heap limit, and Scala uses 128 MB per JVM, including its compiler.

The Lua samples used Lua 5.4.9 and LuaJIT 2.1.1795877850.

Fortran used a high-resolution elapsed clock for render timing.

C++ used `-O3`.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| C | 38 ms | 44 ms | 1.67 MB |
| C++ | 51 ms | 57 ms | 1.77 MB |
| Nim | 51 ms | 63 ms | 2.25 MB |
| FreeBASIC | 55 ms | 63 ms | 5.81 MB |
| Rust | 64 ms | 75 ms | 1.69 MB |
| Odin | 64 ms | 72 ms | 6.09 MB |
| Fortran | 72 ms | 103 ms | 2.13 MB |
| Zig | 78 ms | 89 ms | 6.28 MB |
| Crystal | 88 ms | 108 ms | 7.08 MB |
| Dart | 98 ms | 116 ms | 11.78 MB |
| Visual Basic | 98 ms | 179 ms | 25.2 MB |
| V | 117 ms | 128 ms | 4.12 MB |
| Ada | 127 ms | 157 ms | 1.91 MB |
| OCaml | 128 ms | 143 ms | 7.36 MB |
| Go | 136 ms | 173 ms | 29.7 MB |
| Delphi / Free Pascal | 140 ms | 150 ms | 2.3 MB |
| C# | 144 ms | 218 ms | 25.13 MB |
| Java | 151 ms | 263 ms | 69.32 MB |
| D | 166 ms | 177 ms | 8.06 MB |
| LuaJIT | 180 ms | 191 ms | 4.1 MB |
| Haskell | 183 ms | 207 ms | 34.37 MB |
| Swift | 223 ms | 264 ms | 6.39 MB |
| Kotlin/Native | 225 ms | 270 ms | 11.54 MB |
| JavaScript | 248 ms | 293 ms | 22.74 MB |
| Scala | 281 ms | 5503 ms | 349.93 MB |
| Julia | 361 ms | 1077 ms | 1212.32 MB |
| TypeScript | 381 ms | 1373 ms | 166.76 MB |
| F# | 428 ms | 529 ms | 26.54 MB |
| Lua | 2991 ms | 2999 ms | 3.67 MB |
| PHP | 3936 ms | 4120 ms | 89.02 MB |
| JRuby | 6144 ms | 8459 ms | 223.62 MB |
| Ruby | 8877 ms | 9004 ms | 57.01 MB |
| Python | 9798 ms | 9875 ms | 8.18 MB |

## Lines of code

Counts include blank lines, comments, and local helper units used by each renderer. Build scripts, project files, and alternate implementations are excluded. JRuby shares Ruby's renderer and source count. LuaJIT shares Lua's renderer and source count.

| Sample | Source lines |
| --- | ---: |
| Ada | 1084 |
| C | 640 |
| C# | 553 |
| C++ | 496 |
| Crystal | 300 |
| D | 523 |
| Dart | 211 |
| Delphi / Free Pascal | 773 |
| F# | 322 |
| Fortran | 599 |
| FreeBASIC | 240 |
| Go | 562 |
| Haskell | 321 |
| Java | 487 |
| JavaScript | 420 |
| JRuby | 346 |
| Julia | 385 |
| Kotlin/Native | 223 |
| Lua | 194 |
| LuaJIT | 194 |
| Nim | 410 |
| OCaml | 175 |
| Odin | 402 |
| PHP | 652 |
| Python | 321 |
| Ruby | 346 |
| Rust | 643 |
| Scala | 465 |
| Swift | 431 |
| TypeScript | 437 |
| V | 420 |
| Visual Basic | 512 |
| Zig | 520 |
