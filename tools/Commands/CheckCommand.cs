using System;
using System.IO;
using System.Linq;
using SixLabors.ImageSharp;
using SixLabors.ImageSharp.PixelFormats;
using Tools.Application;
using Tools.Models;

namespace Tools.Commands
{
    public class CheckCommand
    {
        [Command]
        public void CheckAll(int timeout = 120)
        {
            Environment.ExitCode = 1;
            if (timeout <= 0)
                throw new ArgumentOutOfRangeException(nameof(timeout), "Use a positive timeout in seconds.");

            var timeoutMs = checked(timeout * 1000);
            var root = Directory.GetCurrentDirectory();
            var projects = ProjectDocument.Load().Projects;
            if (projects == null || projects.Count == 0)
                throw new InvalidDataException("No projects in projects.xml.");

            using var square = LoadReference(200);
            using var wide = LoadReference(300);
            var references = new[] { square, wide };
            var temp = Directory.CreateDirectory(Path.Combine(Path.GetTempPath(), $"ray-check-{Guid.NewGuid():N}"));
            var passed = 0;
            var checkedProjects = 0;
            try
            {
                foreach (var project in projects)
                {
                    if (!TimeCommand.SupportsCurrentPlatform(project))
                    {
                        Console.WriteLine($"SKIP {project.Path} (requires {project.SupportedPlatform})");
                        continue;
                    }
                    checkedProjects++;

                    string buildProcess = null;
                    try
                    {
                        Directory.SetCurrentDirectory(Path.Combine(root, project.Path));
                        var command = project.Commands?.FirstOrDefault(c => string.Equals(c.Name, "Default", StringComparison.OrdinalIgnoreCase));
                        var platform = command == null ? null : TimeCommand.SelectPlatform(command);
                        var runCommand = platform?.Run;
                        if (string.IsNullOrWhiteSpace(runCommand?.Process))
                            throw new InvalidOperationException("No run command configured for this platform.");

                        buildProcess = platform.Build?.Process;
                        var build = TimeCommand.Build(platform.Build, timeoutMs);
                        RequireSuccess("Build", build.ExitCode, build.TimedOut, build.Stdout, build.Stderr);
                        foreach (var reference in references)
                        {
                            var size = $"{reference.Width}x{reference.Height}";
                            try
                            {
                                var output = Path.Combine(temp.FullName, $"{Guid.NewGuid():N}.bmp");
                                var run = TimeCommand.RunOnce(runCommand, reference.Width, reference.Height, output, timeoutMs);
                                RequireSuccess("Render", run.ExitCode, run.TimedOut, run.Stdout, run.Stderr);
                                using var actual = Image.Load<Rgb24>(output);
                                if (actual.Width != reference.Width || actual.Height != reference.Height)
                                    throw new InvalidDataException($"got {actual.Width}x{actual.Height}");
                                var differences = 0;
                                for (int y = 0; y < actual.Height; y++)
                                    for (int x = 0; x < actual.Width; x++)
                                        if (!actual[x, y].Equals(reference[x, y]))
                                            differences++;
                                if (differences != 0)
                                    throw new InvalidDataException($"{differences} differing RGB pixels");
                                Console.WriteLine($"PASS {project.Path} {size}");
                                passed++;
                            }
                            catch (Exception ex)
                            {
                                Console.WriteLine($"FAIL {project.Path} {size} - {ex.Message}");
                            }
                        }
                    }
                    catch (System.ComponentModel.Win32Exception ex) when (buildProcess != null)
                    {
                        Console.WriteLine($"FAIL {project.Path} (both sizes) - Cannot start {buildProcess}: {ex.Message}");
                    }
                    catch (Exception ex)
                    {
                        Console.WriteLine($"FAIL {project.Path} (both sizes) - {ex.Message}");
                    }
                    finally
                    {
                        Directory.SetCurrentDirectory(root);
                    }
                }
            }
            finally
            {
                temp.Delete(true);
            }
            var total = checkedProjects * references.Length;
            Console.WriteLine($"{passed}/{total} pixel checks passed across {checkedProjects} samples.");
            Environment.ExitCode = passed == total ? 0 : 1;
        }

        private static Image<Rgb24> LoadReference(int width)
        {
            var path = Path.Combine("references", $"typescript-{width}x200.bmp");
            var image = Image.Load<Rgb24>(path);
            if (image.Width == width && image.Height == 200)
                return image;
            image.Dispose();
            throw new InvalidDataException($"Expected {width}x200 reference at {path}.");
        }

        private static void RequireSuccess(string stage, int code, bool timedOut, string stdout, string stderr)
        {
            if (timedOut)
                throw new TimeoutException($"{stage} timed out.");
            if (code != 0)
                throw new InvalidOperationException($"{stage} exited with {code}. {stdout} {stderr}".TrimEnd());
        }
    }
}
