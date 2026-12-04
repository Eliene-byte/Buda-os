// ============================================================================
// BudaOS 10 Nirvana — BudaMemCleaner.cs
// Purgador Nativo de Memória Standby & Modified Page List (Zero Stutter)
// Usa NtSetSystemInformation direto no ntdll.dll (Superior ao ISLC / EmptyStandbyList,
// zero consumo em background quando ocioso e 100% código auditável compilado via csc.exe)
// ============================================================================

using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

namespace BudaOS.Native
{
    public static class BudaMemCleaner
    {
        private const int SystemMemoryListInformation = 80;
        private const int MemoryEmptyWorkingSets = 2;
        private const int MemoryFlushModifiedList = 3;
        private const int MemoryPurgeStandbyList = 4;
        private const int MemoryPurgeLowPriorityStandbyList = 5;

        private const uint SE_PRIVILEGE_ENABLED = 0x00000002;
        private const uint TOKEN_QUERY = 0x0008;
        private const uint TOKEN_ADJUST_PRIVILEGES = 0x0020;

        [StructLayout(LayoutKind.Sequential, Pack = 1)]
        private struct TOKEN_PRIVILEGES
        {
            public int PrivilegeCount;
            public long Luid;
            public uint Attributes;
        }

        [DllImport("advapi32.dll", SetLastError = true)]
        private static extern bool OpenProcessToken(IntPtr ProcessHandle, uint DesiredAccess, out IntPtr TokenHandle);

        [DllImport("advapi32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        private static extern bool LookupPrivilegeValue(string lpSystemName, string lpName, out long lpLuid);

        [DllImport("advapi32.dll", SetLastError = true)]
        private static extern bool AdjustTokenPrivileges(IntPtr TokenHandle, bool DisableAllPrivileges, ref TOKEN_PRIVILEGES NewState, int BufferLength, IntPtr PreviousState, IntPtr ReturnLength);

        [DllImport("ntdll.dll")]
        private static extern uint NtSetSystemInformation(int InfoClass, ref int Info, int Length);

        [DllImport("kernel32.dll")]
        private static extern bool CloseHandle(IntPtr hObject);

        private static bool EnablePrivilege(string privilegeName)
        {
            IntPtr token;
            if (!OpenProcessToken(Process.GetCurrentProcess().Handle, TOKEN_ADJUST_PRIVILEGES | TOKEN_QUERY, out token))
                return false;

            try
            {
                long luid;
                if (!LookupPrivilegeValue(null, privilegeName, out luid))
                    return false;

                TOKEN_PRIVILEGES tp = new TOKEN_PRIVILEGES
                {
                    PrivilegeCount = 1,
                    Luid = luid,
                    Attributes = SE_PRIVILEGE_ENABLED
                };

                return AdjustTokenPrivileges(token, false, ref tp, Marshal.SizeOf(tp), IntPtr.Zero, IntPtr.Zero);
            }
            finally
            {
                CloseHandle(token);
            }
        }

        public static int Main(string[] args)
        {
            EnablePrivilege("SeProfileSingleProcessPrivilege");
            EnablePrivilege("SeIncreaseQuotaPrivilege");

            bool fullPurge = args.Length > 0 && args[0].Equals("--aggressive", StringComparison.OrdinalIgnoreCase);

            int cmdFlush = MemoryFlushModifiedList;
            NtSetSystemInformation(SystemMemoryListInformation, ref cmdFlush, sizeof(int));

            int cmdLowStandby = MemoryPurgeLowPriorityStandbyList;
            uint status = NtSetSystemInformation(SystemMemoryListInformation, ref cmdLowStandby, sizeof(int));

            if (fullPurge)
            {
                int cmdStandby = MemoryPurgeStandbyList;
                status = NtSetSystemInformation(SystemMemoryListInformation, ref cmdStandby, sizeof(int));

                int cmdWs = MemoryEmptyWorkingSets;
                NtSetSystemInformation(SystemMemoryListInformation, ref cmdWs, sizeof(int));
            }

            if (status == 0)
            {
                Console.WriteLine("[BudaMemCleaner] Cache Standby limpo com sucesso (Zero Micro-Stuttering).");
                return 0;
            }

            Console.WriteLine("[BudaMemCleaner] Código NTSTATUS: 0x{0:X8} (Execute como Administrador).", status);
            return 1;
        }
    }
}
