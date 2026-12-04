<#
.SYNOPSIS
    Modulo 11 — Pacote Offline Completo BudaOS (ferramentas gamer portateis)
.DESCRIPTION
    Instala/extrai as ferramentas offline embutidas no Playbook AME de ~170 MB
    (C:\BudaOS\Tools\OfflinePack), sem precisar de internet:
      Monitor : CapFrameX (benchmark FPS/frametime), LibreHardwareMonitor
                (sensores para a IA termica) e NVIDIA Profile Inspector.
      Apps    : 7-Zip, BCUninstaller, Rainmeter, Notepad++ e HandBrake.
      Terminal: Windows Terminal, NanaZip e TranslucentTB (pacotes MSIX).
#>

[CmdletBinding()]
param(
    [ValidateSet("Monitor", "Apps", "Terminal")]
    [string]$Mode = "Monitor"
)

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS\Tools\OfflinePack") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$Pack = Join-Path $BudaRoot "Tools\OfflinePack"
$Tools = Join-Path $BudaRoot "Tools"
$log = Join-Path $BudaRoot "Logs\OfflinePack-Report.txt"

Write-Host "`n[Modulo 11] Pacote Offline Completo — modo $Mode..." -ForegroundColor Cyan
New-Item -ItemType Directory -Path $Tools -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $BudaRoot "Logs") -Force | Out-Null

if (-not (Test-Path $Pack)) {
    Write-Host "  [AVISO] Pacote offline nao encontrado em $Pack (use o .apbx completo de ~170 MB)." -ForegroundColor Yellow
    return
}

function Expand-Tool([string]$zipName, [string]$folder) {
    $zip = Join-Path $Pack $zipName
    $dest = Join-Path $Tools $folder
    if (Test-Path $zip) {
        Write-Host "  -> Extraindo $zipName para C:\BudaOS\Tools\$folder..." -ForegroundColor Yellow
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        Expand-Archive -Path $zip -DestinationPath $dest -Force
    }
}

function Install-Exe([string]$file, [string]$arguments, [string]$label) {
    $path = Join-Path $Pack $file
    if (Test-Path $path) {
        Write-Host "  -> Instalando $label..." -ForegroundColor Yellow
        try { Start-Process -FilePath $path -ArgumentList $arguments -Wait } catch {}
    }
}

switch ($Mode) {
    "Monitor" {
        Expand-Tool "CapFrameX-Portable.zip" "CapFrameX"
        Expand-Tool "LibreHardwareMonitor.zip" "LibreHardwareMonitor"
        Expand-Tool "NvidiaProfileInspector.zip" "NvidiaProfileInspector"
    }
    "Apps" {
        Install-Exe "7zip-x64.exe" "/S" "7-Zip"
        Install-Exe "BCUninstaller-Setup.exe" "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART" "BCUninstaller"
        Install-Exe "Rainmeter-Setup.exe" "/S" "Rainmeter"
        Install-Exe "NotepadPlusPlus-Setup.exe" "/S" "Notepad++"
        Expand-Tool "HandBrake-Windows.zip" "HandBrake"
    }
    "Terminal" {
        foreach ($msix in @("WindowsTerminal.msixbundle", "NanaZip.msixbundle", "TranslucentTB.msixbundle")) {
            $path = Join-Path $Pack $msix
            if (Test-Path $path) {
                Write-Host "  -> Instalando pacote $msix..." -ForegroundColor Yellow
                try { Add-AppxPackage -Path $path -ErrorAction Stop } catch {
                    Write-Host "     [Aviso] $msix nao instalado neste Windows (Store/LTSC): $($_.Exception.Message)" -ForegroundColor DarkYellow
                }
            }
        }
    }
}

"Pacote Offline ($Mode) processado em $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') a partir de $Pack" |
    Add-Content -Path $log -Encoding UTF8
Write-Host "  [OK] Pacote Offline ($Mode) concluido. Ferramentas em C:\BudaOS\Tools." -ForegroundColor Green
