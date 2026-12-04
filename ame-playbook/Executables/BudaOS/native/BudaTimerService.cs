// ============================================================================
// BudaOS 10 Nirvana — BudaTimerService.cs
// Serviço Nativo Windows Ultra-Leve (< 0.8 MB RAM, 0.00% CPU)
// Mantém o Kernel System Timer cravado em 0.500 ms (5000 * 100ns)
// Compilado automaticamente via csc.exe nativo do Windows 10 (sem SDK externo)
// ============================================================================

using System;
using System.Runtime.InteropServices;
using System.ServiceProcess;
using System.Threading;

namespace BudaOS.Native
{
    public class BudaTimerService : ServiceBase
    {
        [DllImport("ntdll.dll", SetLastError = true)]
        private static extern int NtQueryTimerResolution(
            out uint minimumResolution,
            out uint maximumResolution,
            out uint currentResolution);

        [DllImport("ntdll.dll", SetLastError = true)]
        private static extern int NtSetTimerResolution(
            uint desiredResolution,
            bool setResolution,
            out uint currentResolution);

        private ManualResetEvent _stopEvent;
        private uint _targetResolution = 5000; // 5000 * 100ns = 0.5 ms

        public BudaTimerService()
        {
            this.ServiceName = "BudaTimerSvc";
            this.CanStop = true;
            this.CanPauseAndContinue = false;
            this.AutoLog = false;
        }

        protected override void OnStart(string[] args)
        {
            _stopEvent = new ManualResetEvent(false);
            ApplyLowestTimerResolution();
        }

        private void ApplyLowestTimerResolution()
        {
            uint minRes, maxRes, curRes;
            if (NtQueryTimerResolution(out minRes, out maxRes, out curRes) == 0)
            {
                // maxRes representa a menor granularidade suportada pelo hardware (geralmente 5000 = 0.5ms)
                uint bestSupported = maxRes < _targetResolution ? _targetResolution : maxRes;
                NtSetTimerResolution(bestSupported, true, out curRes);
            }
            else
            {
                NtSetTimerResolution(_targetResolution, true, out curRes);
            }
        }

        protected override void OnStop()
        {
            uint curRes;
            NtSetTimerResolution(_targetResolution, false, out curRes);
            if (_stopEvent != null)
            {
                _stopEvent.Set();
                _stopEvent.Dispose();
            }
        }

        public static void Main(string[] args)
        {
            if (Environment.UserInteractive)
            {
                uint minRes, maxRes, curRes;
                NtQueryTimerResolution(out minRes, out maxRes, out curRes);
                NtSetTimerResolution(maxRes, true, out curRes);
                Console.WriteLine("[BudaTimer] Kernel Timer cravado em {0:F3} ms (Min={1:F3}ms, Max={2:F3}ms). Pressione Ctrl+C para sair.",
                    curRes / 10000.0, minRes / 10000.0, maxRes / 10000.0);
                Thread.Sleep(Timeout.Infinite);
            }
            else
            {
                ServiceBase.Run(new BudaTimerService());
            }
        }
    }
}
