<#
.SYNOPSIS
    Modulo 11 — Pacote Offline Completo BudaOS (ferramentas embutidas no .apbx)
.DESCRIPTION
    Instala/extrai as ferramentas offline de C:\BudaOS\Tools\OfflinePack,
    sem precisar de internet. Modos:
      Monitor : CapFrameX, LibreHardwareMonitor, NVIDIA Profile Inspector.
      Apps    : 7-Zip, BCUninstaller, Rainmeter, Notepad++, HandBrake.
      Terminal: Windows Terminal, NanaZip, TranslucentTB (MSIX).
      Latency : DXVK (atual + legado pre-2015), Magpie (upscaling p/ GPU
                fraca), Special K, GoInterruptPolicy (afinidade de IRQ),
                Mem Reduct, Sysinternals (TCPView/Process Explorer/RAMMap/
                Autoruns/Procmon), Angry IP Scanner, ParkControl e
                Process Lasso (CPU sem parking em PCs antigos).
      Legacy  : DirectX End-User Runtime (jun/2010, jogos antigos),
                FanControl (.NET 4.8) e PCSX2 (emulacao leve via Vulkan).
      Stream  : Sunshine — streaming de jogos na rede local com latencia
                de poucos ms (jogue do PC antigo para TV/celular/PC fraco).
    Ferramentas de injecao (DXVK/Special K) sao apenas EXTRAIDAS para
    C:\BudaOS\Tools: nunca injetamos DLLs em jogos automaticamente
    (anti-cheat/banimento e seguranca do usuario em primeiro lugar).
#>

[CmdletBinding()]
param(
    [ValidateSet("Monitor", "Apps", "Terminal", "Latency", "Legacy", "Stream")]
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
    Write-Host "  [AVISO] Pacote offline nao encontrado em $Pack (use o .apbx completo da Release)." -ForegroundColor Yellow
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

function Copy-Tool([string]$file, [string]$destName) {
    $path = Join-Path $Pack $file
    if (Test-Path $path) { Copy-Item $path (Join-Path $Tools $destName) -Force }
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
    "Latency" {
        Expand-Tool "DXVK.zip" "DXVK"
        Expand-Tool "DXVK-Legacy.zip" "DXVK-Legacy"
        Expand-Tool "Magpie-x64.zip" "Magpie"
        Expand-Tool "SpecialK.zip" "SpecialK"
        Expand-Tool "Sysinternals-Latency.zip" "Sysinternals"
        Copy-Tool "GoInterruptPolicy.exe" "GoInterruptPolicy.exe"
        Copy-Tool "AngryIPScanner.exe" "AngryIPScanner.exe"
        Install-Exe "MemReduct-Setup.exe" "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART" "Mem Reduct"
        Install-Exe "ParkControl-Setup.exe" "/S" "ParkControl (CPU sem parking)"
        Install-Exe "ProcessLasso-Setup.exe" "/S" "Process Lasso (prioridades de CPU)"
        Write-Host "  [Nota] DXVK/Special K ficam em C:\BudaOS\Tools para uso manual por jogo (evite em jogos com anti-cheat)." -ForegroundColor DarkCyan
    }
    "Legacy" {
        Install-Exe "DirectX-Redist-2010.exe" "/Q" "DirectX End-User Runtime (jun/2010)"
        Expand-Tool "FanControl.zip" "FanControl"
        Expand-Tool "PCSX2-x64.zip" "PCSX2"
    }
    "Stream" {
        $msi = Join-Path $Pack "Sunshine-Installer.msi"
        if (Test-Path $msi) {
            Write-Host "  -> Instalando Sunshine (streaming LAN de baixa latencia)..." -ForegroundColor Yellow
            try { Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /quiet /norestart" -Wait } catch {}
        }
    }
}

"Pacote Offline ($Mode) processado em $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') a partir de $Pack" |
    Add-Content -Path $log -Encoding UTF8
Write-Host "  [OK] Pacote Offline ($Mode) concluido. Ferramentas em C:\BudaOS\Tools." -ForegroundColor Green
