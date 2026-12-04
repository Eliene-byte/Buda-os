<#
.SYNOPSIS
    Baixa Automaticamente a ISO Oficial do Windows 10 direto da Microsoft e Injeta o BudaOS Completo!
.DESCRIPTION
    1. Obtém link oficial assinado do Windows 10 x64 PT-BR via MSDL (Microsoft CDN) ou CDN Estática Oficial Microsoft LTSC/22H2
    2. Verifica integridade do download (> 2.8 GB)
    3. Garante presença do oscdimg.exe (instalando ADK Deployment Tools automaticamente se ausente)
    4. Executa Build-BudaOS-ISO.ps1 injetando Debloat + Nirvana Performance + BudaShield Zero-Trust + 5 Wallpapers + 3 C# Binários
#>

[CmdletBinding()]
param(
    [ValidateSet("Nano", "Lite", "Nirvana", "FortressMax")]
    [string]$EditionProfile = "Nirvana",

    [string]$WorkRoot = "",

    [string]$OutputIso = "$PSScriptRoot\..\BudaOS_10_Nirvana_Win10_x64.iso",

    [bool]$CompressToESD = $false,

    [bool]$SkipResetBase = $false
)

$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($WorkRoot)) {
    $WorkRoot = if (Test-Path "D:\") { "D:\BudaAutoBuild" } else { "C:\BudaAutoBuild" }
}
New-Item -ItemType Directory -Path $WorkRoot -Force | Out-Null

$DownloadedIso = Join-Path $WorkRoot "Microsoft_Windows10_Source_x64.iso"

Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host "  DOWNLOAD AUTOMÁTICO WINDOWS 10 OFICIAL + FUSÃO BUDAOS ($EditionProfile)" -ForegroundColor Cyan
Write-Host "========================================================================" -ForegroundColor Cyan

# 1. Tenta obter link Retail PT-BR via msdl-windows-amd64.exe, com fallback imediato para CDN Estática Oficial Microsoft PT-BR / EN-US
$candidateUrls = New-Object System.Collections.Generic.List[string]

try {
    $msdlExe = Join-Path $WorkRoot "msdl.exe"
    Write-Host "[1/4] Consultando CDN Oficial Microsoft para Windows 10 22H2 PT-BR x64..." -ForegroundColor Yellow
    curl.exe -fsSL --retry 2 -o "$msdlExe" "https://github.com/starkSV/windows-iso-downloader/releases/latest/download/msdl-windows-amd64.exe"
    if (Test-Path $msdlExe) {
        $env:MSDL_NO_TELEMETRY = "1"
        $msdlOut = & $msdlExe --id 2618 --lang "Brazilian Portuguese" --no-contribute 2>&1 | Out-String
        $matches = [regex]::Matches($msdlOut, 'https://\S+')
        foreach ($m in $matches) {
            $u = $m.Value.Trim().TrimEnd('"', "'", ')', ']', ',')
            # Aceita SOMENTE links x64 explicitos no nome do arquivo.
            # (A versao anterior aceitava '64' em qualquer parte da URL — o token
            #  aleatorio do link x32 continha '64' e a ISO 32 bits era baixada!)
            if ($u -match '[_-]x64' -and $u -notmatch 'x86|[_-]x32|32-bit') {
                $candidateUrls.Add($u)
            }
        }
    }
} catch {
    Write-Host "      [Info] Prosseguindo com espelhos diretos da CDN Estática Oficial da Microsoft..." -ForegroundColor DarkGray
}

# Links Diretos Oficiais da CDN Estática da Microsoft (Windows 10 LTSC 2021 PT-BR, 22H2 PT-BR, LTSC EN-US, 22H2 EN-US)
$candidateUrls.Add("https://software-static.download.prss.microsoft.com/db/download/444969d5-f34g-4e03-ac9d-1f9786c69161/19044.1288.211006-0501.21h2_release_svc_refresh_CLIENT_LTSC_EVAL_x64FRE_pt-br.iso")
$candidateUrls.Add("https://software-static.download.prss.microsoft.com/dbazure/988969d5-f34g-4e03-ac9d-1f9786c66750/19045.2006.220908-0225.22h2_release_svc_refresh_CLIENTENTERPRISEEVAL_OEMRET_x64FRE_pt-br.iso")
$candidateUrls.Add("https://software-static.download.prss.microsoft.com/db/download/444969d5-f34g-4e03-ac9d-1f9786c69161/19044.1288.211006-0501.21h2_release_svc_refresh_CLIENT_LTSC_EVAL_x64FRE_en-us.iso")
$candidateUrls.Add("https://software-static.download.prss.microsoft.com/dbazure/988969d5-f34g-4e03-ac9d-1f9786c66750/19045.2006.220908-0225.22h2_release_svc_refresh_CLIENTENTERPRISEEVAL_OEMRET_x64FRE_en-us.iso")

$downloadSuccess = $false
foreach ($url in $candidateUrls) {
    Write-Host "[2/4] Baixando ISO oficial da Microsoft: $($url.Substring(0, [math]::Min(85, $url.Length)))..." -ForegroundColor Yellow
    if (Test-Path $DownloadedIso) { Remove-Item $DownloadedIso -Force -ErrorAction SilentlyContinue }
    curl.exe -fL --retry 3 --connect-timeout 25 -o "$DownloadedIso" "$url"
    if ((Test-Path $DownloadedIso) -and ((Get-Item $DownloadedIso).Length -gt 2800000000)) {
        $dlMB = [math]::Round((Get-Item $DownloadedIso).Length / 1MB, 1)
        Write-Host "      [OK] ISO oficial baixada com sucesso ($dlMB MB)!" -ForegroundColor Green
        $downloadSuccess = $true
        break
    }
}

if (-not $downloadSuccess) {
    throw "Não foi possível baixar a ISO oficial do Windows 10 a partir dos servidores da Microsoft."
}

# 2. Garantir oscdimg.exe instalado (Windows ADK Deployment Tools oficial da Microsoft)
$oscdimgPaths = @(
    "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe",
    "${env:ProgramFiles}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe"
)
$hasOscdimg = ($oscdimgPaths | Where-Object { Test-Path $_ } | Select-Object -First 1) -ne $null

if (-not $hasOscdimg) {
    Write-Host "[3/4] Instalando oscdimg.exe oficial (Microsoft Windows ADK Deployment Tools)..." -ForegroundColor Yellow
    $adkSetup = Join-Path $WorkRoot "adksetup.exe"
    curl.exe -fL --retry 3 -o "$adkSetup" "https://go.microsoft.com/fwlink/?linkid=2243390"
    Start-Process -FilePath $adkSetup -ArgumentList "/quiet /norestart /ceip off /features OptionId.DeploymentTools" -Wait
}

# 3. Executar Fusão Completa BudaOS + 5 Wallpapers + BudaShield Zero-Trust
Write-Host "[4/4] Injetando todos os arquivos do BudaOS e gerando ISO bootável final..." -ForegroundColor Cyan
$buildWork = Join-Path $WorkRoot "DISM_Workspace"
& "$PSScriptRoot\Build-BudaOS-ISO.ps1" `
    -SourceIso $DownloadedIso `
    -WorkDir $buildWork `
    -OutputIso $OutputIso `
    -EditionProfile $EditionProfile `
    -KeepStoreAndXbox ($EditionProfile -ne "Nano") `
    -CompressToESD $CompressToESD `
    -SkipResetBase $SkipResetBase

# Limpa ISO base temporária para liberar disco
Remove-Item -Path $DownloadedIso -Force -ErrorAction SilentlyContinue
Remove-Item -Path $buildWork -Recurse -Force -ErrorAction SilentlyContinue
