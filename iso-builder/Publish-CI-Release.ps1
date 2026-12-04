<#
.SYNOPSIS
    Pipeline CI Cloud — Baixa Windows 10 Oficial, Injeta BudaOS + 5 Wallpapers e Publica Release!
#>

[CmdletBinding()]
param(
    [string]$Edition = "Nirvana"
)

$ErrorActionPreference = 'Stop'

# Seleciona o disco com mais espaço livre no runner (D:\ ou C:\)
$drives = Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Free -gt 0 } | Sort-Object Free -Descending
$bestDrive = $drives[0]
Write-Host "Unidade selecionada: $($bestDrive.Root) ($([math]::Round($bestDrive.Free / 1GB, 1)) GB livres)" -ForegroundColor Cyan

if ($bestDrive.Free -lt 28GB -and (Test-Path "C:\Android")) {
    Write-Host "Liberando espaço extra removendo SDK Android pré-instalado não utilizado..." -ForegroundColor Yellow
    cmd.exe /c "rmdir /s /q C:\Android" 2>$null
}

$outDir = Join-Path $bestDrive.Root "BudaRelease"
$workRoot = Join-Path $bestDrive.Root "BudaAutoBuild"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

$isoFile = Join-Path $outDir "BudaOS_10_${Edition}_Win10_x64.iso"

& "$PSScriptRoot\Download-And-Build-Windows-ISO.ps1" `
    -EditionProfile $Edition `
    -WorkRoot $workRoot `
    -OutputIso $isoFile `
    -CompressToESD $false `
    -SkipResetBase $true

$hash = (Get-FileHash -Path $isoFile -Algorithm SHA256).Hash
$sizeBytes = (Get-Item $isoFile).Length
$sizeGB = [math]::Round($sizeBytes / 1GB, 2)
Write-Host "[CI] ISO Bootável Pronta: $isoFile ($sizeGB GB) | SHA-256: $hash" -ForegroundColor Green

$relDir = Join-Path $outDir "gh-release"
New-Item -ItemType Directory -Path $relDir -Force | Out-Null
"$hash  BudaOS_10_${Edition}_Win10_x64.iso ($sizeGB GB)" | Set-Content -Path (Join-Path $relDir "SHA256SUMS.txt") -Encoding UTF8

# GitHub Releases limita cada arquivo individual a 2.0 GiB; divide em partes binárias exatas de 1.85 GB caso ultrapasse
$maxChunk = 1900MB
if ($sizeBytes -le $maxChunk) {
    Copy-Item -Path $isoFile -Destination $relDir -Force
} else {
    Write-Host "[CI] Dividindo ISO de $sizeGB GB em partes de 1.85 GB para download direto no GitHub Releases..." -ForegroundColor Yellow
    $inStream = [System.IO.File]::OpenRead($isoFile)
    $buf = New-Object byte[] (16MB)
    $partNum = 1
    try {
        while ($inStream.Position -lt $inStream.Length) {
            $partName = ("BudaOS_10_{0}_Win10_x64.iso.{1:D3}" -f $Edition, $partNum)
            $partPath = Join-Path $relDir $partName
            $outStream = [System.IO.File]::Create($partPath)
            $written = 0
            try {
                while ($written -lt $maxChunk -and $inStream.Position -lt $inStream.Length) {
                    $remChunk = $maxChunk - $written
                    $remFile  = $inStream.Length - $inStream.Position
                    $toRead   = [int][Math]::Min([long]$buf.Length, [Math]::Min([long]$remChunk, [long]$remFile))
                    $read     = $inStream.Read($buf, 0, $toRead)
                    if ($read -le 0) { break }
                    $outStream.Write($buf, 0, $read)
                    $written += $read
                }
            } finally {
                $outStream.Close()
            }
            Write-Host "  -> Gerada parte: $partName ($([math]::Round($written / 1MB, 1)) MB)"
            $partNum++
        }
    } finally {
        $inStream.Close()
    }

    $joinLines = @(
        "@echo off",
        "chcp 65001 >nul",
        "title Reconstruir ISO Unica Bootavel — BudaOS 10 ($Edition)",
        "echo Unindo partes em BudaOS_10_${Edition}_Win10_x64.iso (100%% identica ao SHA-256 oficial)...",
        "copy /b `"BudaOS_10_${Edition}_Win10_x64.iso.00*`" `"BudaOS_10_${Edition}_Win10_x64.iso`"",
        "echo.",
        "echo [PRONTO] BudaOS_10_${Edition}_Win10_x64.iso pronta para Rufus ou Ventoy!",
        "certutil -hashfile `"BudaOS_10_${Edition}_Win10_x64.iso`" SHA256",
        "pause"
    )
    ($joinLines -join "`r`n") | Set-Content -Path (Join-Path $relDir "JUNTAR-PARTES-EM-ISO-UNICA.cmd") -Encoding ASCII
}

if ($env:GITHUB_ENV) {
    "RELEASE_DIR=$relDir" | Out-File -FilePath $env:GITHUB_ENV -Append
    "SINGLE_ISO=$isoFile" | Out-File -FilePath $env:GITHUB_ENV -Append
    "EDITION_BUILT=$Edition" | Out-File -FilePath $env:GITHUB_ENV -Append
    "ISO_SHA256=$hash" | Out-File -FilePath $env:GITHUB_ENV -Append
    "ISO_SIZE_GB=$sizeGB" | Out-File -FilePath $env:GITHUB_ENV -Append
}
