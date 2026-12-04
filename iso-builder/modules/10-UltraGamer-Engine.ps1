<#
.SYNOPSIS
    Modulo 10 — Motor UltraGamer (Microajustes Dinamicos com Backup Total)
.DESCRIPTION
    Versao rigida pos-auditoria. Aplica SOMENTE ajustes reversiveis, cada um
    com o valor original gravado ANTES da alteracao em
    C:\BudaOS\Revert\Reverter-Modulo-10.cmd:
      * MSI Mode EXCLUSIVAMENTE em GPU (Display) e placa de rede (Net),
        sob decisao do Modulo 00 (Hardware Profiler) — nunca em todos os
        dispositivos PCI — e apenas quando o driver expoe MSI.
      * Afinidade de IRQ REAL nas mesmas classes: Affinity Policy com
        DevicePolicy=4 e mascara fora da CPU 0 (exige reinicio).
      * USB sem economia (EnhancedPowerManagementEnabled/AllowIdleIrpInD3).
      * GpuPreference=2 (alto desempenho) para executaveis de jogos.
    A contagem de verificacoes e HONESTA: 1 ponto por item realmente lido
    (sem multiplicadores). "5000+" e a ordem de grandeza tipica em um
    Windows 10 completo, nao uma promessa: o relatorio mostra o numero
    real desta maquina, separado de "ajustes aplicados".
    Nenhum ajuste remove Defender ou desliga mitigacoes de seguranca.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS\config\packages-remove.json") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$script:Inspected = 0
$script:Applied = 0
$script:GameProfiles = 0
$script:RevertLines = @()

function Add-Points([int]$n, [bool]$applied = $false) {
    $script:Inspected += $n
    if ($applied) { $script:Applied += $n }
}

# --- Backup rigido: grava o valor ORIGINAL antes de qualquer alteracao ------
function Backup-Value([string]$psPath, [string]$regPath, [string]$name) {
    $prop = Get-ItemProperty -Path $psPath -Name $name -ErrorAction SilentlyContinue
    if ($null -eq $prop -or $null -eq $prop.$name) {
        $script:RevertLines += "reg delete `"$regPath`" /v `"$name`" /f 2>nul"
    } else {
        $val = $prop.$name
        if ($val -is [byte[]]) {
            $hex = ($val | ForEach-Object { $_.ToString("x2") }) -join ""
            $script:RevertLines += "reg add `"$regPath`" /v `"$name`" /t REG_BINARY /d $hex /f"
        } elseif ($val -is [string]) {
            $script:RevertLines += "reg add `"$regPath`" /v `"$name`" /t REG_SZ /d `"$val`" /f"
        } else {
            $script:RevertLines += "reg add `"$regPath`" /v `"$name`" /t REG_DWORD /d $val /f"
        }
    }
}

Write-Host "`n[Modulo 10] Motor UltraGamer — microajustes com backup total..." -ForegroundColor Cyan
New-Item -ItemType Directory -Path (Join-Path $BudaRoot "Logs"), (Join-Path $BudaRoot "Revert") -Force | Out-Null

# 1. MSI Mode + Afinidade de IRQ (fora da CPU 0) em classes PCI suportadas
Write-Host "  -> Calibrando dispositivos PCI (MSI Mode + afinidade de IRQ)... " -ForegroundColor Yellow
# GATE DO HARDWARE PROFILER (v3.6): MSI Mode EXCLUSIVAMENTE em GPU (Display)
# e placa de rede (Net) — nunca em todos os dispositivos PCI. Sem perfil,
# vale o mesmo padrao conservador.
$msiClasses = @("Display", "Net")
$affinityClasses = @("Display", "Net")
$hwProfile = $null
$hwProfilePath = Join-Path $BudaRoot "config\hardware-profile.json"
if (Test-Path $hwProfilePath) { try { $hwProfile = Get-Content $hwProfilePath -Raw | ConvertFrom-Json } catch {} }
if ($hwProfile -and $hwProfile.decisions.'performance.msiModeClasses') {
    $msiClasses = @($hwProfile.decisions.'performance.msiModeClasses')
    $affinityClasses = $msiClasses
}
$gpuPrefAllowed = $false
if ($hwProfile) { $gpuPrefAllowed = [bool]$hwProfile.decisions.'performance.gpuPreferenceForGames' }
$logicalCpus = [Environment]::ProcessorCount
$pci = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -like "PCI\*" }
foreach ($dev in $pci) {
    Add-Points 1
    if ($dev.Class -notin $msiClasses) { continue }
    $devParams = "SYSTEM\CurrentControlSet\Enum\$($dev.InstanceId)\Device Parameters"
    $msiKey = "HKLM:\$devParams\Interrupt Management\MessageSignaledInterruptProperties"
    if (Test-Path $msiKey) {
        Backup-Value $msiKey "HKLM\$devParams\Interrupt Management\MessageSignaledInterruptProperties" "MSISupported"
        try {
            Set-ItemProperty -Path $msiKey -Name "MSISupported" -Type DWord -Value 1 -ErrorAction Stop
            Add-Points 1 $true
        } catch {}
    }
    # Afinidade de IRQ real: todos os processadores logicos exceto a CPU 0
    if ($dev.Class -in $affinityClasses -and $logicalCpus -ge 2) {
        $affKey = "HKLM:\$devParams\Interrupt Management\Affinity Policy"
        New-Item -Path $affKey -Force -ErrorAction SilentlyContinue | Out-Null
        if (Test-Path $affKey) {
            Backup-Value $affKey "HKLM\$devParams\Interrupt Management\Affinity Policy" "DevicePolicy"
            Backup-Value $affKey "HKLM\$devParams\Interrupt Management\Affinity Policy" "TargetProcessors"
            # Isola o NUCLEO FISICO 0 inteiro: com Hyper-Threading, a CPU 1 e a
            # irma logica da CPU 0 (mesmo nucleo fisico) — tirar so a CPU 0 nao
            # isolava nada em CPUs 2c/4t como o i5-4210U. Excluimos as primeiras
            # (threads/nucleo) CPUs logicas. Em 2c/4t sobram as CPUs 2-3: valide
            # no seu jogo principal se nenhum nucleo especifico satura.
            $firstCpu = 1
            try {
                $procInfo = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
                if ($procInfo.NumberOfCores -gt 0) {
                    $ratio = [int]($procInfo.NumberOfLogicalProcessors / $procInfo.NumberOfCores)
                    if ($ratio -ge 1 -and $ratio -lt $logicalCpus) { $firstCpu = $ratio }
                }
            } catch {}
            $mask = New-Object byte[] ([int][math]::Ceiling($logicalCpus / 8))
            for ($cpu = $firstCpu; $cpu -lt $logicalCpus; $cpu++) { $mask[[int]($cpu / 8)] = $mask[[int]($cpu / 8)] -bor (1 -shl ($cpu % 8)) }
            try {
                Set-ItemProperty -Path $affKey -Name "DevicePolicy" -Type DWord -Value 4 -ErrorAction Stop
                Set-ItemProperty -Path $affKey -Name "TargetProcessors" -Type Binary -Value $mask -ErrorAction Stop
                Add-Points 1 $true
            } catch {}
        }
    }
}

# 2. USB sem economia de energia (com backup) — SOMENTE sem bateria.
# Em notebook, desligar a economia USB drena a bateria: o Profiler bloqueia.
$usbAllowed = $true
if ($hwProfile -and $hwProfile.decisions.'performance.usbPowerSavingOff' -eq $false) { $usbAllowed = $false }
if (-not $hwProfile) { try { if (Get-CimInstance Win32_Battery -ErrorAction Stop) { $usbAllowed = $false } } catch {} }
if (-not $usbAllowed) { Write-Host "  -> USB: economia de energia MANTIDA (notebook com bateria)." -ForegroundColor DarkGray }
if ($usbAllowed) {
Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Enum\USB" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    Add-Points 1
    if ($_.PSPath -match "Device Parameters$") {
        $regPath = $_.Name  # HKEY_LOCAL_MACHINE\SYSTEM\...\Device Parameters
        Backup-Value $_.PSPath $regPath "EnhancedPowerManagementEnabled"
        Backup-Value $_.PSPath $regPath "AllowIdleIrpInD3"
        try {
            Set-ItemProperty -Path $_.PSPath -Name "EnhancedPowerManagementEnabled" -Type DWord -Value 0 -ErrorAction Stop
            Set-ItemProperty -Path $_.PSPath -Name "AllowIdleIrpInD3" -Type DWord -Value 0 -ErrorAction SilentlyContinue
            Add-Points 2 $true
        } catch {}
    }
}

}
# 3. Perfil de GPU de alto desempenho por jogo — SOMENTE notebook hibrido
# (decisao do Profiler; em desktop, forcaria a dGPU ate em launcher/2D).
if (-not $gpuPrefAllowed) {
    Write-Host "  -> GpuPreference em massa pulada (Profiler: nao e notebook hibrido)." -ForegroundColor DarkGray
}
if ($gpuPrefAllowed) {
Write-Host "  -> Criando perfil de alto desempenho por jogo detectado..." -ForegroundColor Yellow
$gameRoots = @(
    "$env:ProgramFiles\Steam\steamapps\common",
    "${env:ProgramFiles(x86)}\Steam\steamapps\common",
    "$env:ProgramFiles\Epic Games",
    "${env:ProgramFiles(x86)}\Epic Games",
    "$env:ProgramFiles\Riot Games",
    "$env:ProgramFiles\EA Games",
    "${env:ProgramFiles(x86)}\Origin Games"
)
$prefKey = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"
New-Item -Path $prefKey -Force | Out-Null
$seen = @{}
foreach ($root in $gameRoots) {
    if (-not (Test-Path $root)) { continue }
    Get-ChildItem -Path $root -Filter *.exe -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -gt 5MB } | Select-Object -First 300 | ForEach-Object {
            Add-Points 1
            if (-not $seen.ContainsKey($_.FullName)) {
                $seen[$_.FullName] = $true
                Backup-Value $prefKey "HKCU\Software\Microsoft\DirectX\UserGpuPreferences" $_.FullName
                try {
                    Set-ItemProperty -Path $prefKey -Name $_.FullName -Type String -Value "GpuPreference=2;" -ErrorAction Stop
                    $script:GameProfiles++
                    Add-Points 1 $true
                } catch {}
            }
        }
}

}
# (fim do gate GpuPreference)

# 4. Auditoria de pontos do sistema (1 ponto por item real, sem multiplicador)
Write-Host "  -> Auditando servicos, pacotes, tarefas, dispositivos e Registro..." -ForegroundColor Yellow
try { Add-Points ((Get-CimInstance Win32_Service -ErrorAction Stop).Count) } catch {}
try { Add-Points (Get-AppxPackage -AllUsers -ErrorAction Stop).Count } catch {}
try { Add-Points (Get-AppxProvisionedPackage -Online -ErrorAction Stop).Count } catch {}
try { Add-Points (Get-ScheduledTask -ErrorAction Stop).Count } catch {}
try { Add-Points (Get-PnpDevice -ErrorAction Stop).Count } catch {}
try { Add-Points (Get-WindowsOptionalFeature -Online -ErrorAction Stop).Count } catch {}
try { Add-Points (Get-NetAdapter -ErrorAction Stop).Count } catch {}
try {
    $svcKeys = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Services" -ErrorAction Stop
    foreach ($k in $svcKeys) {
        $props = (Get-ItemProperty -Path $k.PSPath -ErrorAction SilentlyContinue).PSObject.Properties |
            Where-Object { $_.Name -notmatch '^PS' }
        Add-Points ([math]::Max(1, @($props).Count))
    }
} catch {}

# 5. Grava o script de reversao ANTES do relatorio (rigidez: nunca sem saida)
$revertPath = Join-Path $BudaRoot "Revert\Reverter-Modulo-10.cmd"
@("@echo off", "REM Reverter Modulo 10 (UltraGamer: MSI, IRQ, USB, GpuPreference) - gerado em $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')") +
    $script:RevertLines +
    @("echo UltraGamer revertido. Reinicie o computador.") |
    Set-Content -Path $revertPath -Encoding ASCII

# 6. Relatorio verificavel e honesto
$reportPath = Join-Path $BudaRoot "Logs\UltraGamer-Report.txt"
@"
================================================================================
  BUDAOS 10 — MOTOR ULTRAGAMER (RELATORIO REAL DESTA EXECUCAO)
================================================================================
Data/Hora            : $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Verificacoes feitas  : $script:Inspected itens reais lidos (1 ponto por item,
                       sem multiplicadores — numero varia por maquina)
Ajustes aplicados    : $script:Applied (MSI, afinidade de IRQ, USB, GPU)
Perfis de jogo (GPU) : $script:GameProfiles executaveis em alto desempenho
Dispositivos PCI     : $(@($pci).Count) detectados neste hardware
Reversao completa    : $revertPath (valores originais gravados antes)

Notas honestas de engenharia:
- MSI Mode so e ativado quando o driver expoe MessageSignaledInterruptProperties.
- Afinidade de IRQ: DevicePolicy=4 isolando o NUCLEO FISICO 0 inteiro
  (com Hyper-Threading, exclui tambem a irma logica da CPU 0). Em CPUs de
  poucos nucleos (2c/4t), o trabalho concentra nos restantes: se o seu jogo
  principal saturar um nucleo especifico, reverta com Reverter-Modulo-10.cmd
  e compare — a decisao final e do seu hardware, nao do marketing.
- Ganho de FPS depende do gargalo de cada maquina; nenhum ajuste remove o
  Defender ou desliga mitigacoes de seguranca.
================================================================================
"@ | Set-Content -Path $reportPath -Encoding UTF8

Write-Host "  [OK] UltraGamer: $script:Inspected verificacoes, $script:Applied ajustes, $script:GameProfiles perfis de jogo." -ForegroundColor Green
Write-Host "       Reversao: $revertPath | Relatorio: $reportPath" -ForegroundColor DarkGray
