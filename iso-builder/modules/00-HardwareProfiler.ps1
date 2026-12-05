<#
.SYNOPSIS
    Modulo 00 — Hardware Profiler (o "cerebro" decisorio do BudaOS)
.DESCRIPTION
    Detecta o hardware REAL da maquina e gera
    C:\BudaOS\config\hardware-profile.json, que controla os demais modulos
    para cada tweak ser aplicado apenas onde faz sentido (sem travar PCs
    antigos com ajuste feito para hardware novo):

      CPU  : fabricante, modelo, geracao (Intel Core gen / AMD Zen),
             nucleos/threads, SLAT e virtualizacao em firmware.
      GPU  : fabricante (VEN_10DE/1002/8086), arquitetura estimada pelo
             modelo, versao do driver, nivel Vulkan estimado
             (Current 1.3+ / Legacy 1.1-1.2 / None), integrada x dedicada
             e notebook hibrido (iGPU + dGPU).
      Sistema: chassi (notebook/desktop), RAM total.

    DECISOES gravadas no JSON (consumidas pelos Modulos 03/10/Deploy):
      1. security.vbsHvciEnabled = $false quando a CPU nao tem MBEC nativo
         estimado ou e anterior a Intel 8a geracao / AMD Zen 2 (nesse caso
         este modulo DESATIVA VBS/HVCI de fato e o Modulo 03 respeita e
         nao reativa — em CPU antiga, HVCI sem MBEC vira emulacao lenta e
         causa stutter; o restante da Fortaleza continua ligado).
      2. performance.msiMode.classes = apenas ["Display","Net"] quando ha
         GPU e/ou NIC PCI — nunca todos os dispositivos PCI.
      3. performance.gpuPreferenceForGames = $true apenas em notebook
         hibrido (garante dGPU nos jogos; em desktop so desperdicaria
         energia/geraria calor em launchers).
      4. recommendedOfflineTool: "DXVK atual" (Vulkan 1.3+), "DXVK-Legacy
         1.10.3" (Vulkan 1.1/1.2) ou "Magpie (FSR)" (sem Vulkan util),
         com o motivo — exibido no relatorio final do Deploy.
    Se a deteccao falhar, o perfil nasce CONSERVADOR (sem MSI forcado, sem
    GpuPreference em massa, VBS mantido apenas se SLAT existir) e nenhum
    outro modulo quebra: todos tratam JSON ausente como "padrao seguro".
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$configDir = Join-Path $BudaRoot "config"
$profilePath = Join-Path $configDir "hardware-profile.json"
New-Item -ItemType Directory -Path $configDir, (Join-Path $BudaRoot "Logs") -Force | Out-Null

Write-Host "`n[Modulo 00] Hardware Profiler — detectando CPU/GPU para decisoes corretas..." -ForegroundColor Cyan
$actions = @()

# ---------------- CPU ----------------
$cpuInfo = $null
$cpuGen = 0; $zenGen = 0; $cpuVendor = "Desconhecido"
try {
    $p = Get-CimInstance Win32_Processor -ErrorAction Stop | Select-Object -First 1
    $name = $p.Name.Trim()
    if ($name -match "Intel") {
        $cpuVendor = "Intel"
        if ($name -match "i[3579]-(\d{4,5})") {
            $model = $Matches[1]
            $cpuGen = if ($model.Length -ge 5) { [int]$model.Substring(0,2) } else { [int]$model.Substring(0,1) }
        } elseif ($name -match "(Pentium|Celeron|Atom)") { $cpuGen = 0 }
    } elseif ($name -match "AMD") {
        $cpuVendor = "AMD"
        if ($name -match "Ryzen\s*[3579]\s*(?:PRO\s*)?(\d{4})") {
            $series = [int]$Matches[1]
            $mobileSuffix = $name -match "\d{4}(U|H|HS|HX)\b"
            if ($series -ge 4000) { $zenGen = 2 }
            elseif ($series -ge 3000 -and -not $mobileSuffix) { $zenGen = 2 }
            elseif ($series -ge 3000) { $zenGen = 1 }   # Ryzen 3000U/H = Zen+
            elseif ($series -ge 2000) { $zenGen = 1 }
            else { $zenGen = 1 }
            if ($series -ge 5000) { $zenGen = 3 }
            if ($series -ge 7000) { $zenGen = 4 }
        }
    }
    $cpuInfo = [ordered]@{
        name = $name; vendor = $cpuVendor
        intelGeneration = $cpuGen; amdZenGeneration = $zenGen
        cores = $p.NumberOfCores; threads = $p.NumberOfLogicalProcessors
        slat = [bool]$p.SecondLevelAddressTranslationExtensions
        virtualizationFirmware = [bool]$p.VirtualizationFirmwareEnabled
        mbecNativeAssumed = (($cpuVendor -eq "Intel" -and $cpuGen -ge 8) -or ($cpuVendor -eq "AMD" -and $zenGen -ge 2))
    }
} catch { Write-Host "  [Aviso] CPU nao detectada: $($_.Exception.Message)" -ForegroundColor DarkYellow }

# ---------------- GPU(s) ----------------
function Get-GpuArch($name, $vendor) {
    $n = $name.ToLower()
    if ($vendor -eq "NVIDIA") {
        # Moveis antigos (notebooks pre-2016): Fermi NAO tem Vulkan; Kepler tem 1.1/1.2
        if ($n -match "810m|820m|825m|710m|720m") { return @("Fermi GF1xx (movel, sem Vulkan)", "None") }
        if ($n -match "730m|740m|750m|920m") { return @("Kepler GK (movel)", "Legacy") }
        if ($n -match "830m|840m|850m|860m|870m|880m|930m|940m|950m|960m|970m|980m") { return @("Maxwell GM (movel)", "Current") }
        if ($n -match "rtx 50|rtx 40") { return @("Ada/Blackwell", "Current") }
        if ($n -match "rtx 30") { return @("Ampere", "Current") }
        if ($n -match "rtx 20|gtx 16") { return @("Turing", "Current") }
        if ($n -match "gtx 10") { return @("Pascal", "Current") }
        if ($n -match "gtx 9") { return @("Maxwell", "Current") }
        if ($n -match "gtx [67]") { return @("Kepler", "Legacy") }
        return @("NVIDIA legado (pre-Kepler ou Quadro antigo)", "None")
    }
    if ($vendor -eq "AMD") {
        if ($n -match "rx [567]\d{3}|rx 9\d{3}") { return @("RDNA", "Current") }
        if ($n -match "rx 5\d{2}\b|rx vega|vega") { return @("GCN5/Vega", "Current") }
        if ($n -match "rx [45]\d{2}") { return @("GCN4 Polaris", "Current") }
        if ($n -match "hd [78]|r[79] |radeon r") { return @("GCN1-3", "Legacy") }
        return @("AMD pre-GCN", "None")
    }
    if ($vendor -eq "Intel") {
        if ($n -match "arc") { return @("Xe Alchemist", "Current") }
        if ($n -match "iris xe|iris plus") { return @("Gen11/12 Xe-LP", "Current") }
        if ($n -match "uhd graphics 6|hd graphics 6|iris") { return @("Gen9", "Legacy") }
        if ($n -match "hd graphics [45]") { return @("Gen7/8", "Legacy") }
        return @("Intel pre-Gen7", "None")
    }
    return @("Desconhecida", "None")
}

$gpus = @()
try {
    foreach ($v in (Get-CimInstance Win32_VideoController -ErrorAction Stop)) {
        if (-not $v.Name -or $v.Name -match "Microsoft Basic|Remote|Virtual|Parsec|IDD") { continue }
        $ven = "Desconhecido"
        if ($v.PNPDeviceID -match "VEN_10DE" -or $v.Name -match "NVIDIA|GeForce|Quadro") { $ven = "NVIDIA" }
        elseif ($v.PNPDeviceID -match "VEN_1002" -or $v.Name -match "AMD|Radeon") { $ven = "AMD" }
        elseif ($v.PNPDeviceID -match "VEN_8086" -or $v.Name -match "Intel") { $ven = "Intel" }
        $arch, $tier = Get-GpuArch $v.Name $ven
        $integrated = ($ven -eq "Intel") -or ($v.Name -match "Ryzen.*Graphics|Vega [0-9]+$|Radeon Graphics")
        $gpus += [ordered]@{
            name = $v.Name.Trim(); vendor = $ven; driverVersion = $v.DriverVersion
            architecture = $arch; vulkanTier = $tier; integrated = [bool]$integrated
        }
    }
} catch { Write-Host "  [Aviso] GPU nao detectada: $($_.Exception.Message)" -ForegroundColor DarkYellow }

# ---------------- Sistema / hibrido ----------------
$chassis = 3; $ramGB = 0
try {
    $chassis = (Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop | Select-Object -First 1).ChassisTypes[0]
    $ramGB = [math]::Round(((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB), 1)
} catch {}
$isNotebook = $chassis -in @(8, 9, 10, 11, 14, 30, 31, 32)
$hasBattery = $false
try { $hasBattery = [bool](Get-CimInstance Win32_Battery -ErrorAction Stop) } catch {}
if ($hasBattery) { $isNotebook = $true }
$hasIGpu = @($gpus | Where-Object { $_.integrated }).Count -gt 0
$hasDGpu = @($gpus | Where-Object { -not $_.integrated }).Count -gt 0
$hybrid = $isNotebook -and $hasIGpu -and $hasDGpu

# ---------------- DECISOES ----------------
# 1) VBS/HVCI: desligar se CPU antiga/sem MBEC nativo estimado ou sem SLAT
$vbsEnabled = $true; $vbsReason = "CPU moderna com MBEC/SLAT: HVCI sem penalidade relevante."
if (-not $cpuInfo) { $vbsEnabled = $false; $vbsReason = "CPU nao detectada: decisao conservadora, HVCI nao forcado." }
elseif (-not $cpuInfo.slat) { $vbsEnabled = $false; $vbsReason = "CPU sem SLAT: virtualizacao-based security inviavel/lenta." }
elseif ($cpuInfo.vendor -eq "Intel" -and $cpuInfo.intelGeneration -lt 8) { $vbsEnabled = $false; $vbsReason = "Intel anterior a 8a geracao (gen $($cpuInfo.intelGeneration)): HVCI via emulacao MBEC causa stutter — desligado por desempenho. Demais camadas da Fortaleza permanecem." }
elseif ($cpuInfo.vendor -eq "AMD" -and $cpuInfo.amdZenGeneration -lt 2 -and $cpuInfo.amdZenGeneration -gt 0) { $vbsEnabled = $false; $vbsReason = "AMD anterior ao Zen 2: HVCI sem MBEC nativo — desligado por desempenho. Demais camadas permanecem." }
elseif (-not $cpuInfo.mbecNativeAssumed) { $vbsEnabled = $false; $vbsReason = "MBEC nativo nao confirmado para esta CPU: HVCI desligado por precaucao de desempenho." }

if (-not $vbsEnabled) {
    try {
        New-Item -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Force -ErrorAction SilentlyContinue | Out-Null
        Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name EnableVirtualizationBasedSecurity -Type DWord -Value 0 -ErrorAction SilentlyContinue
        Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -Name Enabled -Type DWord -Value 0 -ErrorAction SilentlyContinue
        bcdedit /set hypervisorlaunchtype off 2>&1 | Out-Null
        $actions += "VBS/HVCI desativado (CPU antiga/sem MBEC): $vbsReason"
        Write-Host "  -> VBS/HVCI DESATIVADO para esta CPU (evita stutter). Fortaleza segue nas demais camadas." -ForegroundColor Yellow
    } catch {}
}

# 2) MSI Mode: somente GPU (Display) e placa de rede (Net) PCI presentes
$pciClasses = @()
try {
    $pciClasses = Get-PnpDevice -PresentOnly -ErrorAction Stop |
        Where-Object { $_.InstanceId -like "PCI\*" } | ForEach-Object { $_.Class } | Select-Object -Unique
} catch {}
$msiClasses = @()
if ("Display" -in $pciClasses) { $msiClasses += "Display" }
if ("Net" -in $pciClasses) { $msiClasses += "Net" }

# 3) GpuPreference em massa: apenas notebook hibrido
$gpuPref = $hybrid
$gpuPrefReason = if ($hybrid) { "Notebook hibrido (iGPU + dGPU): jogos forcados na GPU dedicada." } else { "Sem notebook hibrido: GpuPreference em massa nao aplicada (evita dGPU acordada em launchers/desktop)." }

# 4) Ferramenta offline recomendada: em hibrido, quem manda e a GPU DEDICADA
# (e nela que o jogo renderiza — ex.: GeForce 820M Fermi nao tem Vulkan,
# entao DXVK nao roda nela mesmo se a Intel integrada tiver Vulkan beta).
$bestTier = "None"
$tierSource = if ($hasDGpu) { @($gpus | Where-Object { -not $_.integrated }) } else { $gpus }
foreach ($g in $tierSource) {
    if ($g.vulkanTier -eq "Current") { $bestTier = "Current"; break }
    if ($g.vulkanTier -eq "Legacy") { $bestTier = "Legacy" }
}
$tool, $toolReason = switch ($bestTier) {
    "Current" { @("DXVK atual", "GPU com Vulkan 1.3+: DXVK atual entrega o melhor ganho em jogos DirectX 9/10/11.") }
    "Legacy"  { @("DXVK-Legacy 1.10.3", "GPU com Vulkan 1.1/1.2 (pre-2015): DXVK atual nao roda bem; o legado 1.10.3 e o correto.") }
    default   { @("Magpie (FSR)", "GPU sem Vulkan util: Magpie com FSR upscale de qualquer janela e o ganho real possivel.") }
}
$weakIGpuOnly = ($gpus.Count -gt 0 -and -not $hasDGpu)
if ($weakIGpuOnly -and $bestTier -ne "None") { $toolReason += " GPU apenas integrada: combine com Magpie (FSR) nos jogos mais pesados." }

$profile = [ordered]@{
    schemaVersion = "1.0"
    generatedAt = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    cpu = $cpuInfo
    gpus = $gpus
    system = [ordered]@{ chassisType = $chassis; isNotebook = [bool]$isNotebook; hasBattery = [bool]$hasBattery; hybridGraphics = [bool]$hybrid; ramGB = $ramGB }
    decisions = [ordered]@{
        "security.vbsHvciEnabled" = $vbsEnabled
        "security.vbsHvciReason" = $vbsReason
        "performance.msiModeEnabled" = ($msiClasses.Count -gt 0)
        "performance.msiModeClasses" = $msiClasses
        "performance.irqAffinityClasses" = $msiClasses
        "performance.usbPowerSavingOff" = (-not $hasBattery)
        "performance.usbPowerSavingReason" = $(if ($hasBattery) { "Notebook com bateria: economia USB MANTIDA (desligar drena a bateria e esquenta)." } else { "Desktop sem bateria: USB sem economia liberado (polling estavel)." })
        "performance.hagsEnabled" = ($bestTier -eq "Current")
        "performance.hagsReason" = $(if ($bestTier -eq "Current") { "GPU com Vulkan atual: HAGS suportado." } else { "GPU legada/sem Vulkan atual (ex.: Fermi/Kepler): HAGS causa stutter — desligado." })
        "performance.gpuPreferenceForGames" = [bool]$gpuPref
        "performance.gpuPreferenceReason" = $gpuPrefReason
        "recommendedOfflineTool" = $tool
        "recommendedOfflineToolReason" = $toolReason
    }
    actionsTaken = $actions
}
$profile | ConvertTo-Json -Depth 6 | Set-Content -Path $profilePath -Encoding UTF8

Write-Host "  [OK] Perfil salvo em $profilePath" -ForegroundColor Green
Write-Host "       CPU: $($cpuInfo.name) | GPUs: $(($gpus | ForEach-Object { $_.name }) -join ' + ')" -ForegroundColor DarkGray
Write-Host "       VBS/HVCI: $vbsEnabled | MSI em: $($msiClasses -join ',') | GpuPref jogos: $gpuPref | Ferramenta: $tool" -ForegroundColor DarkGray
