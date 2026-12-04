<#
.SYNOPSIS
    Construtor Mestre de ISO — BudaOS 10 Suite v2.0 + BudaShield Zero-Trust Fortress
.DESCRIPTION
    Baixa/recebe uma ISO oficial do Windows 10 (22H2 ou IoT/Enterprise LTSC x64), extrai a mídia,
    injeta todos os módulos do BudaOS, os 5 Wallpapers Oficiais, os 3 binários C# pré-compilados
    (BudaTimerService.exe, BudaMemCleaner.exe, BudaLatencyProbe.exe), políticas Zero-Trust BudaShield
    e gera a ISO completa bootável (UEFI + Legacy BIOS) pronta para Rufus / Ventoy!
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "Caminho da ISO oficial do Windows 10 22H2 ou LTSC x64")]
    [ValidateScript({ Test-Path $_ })]
    [string]$SourceIso,

    [Parameter(Mandatory = $false)]
    [int]$ImageIndex = 0,

    [Parameter(Mandatory = $false)]
    [string]$WorkDir = "C:\BudaOS_Build_Workspace",

    [Parameter(Mandatory = $false)]
    [string]$OutputIso = "$PSScriptRoot\..\BudaOS_10_Nirvana_Win10_x64.iso",

    [Parameter(Mandatory = $false)]
    [ValidateSet("Nano", "Lite", "Nirvana", "FortressMax")]
    [string]$EditionProfile = "Nirvana",

    [Parameter(Mandatory = $false)]
    [bool]$KeepStoreAndXbox = $true,

    [Parameter(Mandatory = $false)]
    [bool]$CompressToESD = $false,

    [Parameter(Mandatory = $false)]
    [bool]$SkipResetBase = $false
)

$ErrorActionPreference = 'Stop'

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    throw "Execute o PowerShell como ADMINISTRADOR para montar imagens WIM via DISM."
}

$ExtractDir = Join-Path $WorkDir "ISO_Extract"
$MountDir   = Join-Path $WorkDir "WIM_Mount"

Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host "  CONSTRUTOR DE ISO — BUDA OS 10 ($EditionProfile) + WINDOWS 10         " -ForegroundColor Cyan
Write-Host "========================================================================" -ForegroundColor Cyan

if (Test-Path $WorkDir) {
    Dismount-WindowsImage -Path $MountDir -Discard -ErrorAction SilentlyContinue | Out-Null
    Remove-Item -Path $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path $ExtractDir -Force | Out-Null
New-Item -ItemType Directory -Path $MountDir -Force | Out-Null

# 1. Extrair ISO Oficial do Windows 10 (usa 7z se disponível para máxima velocidade/compatibilidade em CI, ou Mount-DiskImage)
$resolvedIso = (Resolve-Path $SourceIso).Path
$sevenZip = @("7z.exe", "$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") |
    Where-Object { Get-Command $_ -ErrorAction SilentlyContinue } | Select-Object -First 1

if ($sevenZip) {
    Write-Host "[1/9] Extraindo ISO base via 7-Zip ($resolvedIso)..." -ForegroundColor Yellow
    & $sevenZip x "$resolvedIso" "-o$ExtractDir" -y | Out-Null
} else {
    Write-Host "[1/9] Montando ISO base via Mount-DiskImage ($resolvedIso)..." -ForegroundColor Yellow
    $mountResult = Mount-DiskImage -ImagePath $resolvedIso -PassThru
    $driveLetter = ($mountResult | Get-Volume).DriveLetter
    if (-not $driveLetter) {
        Dismount-DiskImage -ImagePath $resolvedIso -ErrorAction SilentlyContinue | Out-Null
        throw "Falha ao obter letra da unidade ISO."
    }
    try {
        Copy-Item -Path "${driveLetter}:\*" -Destination $ExtractDir -Recurse -Force
    } finally {
        Dismount-DiskImage -ImagePath $resolvedIso | Out-Null
    }
}

Get-ChildItem -Path $ExtractDir -Recurse -Force | ForEach-Object {
    if ($_.Attributes -band [IO.FileAttributes]::ReadOnly) {
        $_.Attributes = $_.Attributes -bxor [IO.FileAttributes]::ReadOnly
    }
}

# 2. Localizar install.wim ou converter install.esd -> install.wim + Seleção Inteligente de Edição (Pro / LTSC)
$wimPath = Join-Path $ExtractDir "sources\install.wim"
$esdPath = Join-Path $ExtractDir "sources\install.esd"
$srcImg  = if (Test-Path $wimPath) { $wimPath } elseif (Test-Path $esdPath) { $esdPath } else { throw "install.wim/esd não encontrado!" }

$allImages = Get-WindowsImage -ImagePath $srcImg
Write-Host "[2/9] Edições encontradas na ISO da Microsoft:" -ForegroundColor Cyan
foreach ($im in $allImages) {
    Write-Host "      [$($im.ImageIndex)] $($im.ImageName)" -ForegroundColor Gray
}

if ($ImageIndex -le 0) {
    $preferred = $allImages | Where-Object { $_.ImageName -match "IoT Enterprise LTSC|Enterprise LTSC|Pro$" -and $_.ImageName -notmatch "N$" } | Select-Object -Last 1
    $ImageIndex = if ($preferred) { $preferred.ImageIndex } else { 1 }
}

# TRAVA DE SEGURANCA DE ARQUITETURA: o BudaOS e somente x64.
# (Uma ISO x86 da Microsoft ja foi selecionada por engano no passado — nunca mais.)
$imgInfo = $allImages | Where-Object ImageIndex -eq $ImageIndex
$archText = "$($imgInfo.Architecture)"
if ($archText -and $archText -notmatch 'x64|AMD64|9') {
    throw "Arquitetura incompativel detectada ('$archText'). O BudaOS exige ISO Windows x64 — abortando."
}
if (-not (Test-Path (Join-Path $ExtractDir "efi\boot\bootx64.efi"))) {
    throw "Arquivo efi\boot\bootx64.efi ausente na midia extraida — esta ISO nao e x64. Abortando."
}
Write-Host "      [OK] Arquitetura x64 confirmada (bootx64.efi presente)." -ForegroundColor Green
Write-Host "      -> Selecionado Índice $ImageIndex : $(($allImages | Where-Object ImageIndex -eq $ImageIndex).ImageName)" -ForegroundColor Green

# Libera ~5 GB no runner apagando a ISO fonte ja extraida (otimizacao critica de disco em CI)
Remove-Item -Path $resolvedIso -Force -ErrorAction SilentlyContinue

$mountIndex = $ImageIndex
if (Test-Path $esdPath) {
    # ESD nao e montavel diretamente: exporta somente o indice escolhido para WIM
    $singleWim = Join-Path $WorkDir "install_single.wim"
    Write-Host "[3/9] Convertendo indice $ImageIndex de ESD para WIM limpo..." -ForegroundColor Yellow
    Export-WindowsImage -SourceImagePath $srcImg -SourceIndex $ImageIndex -DestinationImagePath $singleWim -CompressionType max
    Remove-Item -Path $esdPath -Force
    Move-Item -Path $singleWim -Destination $wimPath -Force
    $mountIndex = 1
} else {
    Write-Host "[3/9] WIM detectado: montando indice $ImageIndex diretamente (sem copia duplicada, economia de ~5 GB)..." -ForegroundColor Yellow
}

# 3. Montar install.wim/esd via DISM
Write-Host "[4/9] Montando imagem (indice $mountIndex) em $MountDir..." -ForegroundColor Yellow
Mount-WindowsImage -ImagePath $wimPath -Index $mountIndex -Path $MountDir

try {
    # 4. Aplicar Módulos Offline BudaOS + 5 Wallpapers Oficiais
    & "$PSScriptRoot\modules\01-Debloat-Offline.ps1" -MountPath $MountDir -KeepStoreAndXbox $KeepStoreAndXbox
    & "$PSScriptRoot\modules\02-Performance-Nirvana.ps1" -MountPath $MountDir
    & "$PSScriptRoot\modules\03-BudaShield-Fortress.ps1" -MountPath $MountDir
    & "$PSScriptRoot\modules\08-Wallpapers-Theme.ps1" -MountPath $MountDir -EditionProfile $EditionProfile

    # 5. Injetar Estrutura Completa C:\BudaOS + Pré-Compilar os 3 Binários Nativos C#
    Write-Host "`n[5/9] Injetando suíte BudaOS, 5 Wallpapers e compilando binários C# nativos..." -ForegroundColor Yellow
    $imgBudaDir = Join-Path $MountDir "BudaOS"
    foreach ($sub in @("PostInstall", "Bin", "modules", "native", "security", "reverts", "config", "profiles", "wallpapers")) {
        New-Item -ItemType Directory -Path (Join-Path $imgBudaDir $sub) -Force | Out-Null
    }

    Copy-Item -Path "$PSScriptRoot\modules\*" -Destination (Join-Path $imgBudaDir "modules") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\modules\04-PostInstall-Finalizer.ps1" -Destination (Join-Path $imgBudaDir "PostInstall\04-PostInstall-Finalizer.ps1") -Force
    Copy-Item -Path "$PSScriptRoot\native\*" -Destination (Join-Path $imgBudaDir "native") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\security\*" -Destination (Join-Path $imgBudaDir "security") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\reverts\*" -Destination (Join-Path $imgBudaDir "reverts") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\config\*" -Destination (Join-Path $imgBudaDir "config") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\profiles\*" -Destination (Join-Path $imgBudaDir "profiles") -Recurse -Force
    Copy-Item -Path "$PSScriptRoot\wallpapers\*" -Destination (Join-Path $imgBudaDir "wallpapers") -Recurse -Force

    $csc = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    if (Test-Path $csc) {
        & $csc /target:exe /optimize+ /out:"$(Join-Path $imgBudaDir 'Bin\BudaTimerService.exe')" "$PSScriptRoot\native\BudaTimerService.cs" | Out-Null
        & $csc /target:exe /optimize+ /out:"$(Join-Path $imgBudaDir 'Bin\BudaMemCleaner.exe')" "$PSScriptRoot\native\BudaMemCleaner.cs" | Out-Null
        & $csc /target:exe /optimize+ /out:"$(Join-Path $imgBudaDir 'Bin\BudaLatencyProbe.exe')" "$PSScriptRoot\native\BudaLatencyProbe.cs" | Out-Null
    }

    if (-not $SkipResetBase) {
        Write-Host "[6/9] Limpando componentes WinSxS (/StartComponentCleanup)..." -ForegroundColor Yellow
        DISM.exe /Image:"$MountDir" /Cleanup-Image /StartComponentCleanup | Out-Null
    }

    Write-Host "[7/9] Salvando e desmontando install.wim customizado..." -ForegroundColor Yellow
    Dismount-WindowsImage -Path $MountDir -Save
} catch {
    Write-Host "[ERRO] Falha durante customização. Descartando montagem com segurança..." -ForegroundColor Red
    Dismount-WindowsImage -Path $MountDir -Discard -ErrorAction SilentlyContinue
    throw $_
}

# 6. Otimizar tamanho do WIM (Re-exporta para eliminar espaço morto deixado pelos pacotes removidos!)
Write-Host "[8/9] Re-empacotando imagem final otimizada..." -ForegroundColor Yellow
if ($CompressToESD) {
    DISM.exe /Export-Image /SourceImageFile:"$wimPath" /SourceIndex:$mountIndex /DestinationImageFile:"$esdPath" /Compress:recovery
    if (Test-Path $esdPath) { Remove-Item -Path $wimPath -Force }
} else {
    # Exporta somente o indice customizado (descarta as demais edicoes e o espaco morto)
    $cleanWim = Join-Path $WorkDir "install_clean.wim"
    Export-WindowsImage -SourceImagePath $wimPath -SourceIndex $mountIndex -DestinationImagePath $cleanWim -CompressionType max
    Move-Item -Path $cleanWim -Destination $wimPath -Force
}

# Injeta autounattend.xml configurado para a Edição escolhida + pasta $OEM$ extra de garantia
$autoXml = Get-Content -Path "$PSScriptRoot\config\autounattend.xml" -Raw
$autoXml = $autoXml -replace '04-PostInstall-Finalizer\.ps1"', "04-PostInstall-Finalizer.ps1`" -EditionProfile $EditionProfile"
$autoXml | Set-Content -Path (Join-Path $ExtractDir "autounattend.xml") -Encoding UTF8

# Remove arquivos EI.CFG bloqueadores ou cria ei.cfg flexível para nunca pedir chave na tela inicial
$eiCfg = "[Channel]`r`n_Default`r`n[VL]`r`n0`r`n"
$eiCfg | Set-Content -Path (Join-Path $ExtractDir "sources\ei.cfg") -Encoding ASCII

# 7. Gerar ISO Bootável Dual-Boot (BIOS etfsboot.com + UEFI efisys.bin)
Write-Host "[9/9] Gerando arquivo ISO bootável (UEFI + Legacy BIOS)..." -ForegroundColor Yellow
$oscdimgCandidates = @(
    "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe",
    "${env:ProgramFiles}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe",
    "C:\ProgramData\chocolatey\lib\windows-adk-oscdimg\tools\oscdimg.exe",
    (Join-Path $PSScriptRoot "tools\oscdimg.exe")
)
$oscdimg = $oscdimgCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $oscdimg) {
    $cmdOsc = Get-Command oscdimg.exe -ErrorAction SilentlyContinue
    if ($cmdOsc) { $oscdimg = $cmdOsc.Source }
}

$outParent = Split-Path -Parent $OutputIso
if ($outParent -and -not (Test-Path $outParent)) {
    New-Item -ItemType Directory -Path $outParent -Force | Out-Null
}

if ($oscdimg) {
    $biosBoot = Join-Path $ExtractDir "boot\etfsboot.com"
    $uefiBoot = Join-Path $ExtractDir "efi\microsoft\boot\efisys.bin"
    # Sem aspas internas: o PowerShell ja protege o argumento ao chamar o exe nativo,
    # e aspas duplicadas fazem o oscdimg falhar com Error 123 (sintaxe de arquivo).
    $bootData = "2#p0,e,b$biosBoot#pEF,e,b$uefiBoot"
    & $oscdimg -m -o -u2 -udfver102 -l"BUDAOS_10_$($EditionProfile.ToUpper())" -bootdata:$bootData "$ExtractDir" "$OutputIso"
    if (-not (Test-Path $OutputIso)) {
        throw "oscdimg falhou ao criar $OutputIso"
    }
    $isoSizeMB = [math]::Round((Get-Item $OutputIso).Length / 1MB, 1)
    Write-Host "`n[SUCESSO] ISO completa do Windows 10 + BudaOS criada: $OutputIso ($isoSizeMB MB)" -ForegroundColor Green
} else {
    throw "oscdimg.exe não encontrado!"
}
