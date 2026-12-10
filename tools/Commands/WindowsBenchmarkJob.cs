using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

namespace Tools.Commands
{
    internal sealed class WindowsBenchmarkJob : IDisposable
    {
        private readonly SafeFileHandle handle;

        private WindowsBenchmarkJob(SafeFileHandle handle)
        {
            this.handle = handle;
        }

        public static WindowsBenchmarkJob Attach(Process process)
        {
            var handle = CreateJobObject(IntPtr.Zero, null);
            if (handle.IsInvalid || !AssignProcessToJobObject(handle, process.SafeHandle))
            {
                handle.Dispose();
                return null;
            }

            return new WindowsBenchmarkJob(handle);
        }

        public long PeakCommittedBytes()
        {
            const int extendedLimitInformation = 9;
            if (!QueryInformationJobObject(handle, extendedLimitInformation, out var info,
                    (uint)Marshal.SizeOf<ExtendedLimitInformation>(), IntPtr.Zero))
                return 0;

            return checked((long)info.PeakJobMemoryUsed.ToUInt64());
        }

        public void Dispose() => handle.Dispose();

        [StructLayout(LayoutKind.Sequential)]
        private struct BasicLimitInformation
        {
            public long PerProcessUserTimeLimit;
            public long PerJobUserTimeLimit;
            public uint LimitFlags;
            public UIntPtr MinimumWorkingSetSize;
            public UIntPtr MaximumWorkingSetSize;
            public uint ActiveProcessLimit;
            public UIntPtr Affinity;
            public uint PriorityClass;
            public uint SchedulingClass;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct IoCounters
        {
            public ulong ReadOperationCount;
            public ulong WriteOperationCount;
            public ulong OtherOperationCount;
            public ulong ReadTransferCount;
            public ulong WriteTransferCount;
            public ulong OtherTransferCount;
        }

        [StructLayout(LayoutKind.Sequential)]
        private struct ExtendedLimitInformation
        {
            public BasicLimitInformation BasicLimits;
            public IoCounters Io;
            public UIntPtr ProcessMemoryLimit;
            public UIntPtr JobMemoryLimit;
            public UIntPtr PeakProcessMemoryUsed;
            public UIntPtr PeakJobMemoryUsed;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        private static extern SafeFileHandle CreateJobObject(IntPtr attributes, string name);

        [DllImport("kernel32.dll")]
        private static extern bool AssignProcessToJobObject(SafeFileHandle job, SafeProcessHandle process);

        [DllImport("kernel32.dll")]
        private static extern bool QueryInformationJobObject(SafeFileHandle job, int informationClass,
            out ExtendedLimitInformation information, uint length, IntPtr returnLength);
    }
}
