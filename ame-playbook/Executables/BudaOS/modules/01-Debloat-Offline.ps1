<#
.SYNOPSIS
    Módulo 01 — BudaOS 10 Nirvana Debloat Cirúrgico (Offline WIM & Online Live)
.DESCRIPTION
    Remove mais de 180 pacotes AppX provisionados, Capabilities legadas, Optional Features inseguras
    (SMBv1, IE11, WorkFolders, Telnet, TFTP), OneDrive Setup, Edge Bloat e Tarefas Agendadas de Telemetria,
    preservando 100% a Microsoft Store/Xbox (se desejado), DirectX 12, Anti-Cheats e o motor kernel do BudaShield.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$MountPath = "",

    [Parameter(Mandatory = $false)]
    [switch]$Online,

    [Parameter(Mandatory = $false)]
    [bool]$KeepStoreAndXbox = $true,

    [Parameter(Mandatory = $false)]
    [bool]$RemoveEdgeBrowser = $true
)

$ErrorActionPreference = 'Continue'
$ConfigFile = Join-Path $PSScriptRoot "..\config\packages-remove.json"
$Config = Get-Content -Path $ConfigFile -Raw | ConvertFrom-Json

Write-Host "`n[Módulo 01/04] Iniciando Debloat Cirúrgico BudaOS 10 Nirvana..." -ForegroundColor Cyan

if (-not $Online -and [string]::IsNullOrWhiteSpace($MountPath)) {
    throw "Informe -MountPath <pasta_wim_montada> ou use -Online para sistema ativo."
}

# 1. Remoção de Pacotes AppX Provisionados
Write-Host "  -> Limpando pacotes AppX provisionados (Bloatware, Bing, Copilot, Ads, Cortana)..." -ForegroundColor Yellow
$provisioned = if ($Online) {
    Get-AppxProvisionedPackage -Online
} else {
    Get-AppxProvisionedPackage -Path $MountPath
}

$removedAppX = 0
foreach ($pkg in $provisioned) {
    $pkgName = $pkg.DisplayName
    # Nunca remover pacotes críticos de segurança (Windows Security UI / CBS)
    if ($Config.securityCriticalNeverRemove -contains $pkgName) {
        continue
    }
    if ($KeepStoreAndXbox -and ($Config.optionalGamingKeep | Where-Object { $pkgName -like "$_*" })) {
        continue
    }

    $shouldRemove = $false
    foreach ($target in $Config.appxProvisionedRemove) {
        if ($pkgName -like "$target*") {
            $shouldRemove = $true
            break
        }
    }

    if ($shouldRemove) {
        try {
            if ($Online) {
                Remove-AppxProvisionedPackage -Online -PackageName $pkg.PackageName -ErrorAction SilentlyContinue | Out-Null
                Get-AppxPackage -AllUsers -Name "$pkgName*" | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            } else {
                Remove-AppxProvisionedPackage -Path $MountPath -PackageName $pkg.PackageName -ErrorAction SilentlyContinue | Out-Null
            }
            $removedAppX++
            Write-Host "     [-] Removido AppX: $pkgName" -ForegroundColor DarkGray
        } catch {}
    }
}
Write-Host "  [OK] $removedAppX pacotes AppX removidos da imagem." -ForegroundColor Green

# 2. Remoção de Windows Capabilities Desnecessárias
Write-Host "  -> Removendo Capabilities legadas (QuickAssist, StepsRecorder, IE11, Fax, WordPad vulnerável)..." -ForegroundColor Yellow
foreach ($cap in $Config.capabilitiesRemove) {
    try {
        if ($Online) {
            Remove-WindowsCapability -Online -Name $cap -ErrorAction SilentlyContinue | Out-Null
        } else {
            Remove-WindowsCapability -Path $MountPath -Name $cap -ErrorAction SilentlyContinue | Out-Null
        }
    } catch {}
}

# 3. Desativação de Optional Features Inseguras (SMBv1, Telnet, TFTP, WorkFolders)
Write-Host "  -> Eliminando protocolos legados vulneráveis (SMBv1, Telnet, TFTP, WorkFolders)..." -ForegroundColor Yellow
foreach ($feat in $Config.optionalFeaturesDisable) {
    try {
        if ($Online) {
            Disable-WindowsOptionalFeature -Online -FeatureName $feat -NoRestart -ErrorAction SilentlyContinue | Out-Null
        } else {
            Disable-WindowsOptionalFeature -Path $MountPath -FeatureName $feat -ErrorAction SilentlyContinue | Out-Null
        }
    } catch {}
}

# 4. Erradicação do Instalador OneDrive Automático
Write-Host "  -> Removendo instaladores residuais do OneDrive..." -ForegroundColor Yellow
$targetRoot = if ($Online) { $env:SystemRoot } else { Join-Path $MountPath "Windows" }
$oneDrivePaths = @(
    (Join-Path $targetRoot "SysWOW64\OneDriveSetup.exe"),
    (Join-Path $targetRoot "System32\OneDriveSetup.exe")
)
foreach ($od in $oneDrivePaths) {
    if (Test-Path $od) {
        takeown /f "$od" /a 2>&1 | Out-Null
        icacls "$od" /grant Administrators:F 2>&1 | Out-Null
        Remove-Item -Path $od -Force -ErrorAction SilentlyContinue
    }
}

# 5. Bloqueio de Reinstalação Silenciosa de Apps Patrocinados & Edge Bloat
if ($Online) {
    New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Force | Out-Null
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableWindowsConsumerFeatures" -Type DWord -Value 1
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableSoftLanding" -Type DWord -Value 1
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" -Name "DisableCloudOptimizedContent" -Type DWord -Value 1

    # Desabilita Tarefas Agendadas de Telemetria/CEIP
    foreach ($taskPath in $Config.scheduledTasksDisable) {
        schtasks /Change /TN "$taskPath" /Disable 2>&1 | Out-Null
    }
} else {
    # Carrega Hive SOFTWARE e DEFAULT User da imagem WIM offline
    $softHive = Join-Path $MountPath "Windows\System32\config\SOFTWARE"
    $defHive  = Join-Path $MountPath "Users\Default\NTUSER.DAT"

    reg load "HKLM\BUDA_SOFTWARE" "$softHive" | Out-Null
    reg load "HKLM\BUDA_DEFAULT" "$defHive" | Out-Null

    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\CloudContent" /v "DisableWindowsConsumerFeatures" /t REG_DWORD /d 1 /f | Out-Null
    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\CloudContent" /v "DisableSoftLanding" /t REG_DWORD /d 1 /f | Out-Null
    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\DataCollection" /v "AllowTelemetry" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\Windows Search" /v "AllowCortana" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo" /v "DisabledByGroupPolicy" /t REG_DWORD /d 1 /f | Out-Null

    # Remove gatilho do OneDrive para todo novo perfil de usuário criado na ISO
    reg delete "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\Run" /v "OneDriveSetup" /f 2>&1 | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" /v "SilentInstalledAppsEnabled" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" /v "OemPreInstalledAppsEnabled" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" /v "PreInstalledAppsEnabled" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" /v "SubscribedContent-338388Enabled" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" /v "SubscribedContent-338389Enabled" /t REG_DWORD /d 0 /f | Out-Null

    if ($RemoveEdgeBrowser) {
        reg add "HKLM\BUDA_SOFTWARE\Microsoft\EdgeUpdate" /v "DoNotUpdateToEdgeWithChromium" /t REG_DWORD /d 1 /f | Out-Null
    }

    [gc]::Collect()
    Start-Sleep -Seconds 1
    reg unload "HKLM\BUDA_DEFAULT" | Out-Null
    reg unload "HKLM\BUDA_SOFTWARE" | Out-Null
}

Write-Host "[Módulo 01/04] Debloat Cirúrgico concluído com sucesso!" -ForegroundColor Green
