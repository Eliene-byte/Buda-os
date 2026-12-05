// BudaAI Cooling Engine - BudaOS 10 (binario nativo de poucos KB)
// Algoritmo adaptativo de resfriamento para notebooks:
//  - Amostra carga de CPU e temperatura ACPI (quando o sensor existe)
//  - Media movel exponencial (EMA) + inclinacao de tendencia (previsao)
//  - Controlador com histerese estilo PID que ajusta, via powercfg:
//      * Teto de CPU (PROCTHROTTLEMAX) e piso (PROCTHROTTLEMIN)
//      * Modo Boost (PERFBOOSTMODE) e Politica de Resfriamento (SYSCOOLPOL=ativa)
//  - Sem sensor de temperatura, usa um proxy termico baseado em carga sustentada.
// Objetivo: ventoinha agindo ANTES do pico termico, sem throttling brusco no jogo.
using System;
using System.Diagnostics;
using System.IO;
using System.Management;
using System.Threading;

internal static class BudaAICooler
{
    private static readonly string LogPath = @"C:\BudaOS\Logs\AICooling.log";
    private static int _lastMax = -1, _lastBoost = -1, _lastAppliedTick = 0;

    private static double ReadCpuPercent(PerformanceCounter cpu)
    {
        try { return Math.Max(0, Math.Min(100, cpu.NextValue())); }
        catch { return 0; }
    }

    private static string _tempSource = "proxy";

    // LibreHardwareMonitor (SOMENTE se o usuario estiver com ele aberto):
    // le os sensores reais de CPU/GPU pelo namespace WMI
    // root\LibreHardwareMonitor. Nao carregamos nenhum driver (nada de
    // WinRing0 proprio — ele esta na blocklist de drivers vulneraveis que
    // a Fortaleza ativa) e nenhuma exclusao e criada no Defender.
    private static double ReadLibreHardwareMonitorC()
    {
        try
        {
            using (var searcher = new ManagementObjectSearcher(@"root\LibreHardwareMonitor",
                "SELECT Name, Value FROM Sensor WHERE SensorType = 'Temperature'"))
            {
                double best = -1;
                foreach (ManagementObject obj in searcher.Get())
                {
                    string name = Convert.ToString(obj["Name"]);
                    double v = Convert.ToDouble(obj["Value"]);
                    if (v <= 0 || v > 120) continue;
                    if (name.IndexOf("CPU Package", StringComparison.OrdinalIgnoreCase) >= 0) return v;
                    if (name.IndexOf("CPU", StringComparison.OrdinalIgnoreCase) >= 0 ||
                        name.IndexOf("GPU Core", StringComparison.OrdinalIgnoreCase) >= 0)
                        best = Math.Max(best, v);
                }
                return best;
            }
        }
        catch { /* LHM fechado/ausente: cai para ACPI/proxy */ }
        return -1;
    }

    // Temperatura ACPI em Celsius, ou -1 quando o notebook nao expoe o sensor.
    private static double ReadTemperatureC()
    {
        try
        {
            using (var searcher = new ManagementObjectSearcher(@"root\WMI",
                "SELECT CurrentTemperature FROM MSAcpi_ThermalZoneTemperature"))
            {
                foreach (ManagementObject obj in searcher.Get())
                {
                    double deciKelvin = Convert.ToDouble(obj["CurrentTemperature"]);
                    if (deciKelvin > 0) return (deciKelvin / 10.0) - 273.15;
                }
            }
        }
        catch { /* sensor indisponivel: usa proxy por carga */ }
        return -1;
    }

    private static void PowerCfg(string setting, int value)
    {
        foreach (string mode in new[] { "setacvalueindex", "setdcvalueindex" })
        {
            try
            {
                var proc = Process.Start(new ProcessStartInfo("powercfg",
                    "/" + mode + " SCHEME_CURRENT SUB_PROCESSOR " + setting + " " + value)
                { CreateNoWindow = true, UseShellExecute = false });
                if (proc != null) proc.WaitForExit(3000);
            }
            catch { }
        }
    }

    private static void Apply(int maxCpu, int boost, string reason, double temp, double load)
    {
        int now = Environment.TickCount;
        if (maxCpu == _lastMax && boost == _lastBoost) return;
        if (now - _lastAppliedTick < 5000) return; // histerese: no maximo 1 ajuste/5s
        _lastMax = maxCpu; _lastBoost = boost; _lastAppliedTick = now;

        PowerCfg("PROCTHROTTLEMAX", maxCpu);
        PowerCfg("PROCTHROTTLEMIN", maxCpu >= 95 ? 20 : 5);
        PowerCfg("PERFBOOSTMODE", boost);
        PowerCfg("SYSCOOLPOL", 1); // ativa: ventoinha primeiro, clock depois
        try
        {
            var activeProc = Process.Start(new ProcessStartInfo("powercfg", "/setactive SCHEME_CURRENT")
            { CreateNoWindow = true, UseShellExecute = false });
            if (activeProc != null) activeProc.WaitForExit(3000);
            Directory.CreateDirectory(Path.GetDirectoryName(LogPath));
            if (File.Exists(LogPath) && new FileInfo(LogPath).Length > 1048576)
                File.Move(LogPath, LogPath + ".old");
            File.AppendAllText(LogPath, string.Format(
                "{0:yyyy-MM-dd HH:mm:ss} temp={1:F1}C carga={2:F0}% -> tetoCPU={3}% boost={4} ({5}) [fonte: {6}]\r\n",
                DateTime.Now, temp, load, maxCpu, boost, reason, _tempSource));
        }
        catch { }
    }

    private static int Main()
    {
        using (var cpu = new PerformanceCounter("Processor", "% Processor Time", "_Total"))
        {
            cpu.NextValue();
            double emaLoad = 0, prevEma = 0, proxyTemp = 55;
            bool first = true;

            while (true)
            {
                Thread.Sleep(2000);
                double load = ReadCpuPercent(cpu);
                double sensor = ReadLibreHardwareMonitorC();
                if (sensor > 0) { _tempSource = "LibreHardwareMonitor"; }
                else
                {
                    sensor = ReadTemperatureC();
                    _tempSource = sensor > 0 ? "ACPI" : "proxy-carga";
                }

                emaLoad = first ? load : (0.25 * load) + (0.75 * emaLoad);
                double slope = emaLoad - prevEma; // tendencia: subindo ou descendo
                prevEma = emaLoad;
                first = false;

                // Proxy termico: sobe com carga sustentada, desce em repouso.
                // CORRECAO v4.2: o proxy e apenas uma estimativa e SUPERVALORIZA em jogo
                // (sobe 0,45/2s sem relacao com o chip real). Notebook "gelado travando"
                // era o proxy cortando a CPU para 85%/70% sem calor de verdade.
                proxyTemp += emaLoad > 70 ? 0.15 : (emaLoad < 30 ? -0.35 : 0.05);
                proxyTemp = Math.Max(45, Math.Min(80, proxyTemp));
                bool realSensor = sensor > 0;
                double temp = realSensor ? sensor : proxyTemp;

                // Controlador adaptativo com previsao por tendencia.
                double predicted = temp + Math.Max(0, slope) * 1.5;
                if (!realSensor)
                {
                    // Sem sensor real: NUNCA estrangular por temperatura imaginada.
                    if (emaLoad >= 50)      Apply(100, 2, "jogo/carga alta (sem sensor real): desempenho maximo", temp, emaLoad);
                    else if (emaLoad <= 18) Apply(85, 0, "repouso: silencio e economia de bateria", temp, emaLoad);
                    else                    Apply(99, 2, "uso normal equilibrado (sem sensor real)", temp, emaLoad);
                }
                else if (predicted >= 95) Apply(85, 1, "critico: protegendo o hardware", temp, emaLoad);
                else if (predicted >= 90) Apply(95, 2, "muito quente: teto leve, sem matar o jogo", temp, emaLoad);
                else if (predicted >= 82) Apply(99, 2, "quente: so o turbo cede, clock cheio", temp, emaLoad);
                else if (predicted >= 72) Apply(100, 2, "morno: desempenho maximo com ventoinha ativa", temp, emaLoad);
                else if (emaLoad >= 50)   Apply(100, 2, "jogo/carga alta e frio: desempenho maximo", temp, emaLoad);
                else if (emaLoad <= 18)   Apply(85, 0, "repouso: silencio e economia de bateria", temp, emaLoad);
                else                      Apply(99, 2, "uso normal equilibrado", temp, emaLoad);
            }
        }
    }
}
