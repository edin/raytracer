# About

Raytracer benchmarks based on [Typescript](http://www.typescriptlang.org) sample.

## Workflow

The camera keeps a fixed vertical field of view. At the same height, wider renders show more of the scene on either side, and objects keep their proportions.

The samples use double-precision floating-point arithmetic for ray tracing to match the precision of JavaScript's `Number` type, which the TypeScript reference uses. They use each language's standard square-root operation and avoid approximate shortcuts such as fast inverse square root. The default benchmark renders run on a single thread.

For pixel checks, render each sample at **200×200** and **300×200**. Compare the dimensions and every decoded RGB channel with the corresponding TypeScript reference. An exact match has zero differing pixels. Use **500×500** for benchmark timings. [200×200 reference](references/typescript-200x200.bmp) · [300×200 reference](references/typescript-300x200.bmp)

Use the root `ray` wrapper as the default way to build, run, compare, and benchmark samples. Per-language `run.bat` and `run.sh` scripts are intentionally not used; commands live in `projects.xml` so the same workflow can run locally and later inside Docker.

On Windows, build the D sample from an x64 Visual Studio developer shell with LDC 1.43.0 on `PATH`.

The Lua samples need `lua` and `luajit` on `PATH`. Both run the same renderer and write BMPs with the Lua standard library.

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

The table reports 500×500 benchmarks for all 30 samples on 10 December 2026 on Windows 11 Pro x64 with an AMD Ryzen 7 5700X. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

The PHP runner requests tracing JIT through OPcache. On Windows with PHP 8.0–8.4, load OPcache in the CLI `php.ini` with `zend_extension=php_opcache.dll` if it is not already loaded. PHP 8.5 includes OPcache in the executable.

```cmd
ray time-all --width 500 --height 500
```

The table is sorted by render time. The timing columns show the second of two runs, rounded to the nearest millisecond. Render time comes from the sample's timer. Process time covers the full invocation, including startup and image output. Peak memory is the highest committed memory recorded for the Windows job, including child processes, across both runs. Timing and memory exclude the build step.

The Windows D build used LDC 1.43.0 with `-O3` and the Visual Studio linker.

Java, Scala, and JRuby used a 16 MB initial heap and Serial GC. Java and JRuby use a 64 MB heap limit, and Scala uses 128 MB per JVM, including its compiler.

The Lua samples used Lua 5.4.9 and LuaJIT 2.1.1795877850.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| Nim | 36 ms | 46 ms | 2.26 MB |
| C | 37 ms | 43 ms | 1.66 MB |
| Fortran | 47 ms | 83 ms | 2.13 MB |
| C++ | 47 ms | 54 ms | 1.77 MB |
| Odin | 53 ms | 60 ms | 6.09 MB |
| Rust | 53 ms | 60 ms | 1.69 MB |
| Crystal | 65 ms | 78 ms | 7.08 MB |
| Zig | 76 ms | 84 ms | 6.15 MB |
| Visual Basic | 91 ms | 168 ms | 25.27 MB |
| C# | 115 ms | 181 ms | 25.11 MB |
| Ada | 120 ms | 150 ms | 1.9 MB |
| V | 123 ms | 136 ms | 4.12 MB |
| Go | 132 ms | 168 ms | 23.06 MB |
| Delphi / Free Pascal | 141 ms | 147 ms | 2.3 MB |
| Haskell | 147 ms | 167 ms | 34.37 MB |
| Java | 147 ms | 249 ms | 72.53 MB |
| LuaJIT | 179 ms | 188 ms | 4.1 MB |
| D | 181 ms | 193 ms | 8.05 MB |
| Kotlin/Native | 219 ms | 266 ms | 11.53 MB |
| JavaScript | 223 ms | 267 ms | 23.13 MB |
| Swift | 237 ms | 274 ms | 6.36 MB |
| Scala | 243 ms | 5216 ms | 353.77 MB |
| Julia | 370 ms | 1119 ms | 1211.99 MB |
| F# | 405 ms | 514 ms | 26.57 MB |
| TypeScript | 420 ms | 1338 ms | 156.64 MB |
| Lua | 2855 ms | 2863 ms | 3.53 MB |
| PHP | 3693 ms | 3865 ms | 89.01 MB |
| JRuby | 6277 ms | 8520 ms | 222.58 MB |
| Ruby | 8466 ms | 8581 ms | 57.1 MB |
| Python | 9392 ms | 9472 ms | 8.29 MB |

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
| Fortran | 598 |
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
