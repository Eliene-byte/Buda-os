<#
.SYNOPSIS
    Módulo 05 — GPU Deep Tuning (NVIDIA / AMD / Intel) + Separação de Afinidade IRQ por Núcleo de CPU
.DESCRIPTION
    Supera os pacotes pagos de $21.49-$30.49 do AtomOS Ultimate:
      1. Detecta automaticamente GPUs NVIDIA, AMD Radeon e Intel Arc/Iris
      2. Desativa MPO (Multiplane Overlay) do DWM (elimina flickering, black screen e micro-stutter em Alt+Tab)
      3. NVIDIA: Remove telemetria NvTelemetryContainer, desativa Ansel, otimiza Preemption e aplica perfil .NIP
      4. AMD Radeon: Desativa ULPS (Ultra Low Power State), força Shader Cache Always-On (2), desativa Stutter de Downclock
      5. CPU IRQ Affinity: Move interrupções da GPU e da Placa de Rede para fora do Core 0 (núcleo saturado pelo Windows)
#>

[CmdletBinding()]
param(
    [switch]$ApplyPStateZeroNvidia = $false
)

$ErrorActionPreference = 'SilentlyContinue'
Write-Host "`n[Módulo 05] Executando Deep Tuning de GPU + Afinidade Física de Interrupções (IRQ)..." -ForegroundColor Cyan

# 1. Correção Global DWM Multiplane Overlay (MPO) — Recomendado oficialmente para eliminar stutter em DX12/Chromium
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" -Force | Out-Null
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" -Name "OverlayTestMode" -Type DWord -Value 5

# 2. Varredura da Classe de Registro de Vídeo ({4d36e968-e325-11ce-bfc1-08002be10318})
$displayClassPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}"
$subKeys = Get-ChildItem -Path $displayClassPath | Where-Object { $_.PSChildName -match '^\d{4}$' }

foreach ($key in $subKeys) {
    $provider = (Get-ItemProperty -Path $key.PSPath -Name "ProviderName").ProviderName
    $desc     = (Get-ItemProperty -Path $key.PSPath -Name "DriverDesc").DriverDesc
    if (-not $desc) { continue }

    Write-Host "  -> GPU Detectada: $desc ($provider)" -ForegroundColor Green

    if ($provider -match "NVIDIA" -or $desc -match "NVIDIA|GeForce|RTX|GTX") {
        Write-Host "     [+] Aplicando Deep Tuning NVIDIA (Zero Telemetry, Low Preemption Jitter, HDCP Power Saving Off)..." -ForegroundColor Yellow
        # Desativa economia dinâmica de clock PCIe/P-State se solicitado pelo usuário competitivo
        if ($ApplyPStateZeroNvidia) {
            Set-ItemProperty -Path $key.PSPath -Name "DisableDynamicPstate" -Type DWord -Value 1
        }
        Set-ItemProperty -Path $key.PSPath -Name "RMHdcpKeyglobZero" -Type DWord -Value 1

        # Erradica serviços e tarefas de telemetria NVIDIA
        Stop-Service -Name "NvTelemetryContainer" -Force
        sc.exe config "NvTelemetryContainer" start= disabled | Out-Null
        Get-ScheduledTask -TaskName "NvTm*" | Disable-ScheduledTask | Out-Null

        # Importa automaticamente BudaOS-Competitive-NVIDIA.nip se nvidiaProfileInspector estiver presente
        $nipFile = Join-Path $PSScriptRoot "..\profiles\BudaOS-Competitive-NVIDIA.nip"
        $npiExe  = "C:\BudaOS\Tools\nvidiaProfileInspector.exe"
        if ((Test-Path $nipFile) -and (Test-Path $npiExe)) {
            & $npiExe -silentImport $nipFile | Out-Null
            Write-Host "     [+] Perfil competitivo BudaOS-Competitive-NVIDIA.nip importado!" -ForegroundColor Green
        }
    }
    elseif ($provider -match "AMD|Advanced Micro Devices|ATI" -or $desc -match "Radeon|RX ") {
        Write-Host "     [+] Aplicando Deep Tuning AMD Radeon (ULPS=0, ShaderCache Always-On, Zero Stutter)..." -ForegroundColor Yellow
        Set-ItemProperty -Path $key.PSPath -Name "EnableUlps" -Type DWord -Value 0
        Set-ItemProperty -Path $key.PSPath -Name "EnableUlps_NA" -Type String -Value "0"
        Set-ItemProperty -Path $key.PSPath -Name "EnableCrossFireAutoLink" -Type DWord -Value 0
        Set-ItemProperty -Path $key.PSPath -Name "StutterMode" -Type DWord -Value 0
        Set-ItemProperty -Path $key.PSPath -Name "PP_SclkDeepSleepDisable" -Type DWord -Value 1

        $umdPath = Join-Path $key.PSPath "UMD"
        if (Test-Path $umdPath) {
            # "32 00" em binário = Shader Cache Always On no driver Adrenalin
            Set-ItemProperty -Path $umdPath -Name "ShaderCache" -Type Binary -Value ([byte[]](0x32, 0x00))
        }

        # Desativa telemetria AMD User Experience Program
        Stop-Service -Name "AMD External Events Utility" -ErrorAction SilentlyContinue
        Get-ScheduledTask -TaskName "AMDInstallLauncher*", "ModifyLinkUpdate*" | Disable-ScheduledTask | Out-Null
    }
    elseif ($provider -match "Intel" -or $desc -match "Intel.*Arc|Iris|UHD") {
        Write-Host "     [+] Aplicando Otimização Intel Graphics (Panel Self-Refresh Off para Zero Input Lag)..." -ForegroundColor Yellow
        Set-ItemProperty -Path $key.PSPath -Name "PSR2Disable" -Type DWord -Value 1
        Set-ItemProperty -Path $key.PSPath -Name "DisplayPowerSavingTechnology" -Type DWord -Value 0
    }
}

# 3. Separação Inteligente de Afinidade IRQ por Núcleo (Afasta GPU e Placa de Rede do Core 0!)
$logicalCores = [Environment]::ProcessorCount
if ($logicalCores -ge 6) {
    Write-Host "  -> Configurando Afinidade IRQ dedicada ($logicalCores threads detectadas — isolando Core 0)..." -ForegroundColor Yellow
    # Coloca GPU no Core 2 (máscara 0x04) e Placa de Rede no Core 4 (máscara 0x10) para evitar colisão de DPC no Core 0!
    $gpuDevs = Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Display' -and $_.InstanceId -like 'PCI\*' }
    foreach ($g in $gpuDevs) {
        $affPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($g.InstanceId)\Device Parameters\Interrupt Management\Affinity Policy"
        New-Item -Path $affPath -Force | Out-Null
        Set-ItemProperty -Path $affPath -Name "DevicePolicy" -Type DWord -Value 4 # IrqPolicySpecifiedProcessors
        Set-ItemProperty -Path $affPath -Name "AssignmentSetOverride" -Type Binary -Value ([byte[]](0x04, 0x00, 0x00, 0x00))
    }

    $nicDevs = Get-PnpDevice -PresentOnly | Where-Object { $_.Class -eq 'Net' -and $_.InstanceId -like 'PCI\*' }
    foreach ($n in $nicDevs) {
        $affPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\$($n.InstanceId)\Device Parameters\Interrupt Management\Affinity Policy"
        New-Item -Path $affPath -Force | Out-Null
        Set-ItemProperty -Path $affPath -Name "DevicePolicy" -Type DWord -Value 4
        Set-ItemProperty -Path $affPath -Name "AssignmentSetOverride" -Type Binary -Value ([byte[]](0x10, 0x00, 0x00, 0x00))
    }
    Write-Host "     [OK] Interrupções da GPU e Rede isoladas do Core 0 com sucesso!" -ForegroundColor Green
}

Write-Host "[Módulo 05] Deep Tuning de GPU & IRQ concluído!" -ForegroundColor Green
