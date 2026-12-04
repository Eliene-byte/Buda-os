// ============================================================================
// BudaOS 10 Nirvana — BudaLatencyProbe.cs
// Medidor Nativo de Determinismo do Kernel Timer & Jitter de Escalonamento
// Usa QueryPerformanceCounter (QPC) + NtDelayExecution para medir latência real
// Antes e Depois das otimizações BudaOS (substitui ferramentas pagas de benchmark!)
// ============================================================================

using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

namespace BudaOS.Native
{
    public static class BudaLatencyProbe
    {
        [DllImport("ntdll.dll")]
        private static extern int NtQueryTimerResolution(out uint minRes, out uint maxRes, out uint curRes);

        [DllImport("ntdll.dll")]
        private static extern int NtDelayExecution(bool alertable, ref long delayInterval);

        public static int Main(string[] args)
        {
            uint minR, maxR, curR;
            NtQueryTimerResolution(out minR, out maxR, out curR);

            int samples = 200;
            double[] deltasUs = new double[samples];
            long targetInterval100ns = -5000; // Sleep de 0.5ms relativo (500 us)

            Stopwatch sw = new Stopwatch();
            for (int i = 0; i < samples; i++)
            {
                sw.Restart();
                long interval = targetInterval100ns;
                NtDelayExecution(false, ref interval);
                sw.Stop();
                double elapsedUs = (sw.ElapsedTicks * 1000000.0) / Stopwatch.Frequency;
                deltasUs[i] = Math.Max(0, elapsedUs - 500.0);
            }

            Array.Sort(deltasUs);
            double sum = 0;
            for (int i = 0; i < samples; i++) sum += deltasUs[i];
            double avgJitterUs = sum / samples;
            double p99JitterUs = deltasUs[(int)(samples * 0.99)];

            Console.WriteLine("{");
            Console.WriteLine("  \"kernelTimerMs\": {0:F3},", curR / 10000.0);
            Console.WriteLine("  \"avgSchedulerJitterUs\": {0:F1},", avgJitterUs);
            Console.WriteLine("  \"p99SchedulerJitterUs\": {0:F1},", p99JitterUs);
            Console.WriteLine("  \"grade\": \"{0}\"", curR <= 5500 && avgJitterUs < 650 ? "S+ NIRVANA" : "STANDARD");
            Console.WriteLine("}");
            return 0;
        }
    }
}
