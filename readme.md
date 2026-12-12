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

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

The table reports 500×500 benchmarks for all 31 samples on 11 December 2026 on Windows 11 Pro x64 with an AMD Ryzen 7 5700X. FreeBASIC used compiler version 1.10.1. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

The PHP runner requests tracing JIT through OPcache. On Windows with PHP 8.0–8.4, load OPcache in the CLI `php.ini` with `zend_extension=php_opcache.dll` if it is not already loaded. PHP 8.5 includes OPcache in the executable.

```cmd
ray time-all --width 500 --height 500
```

The table is sorted by render time. The timing columns show the second of two runs, rounded to the nearest millisecond. Render time comes from the sample's timer. Process time covers the full invocation, including startup and image output. Peak memory is the highest committed memory recorded for the Windows job, including child processes, across both runs. Timing and memory exclude the build step.

The Windows D build used LDC 1.43.0 with `-O3` and the Visual Studio linker.

Java, Scala, and JRuby used a 16 MB initial heap and Serial GC. Java and JRuby use a 64 MB heap limit, and Scala uses 128 MB per JVM, including its compiler.

The Lua samples used Lua 5.4.9 and LuaJIT 2.1.1795877850.

Fortran used a high-resolution elapsed clock for render timing.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| Nim | 38 ms | 52 ms | 2.25 MB |
| C | 40 ms | 46 ms | 1.66 MB |
| FreeBASIC | 44 ms | 52 ms | 5.8 MB |
| Rust | 58 ms | 66 ms | 1.69 MB |
| Fortran | 62 ms | 88 ms | 2.13 MB |
| Odin | 70 ms | 79 ms | 6.12 MB |
| Crystal | 71 ms | 87 ms | 7.11 MB |
| C++ | 75 ms | 93 ms | 1.77 MB |
| Zig | 85 ms | 94 ms | 6.21 MB |
| Visual Basic | 97 ms | 180 ms | 25.34 MB |
| C# | 128 ms | 204 ms | 24.96 MB |
| Delphi / Free Pascal | 141 ms | 158 ms | 2.3 MB |
| Go | 144 ms | 191 ms | 26.68 MB |
| Ada | 146 ms | 185 ms | 1.9 MB |
| V | 163 ms | 180 ms | 4.12 MB |
| LuaJIT | 196 ms | 209 ms | 4.1 MB |
| D | 208 ms | 227 ms | 8.03 MB |
| Java | 222 ms | 367 ms | 60.89 MB |
| Swift | 230 ms | 262 ms | 6.36 MB |
| Haskell | 235 ms | 264 ms | 34.36 MB |
| JavaScript | 259 ms | 312 ms | 22.45 MB |
| Kotlin/Native | 272 ms | 318 ms | 11.53 MB |
| Scala | 340 ms | 6567 ms | 346.34 MB |
| TypeScript | 441 ms | 1559 ms | 167.99 MB |
| Julia | 511 ms | 1364 ms | 1213.93 MB |
| F# | 557 ms | 671 ms | 26.54 MB |
| Lua | 3556 ms | 3565 ms | 3.56 MB |
| PHP | 4426 ms | 4659 ms | 87.99 MB |
| JRuby | 7251 ms | 9922 ms | 217.49 MB |
| Ruby | 9749 ms | 9875 ms | 56.95 MB |
| Python | 11982 ms | 12069 ms | 8.18 MB |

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
