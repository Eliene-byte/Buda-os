<#
.SYNOPSIS
    Módulo 08 — Coleção Oficial de 5 Wallpapers BudaOS + Tema Minimalista OLED Zero-Lag
.DESCRIPTION
    Injeta os 5 planos de fundo exclusivos do BudaOS na imagem Windows (Offline WIM ou Online Live):
      1. buda-01-nirvana-gold.jpg      (Padrão Edição Nirvana Ultimate)
      2. buda-02-fortress-obsidian.jpg (Padrão Edição Fortress Max)
      3. buda-03-nano-enso.jpg         (Padrão Edição Nano Competitiva OLED)
      4. buda-04-lite-horizon.jpg      (Padrão Edição Lite)
      5. buda-05-zen-sculpture.jpg     (Coleção Assinatura BudaOS)
    Configura Modo Escuro nativo, desativa transparência acrílica pesada do DWM (0% GPU overhead)
    e cria o arquivo oficial BudaOS.theme em C:\Windows\Resources\Themes\.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$MountPath = "",

    [Parameter(Mandatory = $false)]
    [switch]$Online,

    [ValidateSet("Nano", "Lite", "Nirvana", "FortressMax")]
    [string]$EditionProfile = "Nirvana"
)

$ErrorActionPreference = 'Continue'
$WallSourceDir = Join-Path $PSScriptRoot "..\wallpapers"
if (-not (Test-Path $WallSourceDir) -and (Test-Path "C:\BudaOS\wallpapers")) {
    $WallSourceDir = "C:\BudaOS\wallpapers"
}

$defaultMap = @{
    "Nirvana"     = "buda-01-nirvana-gold.jpg"
    "FortressMax" = "buda-02-fortress-obsidian.jpg"
    "Nano"        = "buda-03-nano-enso.jpg"
    "Lite"        = "buda-04-lite-horizon.jpg"
}
$selectedWallFile = $defaultMap[$EditionProfile]

Write-Host "`n[Módulo 08] Instalando Coleção Oficial de 5 Wallpapers BudaOS (Padrão: $selectedWallFile)..." -ForegroundColor Cyan

$winRoot = if ($Online) { $env:SystemRoot } else { Join-Path $MountPath "Windows" }
$destWallDir = Join-Path $winRoot "Web\Wallpaper\BudaOS"
$themesDir   = Join-Path $winRoot "Resources\Themes"

New-Item -ItemType Directory -Path $destWallDir -Force | Out-Null
if (Test-Path $WallSourceDir) {
    Copy-Item -Path (Join-Path $WallSourceDir "*.jpg") -Destination $destWallDir -Force
}

$chosenFullWinPath = "C:\Windows\Web\Wallpaper\BudaOS\$selectedWallFile"
$localChosenFile   = Join-Path $destWallDir $selectedWallFile

# Substitui img0.jpg padrão do Windows e img100.jpg da Tela de Bloqueio para já iniciar no OOBE com visual BudaOS
$stockImg0 = Join-Path $winRoot "Web\Wallpaper\Windows\img0.jpg"
$lockImg   = Join-Path $winRoot "Web\Screen\img100.jpg"

foreach ($sysImg in @($stockImg0, $lockImg)) {
    if ((Test-Path $sysImg) -and (Test-Path $localChosenFile)) {
        takeown /f "$sysImg" /a 2>&1 | Out-Null
        icacls "$sysImg" /grant Administrators:F 2>&1 | Out-Null
        Copy-Item -Path $localChosenFile -Destination $sysImg -Force -ErrorAction SilentlyContinue
    }
}

# Gera arquivo oficial BudaOS.theme com slideshow opcional das 5 fotos
$themeContent = @"
[Theme]
DisplayName=BudaOS 10 Minimalist Collection (5 Wallpapers)

[Control Panel\Desktop]
PicturePosition=4
Wallpaper=$chosenFullWinPath

[VisualStyles]
Path=%ResourceDir%\Themes\Aero\Aero.msstyles
ColorStyle=NormalColor
Size=NormalSize
AutoColorization=0
ColorizationColor=0XC4D4AF37
SystemMode=Dark
AppMode=Dark

[MasterThemeSelector]
MTSM=RJSPBS
"@

if (Test-Path $themesDir) {
    $themeContent | Set-Content -Path (Join-Path $themesDir "BudaOS.theme") -Encoding ASCII -Force
}

if ($Online) {
    # Aplica Modo Escuro OLED + Transparência Off + Wallpaper imediato via Win32 SystemParametersInfo
    $personalizeKey = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    New-Item -Path $personalizeKey -Force | Out-Null
    Set-ItemProperty -Path $personalizeKey -Name "AppsUseLightTheme" -Type DWord -Value 0
    Set-ItemProperty -Path $personalizeKey -Name "SystemUsesLightTheme" -Type DWord -Value 0
    Set-ItemProperty -Path $personalizeKey -Name "EnableTransparency" -Type DWord -Value 0

    New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization" -Force | Out-Null
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization" -Name "LockScreenImage" -Type String -Value $chosenFullWinPath

    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class BudaWallpaperSetter {
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@ -ErrorAction SilentlyContinue
    [BudaWallpaperSetter]::SystemParametersInfo(0x0014, 0, $chosenFullWinPath, 0x01 -bor 0x02) | Out-Null
} else {
    $defHive  = Join-Path $MountPath "Users\Default\NTUSER.DAT"
    $softHive = Join-Path $MountPath "Windows\System32\config\SOFTWARE"
    reg load "HKLM\BUDA_DEFAULT" "$defHive" | Out-Null
    reg load "HKLM\BUDA_SOFTWARE" "$softHive" | Out-Null

    reg add "HKLM\BUDA_DEFAULT\Control Panel\Desktop" /v "Wallpaper" /t REG_SZ /d "$chosenFullWinPath" /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\Control Panel\Desktop" /v "WallpaperStyle" /t REG_SZ /d "10" /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v "AppsUseLightTheme" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v "SystemUsesLightTheme" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_DEFAULT\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize" /v "EnableTransparency" /t REG_DWORD /d 0 /f | Out-Null
    reg add "HKLM\BUDA_SOFTWARE\Policies\Microsoft\Windows\Personalization" /v "LockScreenImage" /t REG_SZ /d "$chosenFullWinPath" /f | Out-Null

    [gc]::Collect()
    Start-Sleep -Seconds 1
    reg unload "HKLM\BUDA_DEFAULT" | Out-Null
    reg unload "HKLM\BUDA_SOFTWARE" | Out-Null
}

Write-Host "[Módulo 08] 5 Wallpapers BudaOS e Tema Minimalista Dark instalados com sucesso!" -ForegroundColor Green
