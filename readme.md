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

The experimental CX sample runs on Windows and needs GCC plus a CX compiler with tagged-union method support. Put `cx` on `PATH` or set `RAY_CX` to the compiler executable.

The Mojo sample runs on Linux, including Docker and WSL. The Windows suite skips it. Docker uses Mojo 1.2.0 and builds the CPU executable with `mojo build -O3`.

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

The table reports 500×500 benchmarks for 35 samples. The Windows results use Windows 11 Pro x64 on an AMD Ryzen 7 5700X. The Mojo row uses Ubuntu on WSL with Mojo 1.2.0 and `-O3`. Its timings average the last 11 of 12 runs. Its memory figure is peak RSS from a separate WSL run. OCaml used compiler version 5.4.1. Dart used SDK 3.14.3. FreeBASIC used compiler version 1.10.1. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

The PHP runner requests tracing JIT through OPcache. On Windows, it loads the OPcache DLL automatically for PHP 8.0–8.4 when needed. PHP 8.5 uses built-in OPcache.

```cmd
ray time-all --width 500 --height 500
```

The table is sorted by render time. The timing columns show the second of two runs, rounded to the nearest millisecond. Render time comes from the sample's timer. Process time covers the full invocation, including startup and image output. On Windows, peak memory is the highest committed memory recorded for the job, including child processes, across both runs. Timing and memory exclude the build step.

The Windows D build used LDC 1.43.0 with `-O3` and the Visual Studio linker.

Java, Scala, and JRuby used a 16 MB initial heap and Serial GC. Java and JRuby use a 64 MB heap limit, and the Scala renderer uses a 128 MB heap limit.

The Lua samples used Lua 5.4.9 and LuaJIT 2.1.1795877850.

Fortran used a high-resolution elapsed clock for render timing.

The runner compiles TypeScript with `tsc` during the build step and times the emitted JavaScript with Node.js.

The Kotlin rows come from a separate Windows run with Kotlin 2.2.21. Kotlin/JVM needs `kotlinc` and Java 11 or newer on `PATH`. The runner compiles a self-contained JAR and uses a 64 MB heap limit with Serial GC.

The C#, F#, and Visual Basic rows were refreshed in separate Windows benchmark runs with .NET SDK 10.0.400. Scala was rerun on Windows with OpenJDK 21.0.3. The Scala build packages a standalone JAR, and the runner times its execution with `java -jar`. Swift was rerun with Swift 6.3.2 and `-O`, and C and C++ with TDM-GCC 10.3.0 and `-O3`. Ada was rerun with GNAT 10.3.0 and `-O3`. PHP was rerun with PHP 8.4.5, the OPcache DLL explicitly loaded, and tracing JIT active with a 64 MB buffer. Go was rerun with Go 1.23.1 and direct BMP output. CX was measured with the compiler from checkout `4d1af25` and GCC `-O2`. The Pascal sample was rerun with Free Pascal 3.2.2 and `-O2`. Zig was rerun with Zig 0.16.0 in ReleaseFast mode. These rows average the last 11 of 12 runs, and peak memory covers all 12.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| Zig | 31 ms | 38 ms | 6.28 MB |
| C | 32 ms | 37 ms | 1.66 MB |
| C++ | 37 ms | 43 ms | 1.76 MB |
| Mojo (WSL) | 37 ms | 48 ms | 11.7 MiB |
| Nim | 40 ms | 51 ms | 2.29 MB |
| D | 42 ms | 54 ms | 7.6 MB |
| FreeBASIC | 43 ms | 49 ms | 5.8 MB |
| CX (experimental) | 47 ms | 53 ms | 1.66 MB |
| Visual Basic | 53 ms | 125 ms | 8.61 MB |
| C# | 53 ms | 122 ms | 8.32 MB |
| Rust | 54 ms | 61 ms | 1.72 MB |
| Odin | 55 ms | 62 ms | 6.12 MB |
| Fortran | 58 ms | 82 ms | 2.14 MB |
| Crystal | 70 ms | 84 ms | 7.19 MB |
| Go | 83 ms | 91 ms | 18.40 MB |
| Ada | 90 ms | 120 ms | 1.89 MB |
| Dart | 102 ms | 119 ms | 11.77 MB |
| Delphi / Free Pascal | 111 ms | 119 ms | 2.31 MB |
| V | 123 ms | 135 ms | 4.12 MB |
| F# | 129 ms | 232 ms | 26.63 MB |
| OCaml | 130 ms | 145 ms | 7.31 MB |
| Kotlin/JVM | 143 ms | 265 ms | 54.77 MB |
| Swift | 146 ms | 176 ms | 6.46 MB |
| Haskell | 147 ms | 169 ms | 34.4 MB |
| Java | 159 ms | 262 ms | 72.85 MB |
| LuaJIT | 184 ms | 195 ms | 4.12 MB |
| Kotlin/Native | 229 ms | 280 ms | 11.52 MB |
| JavaScript | 243 ms | 291 ms | 23.28 MB |
| Scala | 270 ms | 1040 ms | 138.98 MB |
| Julia | 346 ms | 1074 ms | 1212.18 MB |
| TypeScript | 382 ms | 430 ms | 25.49 MB |
| PHP | 2974 ms | 3153 ms | 89.08 MB |
| Lua | 3048 ms | 3058 ms | 3.58 MB |
| JRuby | 6570 ms | 8999 ms | 209.09 MB |
| Ruby | 8936 ms | 9053 ms | 56.91 MB |
| Python | 9566 ms | 9647 ms | 8.28 MB |

Mojo matched the TypeScript references at 200×200 and 300×200.

## Lines of code

Counts include blank lines, comments, and local helper units used by each renderer. Build scripts, project files, and alternate implementations are excluded. JRuby shares Ruby's renderer and source count. LuaJIT shares Lua's renderer and source count. Both Kotlin counts include the shared renderer and their platform entry point.

| Sample | Source lines |
| --- | ---: |
| Ada | 1084 |
| C | 640 |
| C# | 538 |
| C++ | 496 |
| Crystal | 300 |
| CX (experimental) | 487 |
| D | 508 |
| Dart | 211 |
| Delphi / Free Pascal | 783 |
| F# | 322 |
| Fortran | 599 |
| FreeBASIC | 240 |
| Go | 545 |
| Haskell | 321 |
| Java | 487 |
| JavaScript | 420 |
| JRuby | 346 |
| Julia | 385 |
| Kotlin/JVM | 209 |
| Kotlin/Native | 227 |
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
