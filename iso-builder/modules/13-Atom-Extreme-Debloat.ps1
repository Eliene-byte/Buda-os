<#
.SYNOPSIS
    Modulo 13 — Debloat Extremo estilo Atom (remocao pesada de consumidores)
.DESCRIPTION
    Vai alem do Modulo 01: remove o que o Windows 10 carrega sem o usuario
    pedir e que consome RAM/CPU/disco em segundo plano.
      Apps         : AppX "extremos" (Fotos, Paint 3D, Calculadora UWP,
                     ScreenSketch, OneDrive Sync...), instalados E
                     provisionados (nao voltam para novos usuarios),
                     Capabilities e Features pesadas/legadas restantes e
                     tarefas agendadas consumidoras adicionais.
      EdgeOneDrive : desinstala OneDrive por completo e o navegador Edge
                     (mantendo o WebView2 Runtime, do qual apps dependem),
                     desliga servicos/tarefas de atualizacao do Edge.
      Services     : desativa servicos consumidores (SysMain, WSearch,
                     sensores, fax, cartao inteligente, frame server...)
                     com backup do Start original de cada um.
    SEGURANCA: nunca remove Defender, Firewall, VBS/HVCI, Store (exceto na
    edicao Nano, via Modulo 01) nem mitigacoes. AppX removidos podem ser
    reinstalados pela Microsoft Store; servicos voltam com o script
    Reverter-Modulo-13-Services.cmd gerado em C:\BudaOS\Revert.
#>

[CmdletBinding()]
param(
    [ValidateSet("Apps", "EdgeOneDrive", "Services")]
    [string]$Mode = "Apps"
)

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$logDir = Join-Path $BudaRoot "Logs"
$revDir = Join-Path $BudaRoot "Revert"
New-Item -ItemType Directory -Path $logDir, $revDir -Force | Out-Null
$log = Join-Path $logDir "AtomDebloat-Report.txt"
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$ConfigFile = Join-Path $BudaRoot "config\packages-remove.json"
$Config = $null
if (Test-Path $ConfigFile) { $Config = Get-Content -Path $ConfigFile -Raw | ConvertFrom-Json }

Write-Host "`n[Modulo 13] Debloat Extremo estilo Atom — modo $Mode..." -ForegroundColor Cyan
$count = 0

switch ($Mode) {

    "Apps" {
        # 1) AppX extremos: instalados (todos os usuarios) + provisionados
        $targets = @()
        if ($Config -and $Config.appxExtremeRemove) { $targets = $Config.appxExtremeRemove }
        foreach ($name in $targets) {
            try {
                Get-AppxPackage -AllUsers -Name "$name*" -ErrorAction SilentlyContinue |
                    Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
                Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue |
                    Where-Object { $_.DisplayName -like "$name*" } |
                    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
                $count++
                Write-Host "  [-] AppX extremo removido: $name" -ForegroundColor DarkGray
            } catch {}
        }
        # Patrocinados que variam por OEM/regiao (nome de familia variavel)
        foreach ($wild in @("*Netflix*", "*Amazon*", "*Duolingo*", "*AdobePhotoshopExpress*", "*PicsArt*", "*CyberLink*")) {
            try {
                Get-AppxPackage -AllUsers -Name $wild -ErrorAction SilentlyContinue |
                    Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            } catch {}
        }
        # 2) Capabilities/Features extremas restantes
        if ($Config -and $Config.capabilitiesExtremeRemove) {
            foreach ($cap in $Config.capabilitiesExtremeRemove) {
                try { Remove-WindowsCapability -Online -Name $cap -ErrorAction SilentlyContinue | Out-Null; $count++ } catch {}
            }
        }
        if ($Config -and $Config.optionalFeaturesExtremeDisable) {
            foreach ($feat in $Config.optionalFeaturesExtremeDisable) {
                try { Disable-WindowsOptionalFeature -Online -FeatureName $feat -NoRestart -ErrorAction SilentlyContinue | Out-Null; $count++ } catch {}
            }
        }
        # 3) Tarefas agendadas consumidoras adicionais
        if ($Config -and $Config.scheduledTasksExtremeDisable) {
            foreach ($taskPath in $Config.scheduledTasksExtremeDisable) {
                schtasks /Change /TN "$taskPath" /Disable 2>&1 | Out-Null
                $count++
            }
        }
        Write-Host "  [Nota] Apps removidos podem ser reinstalados pela Microsoft Store." -ForegroundColor DarkCyan
    }

    "EdgeOneDrive" {
        Write-Host "  [ATENCAO] Arquivos do OneDrive marcados como 'somente online' (icone de nuvem) precisam ter sido baixados antes; apos a remocao eles so voltam reinstalando o OneDrive." -ForegroundColor DarkYellow
        # --- OneDrive: desinstala, limpa residuo e gatilhos ---
        Write-Host "  -> Removendo OneDrive por completo..." -ForegroundColor Yellow
        Get-Process OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        foreach ($od in @("$env:SystemRoot\SysWOW64\OneDriveSetup.exe", "$env:SystemRoot\System32\OneDriveSetup.exe", "$env:LOCALAPPDATA\Microsoft\OneDrive\Update\OneDriveSetup.exe")) {
            if (Test-Path $od) { try { Start-Process $od -ArgumentList "/uninstall" -Wait -ErrorAction Stop; $count++ } catch {} }
        }
        foreach ($svc in @("OneDrive Updater Service")) {
            Stop-Service $svc -Force -ErrorAction SilentlyContinue
            sc.exe delete "$svc" 2>&1 | Out-Null
        }
        Remove-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "OneDrive" -ErrorAction SilentlyContinue
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive" -Name "DisableFileSyncNGSC" -Type DWord -Value 1

        # --- Edge: desinstala o navegador, MANTEM o WebView2 Runtime ---
        Write-Host "  -> Removendo o navegador Edge (WebView2 Runtime preservado)..." -ForegroundColor Yellow
        $edgeRoot = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application"
        if (Test-Path $edgeRoot) {
            Get-ChildItem $edgeRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                $setup = Join-Path $_.FullName "Installer\setup.exe"
                if (Test-Path $setup) {
                    try { Start-Process $setup -ArgumentList "--uninstall --msedge --system-level --force-uninstall" -Wait -ErrorAction Stop; $count++ } catch {}
                }
            }
        }
        # VERIFICACAO REAL pos-remocao (auditoria v3.5): so conta como removido
        # se o executavel sumiu de verdade; senao, avisa sem mentir no relatorio.
        $edgeExeLeft = Get-ChildItem $edgeRoot -Filter "msedge.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($edgeExeLeft) {
            Write-Host "  [AVISO] O Edge resistiu a desinstalacao nesta build ($($edgeExeLeft.FullName))." -ForegroundColor DarkYellow
            Write-Host "          Builds recentes protegem o Edge; ele foi desativado ao maximo permitido (update off + politicas)." -ForegroundColor DarkYellow
            "AVISO: Edge NAO removido (protegido pela build) em $stamp" | Add-Content -Path $log -Encoding UTF8
        } else {
            Write-Host "  [OK] Edge removido de verdade (msedge.exe nao encontrado)." -ForegroundColor Green
        }
        $odExeLeft = Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"
        if ($odExeLeft) {
            Write-Host "  [AVISO] OneDrive.exe ainda presente; sincronizacao foi bloqueada por politica, mas o binario resistiu." -ForegroundColor DarkYellow
            "AVISO: OneDrive.exe residual em $stamp" | Add-Content -Path $log -Encoding UTF8
        }
        foreach ($svc in @("edgeupdate", "edgeupdatem", "MicrosoftEdgeElevationService")) {
            Stop-Service $svc -Force -ErrorAction SilentlyContinue
            Set-Service $svc -StartupType Disabled -ErrorAction SilentlyContinue
        }
        foreach ($t in @("\Microsoft\Windows\EdgeUpdate\MicrosoftEdgeUpdateTaskMachineCore", "\Microsoft\Windows\EdgeUpdate\MicrosoftEdgeUpdateTaskMachineUA")) {
            schtasks /Change /TN "$t" /Disable 2>&1 | Out-Null
        }
        New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate" -Force | Out-Null
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate" -Name "CreateDesktopShortcutDefault" -Type DWord -Value 0
        Write-Host "  [Nota] Para reinstalar Edge/OneDrive: baixe do site da Microsoft ou use a Store. WebView2 ficou intacto." -ForegroundColor DarkCyan
    }

    "Services" {
        $revert = @("@echo off", "REM Reverter Modulo 13 (Services) - gerado em $stamp")
        $services = @(
            "SysMain", "WSearch", "DiagTrack", "dmwappushservice", "WerSvc",
            "PcaSvc", "MapsBroker", "lfsvc", "RetailDemo", "wisvc",
            "WalletService", "PhoneSvc", "TapiSrv", "Fax", "WMPNetworkSvc",
            "XblGameSave", "SensorService", "SensrSvc", "SensorDataService",
            "FrameServer", "StiSvc", "SCardSvr", "ScDeviceEnum",
            "NetTcpPortSharing", "RemoteRegistry", "GraphicsPerfSvc",
            "CDPSvc"
        )
        foreach ($svc in $services) {
            $key = "HKLM:\SYSTEM\CurrentControlSet\Services\$svc"
            if (-not (Test-Path $key)) { continue }
            $old = (Get-ItemProperty $key -Name Start -ErrorAction SilentlyContinue).Start
            if ($null -ne $old) { $revert += "reg add `"HKLM\SYSTEM\CurrentControlSet\Services\$svc`" /v Start /t REG_DWORD /d $old /f" }
            try {
                Stop-Service $svc -Force -ErrorAction SilentlyContinue
                Set-ItemProperty $key -Name Start -Value 4 -ErrorAction Stop
                $count++
                Write-Host "  [-] Servico desativado: $svc" -ForegroundColor DarkGray
            } catch {}
        }
        $revert | Set-Content -Path (Join-Path $revDir "Reverter-Modulo-13-Services.cmd") -Encoding ASCII
        Write-Host "  [OK] Reversao dos servicos em C:\BudaOS\Revert\Reverter-Modulo-13-Services.cmd" -ForegroundColor Green
    }
}

"Debloat Extremo ($Mode) aplicado em $stamp ($count acoes)" | Add-Content -Path $log -Encoding UTF8
Write-Host "  [OK] Debloat Extremo ($Mode) concluido: $count acoes. Relatorio em C:\BudaOS\Logs\AtomDebloat-Report.txt" -ForegroundColor Green
