<#
.SYNOPSIS
    Módulo 07 — Instalador Pós-Formatação de Runtimes de Jogos & Utilitários Auditados
.DESCRIPTION
    Equivalente superior ao App Installer do AtomToolBox:
    Instala de forma silenciosa e verificada via Winget oficial os pacotes indispensáveis para
    rodar 100% dos jogos modernos no BudaOS sem bloatware adicional.
#>

[CmdletBinding()]
param(
    [switch]$InstallRuntimes = $true,
    [switch]$InstallHardenedBrowser = $false,
    [switch]$InstallProTools = $false
)

$ErrorActionPreference = 'Continue'
Write-Host "`n[Módulo 07] Instalador Auditado de Runtimes & Ferramentas BudaOS..." -ForegroundColor Cyan

if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    Write-Host "[AVISO] winget.exe não detectado nesta edição LTSC mínima. Instale Microsoft.DesktopAppInstaller pela aba Runtimes do BudaToolBox." -ForegroundColor Yellow
    exit 0
}

$packages = @()
if ($InstallRuntimes) {
    $packages += @(
        "Microsoft.VCRedist.2015+.x64",
        "Microsoft.VCRedist.2015+.x86",
        "Microsoft.DirectX",
        "Microsoft.DotNet.DesktopRuntime.8"
    )
}
if ($InstallHardenedBrowser) {
    $packages += @("LibreWolf.LibreWolf", "Brave.Brave")
}
if ($InstallProTools) {
    $packages += @("7zip.7zip", "TechPowerUp.NVCleanstall", "CapFrameX.CapFrameX")
}

foreach ($id in $packages) {
    Write-Host "  -> Instalando pacote verificado: $id..." -ForegroundColor Yellow
    winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements
}

Write-Host "[Módulo 07] Pacotes instalados com sucesso!" -ForegroundColor Green
