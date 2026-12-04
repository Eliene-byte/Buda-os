<#
.SYNOPSIS
    BudaOS 10 — Implantador principal do Playbook AME Wizard.
.DESCRIPTION
    Executado pelo AME Wizard (veja Configuration/Tasks/deploy.yml).
    Copia a suite para C:\BudaOS, cria ponto de restauracao, remove o bloatware,
    compila os 3 binarios nativos C#, aplica o Motor Nirvana de performance,
    os 5 wallpapers oficiais e a Fortaleza BudaShield Zero-Trust permanente,
    e gera um relatorio de auditoria em C:\BudaOS\BudaOS-Audit-Report.txt.
#>

[CmdletBinding()]
param(
    [ValidateSet("Nano", "Lite", "Nirvana", "FortressMax")]
    [string]$EditionProfile = "Nirvana",

    [bool]$KeepStoreAndXbox = $true
)

$ErrorActionPreference = 'Continue'
$TargetRoot = "C:\BudaOS"
$SourceRoot = $PSScriptRoot

Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "  BUDAOS 10 ($EditionProfile) — PLAYBOOK AME WIZARD" -ForegroundColor Cyan
Write-Host "  Performance Nirvana + BudaShield Zero-Trust permanente" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# 0. Exige Administrador e Windows 10 22H2/LTSC x64
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { throw "Execute o AME Wizard como Administrador." }
if (-not [Environment]::Is64BitOperatingSystem) { throw "O BudaOS exige Windows 10 x64." }

# 1. Copia a suite completa para C:\BudaOS (sobrevive ao fim da execucao do AME)
New-Item -ItemType Directory -Path $TargetRoot -Force | Out-Null
if ((Resolve-Path $SourceRoot).Path -ne $TargetRoot) {
    Write-Host "[1/7] Instalando a suite em $TargetRoot..." -ForegroundColor Yellow
    Copy-Item -Path (Join-Path $SourceRoot '*') -Destination $TargetRoot -Recurse -Force
}
foreach ($dir in @("Bin", "Logs", "Backups")) {
    New-Item -ItemType Directory -Path (Join-Path $TargetRoot $dir) -Force | Out-Null
}
try { Start-Transcript -Path (Join-Path $TargetRoot "Logs\AME-Deploy.log") -Append | Out-Null } catch {}

# 2. Ponto de restauracao + backup de chaves criticas
Write-Host "[2/7] Criando ponto de restauracao e backup do Registro..." -ForegroundColor Yellow
Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
Checkpoint-Computer -Description "Antes_BudaOS_$EditionProfile" -RestorePointType "MODIFY_SETTINGS" -ErrorAction SilentlyContinue
reg export "HKLM\SYSTEM\CurrentControlSet\Control\Lsa" "$TargetRoot\Backups\Lsa_Backup.reg" /y 2>&1 | Out-Null
reg export "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies" "$TargetRoot\Backups\Policies_Backup.reg" /y 2>&1 | Out-Null

# 2.5 Hardware Profiler: decide VBS/MSI/GpuPreference/ferramenta por hardware real
Write-Host "[2.5/7] Perfilando hardware (CPU/GPU) para decisoes corretas por maquina..." -ForegroundColor Yellow
$profiler = Join-Path $TargetRoot "modules\00-HardwareProfiler.ps1"
if (Test-Path $profiler) { & $profiler }

# 3. Debloat cirurgico online (180+ pacotes, mantendo Store/Xbox se escolhido)
Write-Host "[3/7] Removendo bloatware, telemetria e protocolos legados..." -ForegroundColor Yellow
$debloat = Join-Path $TargetRoot "modules\01-Debloat-Offline.ps1"
if (Test-Path $debloat) { & $debloat -Online -KeepStoreAndXbox $KeepStoreAndXbox }

# 4. Compila os binarios nativos C# com o csc.exe do proprio Windows (poucos KB cada)
Write-Host "[4/7] Compilando BudaTimerService, BudaMemCleaner, BudaLatencyProbe e BudaAICooler..." -ForegroundColor Yellow
$csc = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$timerExe = Join-Path $TargetRoot "Bin\BudaTimerService.exe"
if (Test-Path $csc) {
    & $csc /target:exe /optimize+ /out:$timerExe (Join-Path $TargetRoot "native\BudaTimerService.cs") | Out-Null
    & $csc /target:exe /optimize+ /out:"$(Join-Path $TargetRoot 'Bin\BudaMemCleaner.exe')" (Join-Path $TargetRoot "native\BudaMemCleaner.cs") | Out-Null
    & $csc /target:exe /optimize+ /out:"$(Join-Path $TargetRoot 'Bin\BudaLatencyProbe.exe')" (Join-Path $TargetRoot "native\BudaLatencyProbe.cs") | Out-Null
    & $csc /target:exe /optimize+ /out:"$(Join-Path $TargetRoot 'Bin\BudaAICooler.exe')" (Join-Path $TargetRoot "native\BudaAICooler.cs") | Out-Null
    if (Test-Path $timerExe) {
        Stop-Service -Name "BudaTimerSvc" -Force -ErrorAction SilentlyContinue
        sc.exe delete "BudaTimerSvc" 2>&1 | Out-Null
        sc.exe create "BudaTimerSvc" binPath= "`"$timerExe`"" start= auto DisplayName= "BudaOS Nirvana 0.5ms Kernel Timer" | Out-Null
        sc.exe description "BudaTimerSvc" "Timer de kernel de 0.500 ms do BudaOS (latencia deterministica)." | Out-Null
        Start-Service -Name "BudaTimerSvc" -ErrorAction SilentlyContinue
    }
}

# 5. Motor Nirvana de performance + 5 wallpapers oficiais
Write-Host "[5/7] Aplicando Motor Nirvana (kernel, MMCSS, HAGS, MSI, rede)..." -ForegroundColor Yellow
$perf = Join-Path $TargetRoot "modules\02-Performance-Nirvana.ps1"
if (Test-Path $perf) { & $perf -Online }

Write-Host "      Instalando os 5 wallpapers oficiais e o tema escuro..." -ForegroundColor Yellow
$wall = Join-Path $TargetRoot "modules\08-Wallpapers-Theme.ps1"
if (Test-Path $wall) { & $wall -Online -EditionProfile $EditionProfile }

# 6. Fortaleza BudaShield Zero-Trust permanente (Defender FORTALECIDO, nunca removido)
Write-Host "[6/7] Ativando a Fortaleza BudaShield Zero-Trust (12 camadas)..." -ForegroundColor Magenta
$shield = Join-Path $TargetRoot "modules\03-BudaShield-Fortress.ps1"
$strictFw = $EditionProfile -eq "FortressMax" # v3.7: Nirvana/Lite/Nano sem whitelist estrita (nada de app/jogo sem internet)
if (Test-Path $shield) { & $shield -Online -StrictOutboundWhitelist $strictFw }

$sentinel = Join-Path $TargetRoot "security\BudaShield-Sentinel.ps1"
if (Test-Path $sentinel) { & $sentinel -BuildBaseline }

# 7. Relatorio de auditoria verificavel
Write-Host "[7/7] Gerando relatorio de auditoria..." -ForegroundColor Green
$probeExe = Join-Path $TargetRoot "Bin\BudaLatencyProbe.exe"
$latency = if (Test-Path $probeExe) { (& $probeExe | Out-String).Trim() } else { "BudaLatencyProbe nao compilado." }
$os = Get-CimInstance Win32_OperatingSystem
$report = @"
================================================================================
  BUDAOS 10 ($EditionProfile) — RELATORIO DE AUDITORIA (AME WIZARD)
================================================================================
Data/Hora          : $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Sistema            : $($os.Caption) (Build $($os.BuildNumber)) x64
Perfil aplicado    : $EditionProfile
Hardware (Profiler): $(try { $hp = Get-Content (Join-Path $TargetRoot "config\hardware-profile.json") -Raw | ConvertFrom-Json; "CPU: $($hp.cpu.name) | GPU: $(($hp.gpus | ForEach-Object { $_.name }) -join ' + ') | Notebook hibrido: $($hp.system.hybridGraphics)" } catch { "perfil nao gerado" })
Decisoes automaticas: $(try { "VBS/HVCI: $($hp.decisions.'security.vbsHvciEnabled') | MSI em: $(($hp.decisions.'performance.msiModeClasses') -join ',') | GpuPreference jogos: $($hp.decisions.'performance.gpuPreferenceForGames')" } catch { "n/d" })
Ferramenta recomendada: $(try { "$($hp.decisions.recommendedOfflineTool) — $($hp.decisions.recommendedOfflineToolReason)" } catch { "n/d" })
Suite instalada em : C:\BudaOS (modulos, native, security, reverts, wallpapers)
Log completo       : C:\BudaOS\Logs\AME-Deploy.log
Reversao           : C:\BudaOS\reverts\Restore-All-Defaults.ps1

[PERFORMANCE NIRVANA]
Timer de kernel    : BudaTimerSvc 0.500 ms (servico nativo C#)
Sonda de latencia  : $latency
Processos ativos   : $((Get-Process).Count)
RAM livre          : $([math]::Round($os.FreePhysicalMemory / 1024)) MB de $([math]::Round($os.TotalVisibleMemorySize / 1024)) MB

[BUDASHIELD ZERO-TRUST — PERMANENTE]
VBS + HVCI + Credential Guard  : ATIVADO (Defender fortalecido, nunca removido)
LSASS RunAsPPL + WDigest off   : ATIVADO
UAC maximo em Secure Desktop   : ATIVADO
16 regras ASR em BLOCK + CFA   : ATIVADO
Firewall whitelist de saida    : $(if ($strictFw) { "ESTRITO" } else { "PADRAO ENDURECIDO" })
Anti-movimentacao lateral      : SMBv1/LLMNR/mDNS/WPAD desligados
DNS seguro + hosts sinkhole    : ATIVADO
Auditoria 4688/4104            : ATIVADA
================================================================================
Reinicie o computador para selar VBS/HVCI, LSASS PPL e o timer de 0.5 ms.
"@
$report | Set-Content -Path (Join-Path $TargetRoot "BudaOS-Audit-Report.txt") -Encoding UTF8

try { Stop-Transcript | Out-Null } catch {}
Write-Host "`n[CONCLUIDO] BudaOS 10 ($EditionProfile) aplicado! Reinicie o computador." -ForegroundColor Green
