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

The Mojo sample runs on Linux, including Docker and WSL. The Windows suite skips it. Docker uses Mojo 1.2.0 and builds the CPU executable with `mojo build -O3`.

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

The table reports 500×500 benchmarks for all 33 Windows-supported samples on 13 December 2026 on Windows 11 Pro x64 with an AMD Ryzen 7 5700X. OCaml used compiler version 5.4.1. Dart used SDK 3.14.3. FreeBASIC used compiler version 1.10.1. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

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

The runner compiles TypeScript with `tsc` during the build step and times the emitted JavaScript with Node.js.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| C | 38 ms | 44 ms | 1.67 MB |
| Nim | 40 ms | 51 ms | 2.29 MB |
| D | 42 ms | 54 ms | 7.6 MB |
| FreeBASIC | 43 ms | 49 ms | 5.8 MB |
| Rust | 54 ms | 61 ms | 1.72 MB |
| C++ | 54 ms | 61 ms | 1.77 MB |
| Odin | 55 ms | 62 ms | 6.12 MB |
| Fortran | 58 ms | 82 ms | 2.14 MB |
| Visual Basic | 64 ms | 137 ms | 8.37 MB |
| Crystal | 70 ms | 84 ms | 7.19 MB |
| C# | 71 ms | 138 ms | 8.26 MB |
| Zig | 77 ms | 85 ms | 6.41 MB |
| Dart | 102 ms | 119 ms | 11.77 MB |
| Ada | 118 ms | 147 ms | 1.9 MB |
| V | 123 ms | 135 ms | 4.12 MB |
| OCaml | 130 ms | 145 ms | 7.31 MB |
| Go | 140 ms | 176 ms | 29.67 MB |
| Delphi / Free Pascal | 141 ms | 146 ms | 2.32 MB |
| Haskell | 147 ms | 169 ms | 34.4 MB |
| Java | 159 ms | 262 ms | 72.85 MB |
| LuaJIT | 184 ms | 195 ms | 4.12 MB |
| Swift | 210 ms | 239 ms | 6.37 MB |
| JavaScript | 243 ms | 291 ms | 23.28 MB |
| Scala | 246 ms | 5428 ms | 357.61 MB |
| Kotlin/Native | 336 ms | 393 ms | 11.53 MB |
| Julia | 346 ms | 1074 ms | 1212.18 MB |
| TypeScript | 382 ms | 430 ms | 25.49 MB |
| F# | 427 ms | 527 ms | 26.52 MB |
| Lua | 3048 ms | 3058 ms | 3.58 MB |
| PHP | 3822 ms | 4010 ms | 88.09 MB |
| JRuby | 6570 ms | 8999 ms | 209.09 MB |
| Ruby | 8936 ms | 9053 ms | 56.91 MB |
| Python | 9566 ms | 9647 ms | 8.28 MB |

### Mojo in Docker

Mojo matched both TypeScript reference images. At 500×500, it rendered in **37 ms** and took **48 ms** for the full process.

## Lines of code

Counts include blank lines, comments, and local helper units used by each renderer. Build scripts, project files, and alternate implementations are excluded. JRuby shares Ruby's renderer and source count. LuaJIT shares Lua's renderer and source count.

| Sample | Source lines |
| --- | ---: |
| Ada | 1084 |
| C | 640 |
| C# | 538 |
| C++ | 496 |
| Crystal | 300 |
| D | 508 |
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
| Mojo | 242 |
| Nim | 410 |
| OCaml | 175 |
| Odin | 402 |
| PHP | 652 |
| Python | 321 |
| Ruby | 346 |
| Rust | 643 |
| Scala | 465 |
| Swift | 431 |
| TypeScript | 445 |
| V | 420 |
| Visual Basic | 509 |
| Zig | 520 |
