<#
.SYNOPSIS
    Test-BudaProfiler.ps1 — SIMULACAO SEGURA (DRY-RUN) do BudaOS
.DESCRIPTION
    SOMENTE LEITURA: nao altera Registro, servicos, arquivos do sistema,
    energia, rede nem qualquer configuracao. Reproduz EXATAMENTE a mesma
    logica de deteccao/decisao do Modulo 00 (Hardware Profiler) do BudaOS
    e mostra o que o Playbook FARIA nesta maquina — sem fazer.

    Ao final, salva o relatorio em Area de Trabalho\simulacao-hardware.txt
    (unico arquivo escrito, a seu pedido).

    Como executar: botao direito > Executar com o PowerShell, ou:
      powershell -ExecutionPolicy Bypass -File .\Test-BudaProfiler.ps1
#>

$ErrorActionPreference = 'Continue'
$Report = @()
function Say([string]$text, [string]$color = "Gray") {
    Write-Host $text -ForegroundColor $color
    $script:Report += $text
}

Say "==============================================================" "Cyan"
Say "  BUDAOS — SIMULACAO SEGURA (DRY-RUN) — NADA SERA ALTERADO" "Cyan"
Say "==============================================================" "Cyan"

# ---------------- CPU (mesma logica do Modulo 00) ----------------
$cpuName = "nao detectada"; $cpuVendor = "Desconhecido"; $cpuGen = 0; $zenGen = 0
$cores = 0; $threads = 0; $slat = $false
try {
    $p = Get-CimInstance Win32_Processor | Select-Object -First 1
    $cpuName = $p.Name.Trim(); $cores = $p.NumberOfCores; $threads = $p.NumberOfLogicalProcessors
    $slat = [bool]$p.SecondLevelAddressTranslationExtensions
    if ($cpuName -match "Intel") {
        $cpuVendor = "Intel"
        if ($cpuName -match "i[3579]-(\d{4,5})") {
            $m = $Matches[1]
            $cpuGen = if ($m.Length -ge 5) { [int]$m.Substring(0,2) } else { [int]$m.Substring(0,1) }
        }
    } elseif ($cpuName -match "AMD") {
        $cpuVendor = "AMD"
        if ($cpuName -match "Ryzen\s*[3579]\s*(?:PRO\s*)?(\d{4})") {
            $s = [int]$Matches[1]; $mob = $cpuName -match "\d{4}(U|H|HS|HX)\b"
            $zenGen = 1
            if ($s -ge 4000) { $zenGen = 2 } elseif ($s -ge 3000 -and -not $mob) { $zenGen = 2 }
            if ($s -ge 5000) { $zenGen = 3 }; if ($s -ge 7000) { $zenGen = 4 }
        }
    }
} catch {}

# ---------------- GPU(s) (mesma tabela do Modulo 00) ----------------
function Get-GpuArch($name, $vendor) {
    $n = $name.ToLower()
    if ($vendor -eq "NVIDIA") {
        if ($n -match "810m|820m|825m|710m|720m") { return @("Fermi GF1xx (movel, sem Vulkan)", "None") }
        if ($n -match "730m|740m|750m|920m") { return @("Kepler GK (movel)", "Legacy") }
        if ($n -match "830m|840m|850m|860m|870m|880m|930m|940m|950m|960m|970m|980m") { return @("Maxwell GM (movel)", "Current") }
        if ($n -match "rtx 50|rtx 40") { return @("Ada/Blackwell", "Current") }
        if ($n -match "rtx 30") { return @("Ampere", "Current") }
        if ($n -match "rtx 20|gtx 16") { return @("Turing", "Current") }
        if ($n -match "gtx 10") { return @("Pascal", "Current") }
        if ($n -match "gtx 9") { return @("Maxwell", "Current") }
        if ($n -match "gtx [67]") { return @("Kepler", "Legacy") }
        return @("NVIDIA legado (sem Vulkan util)", "None")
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
    foreach ($v in (Get-CimInstance Win32_VideoController)) {
        if (-not $v.Name -or $v.Name -match "Microsoft Basic|Remote|Virtual|Parsec|IDD") { continue }
        $ven = "Desconhecido"
        if ($v.PNPDeviceID -match "VEN_10DE" -or $v.Name -match "NVIDIA|GeForce|Quadro") { $ven = "NVIDIA" }
        elseif ($v.PNPDeviceID -match "VEN_1002" -or $v.Name -match "AMD|Radeon") { $ven = "AMD" }
        elseif ($v.PNPDeviceID -match "VEN_8086" -or $v.Name -match "Intel") { $ven = "Intel" }
        $arch, $tier = Get-GpuArch $v.Name $ven
        $integrated = ($ven -eq "Intel") -or ($v.Name -match "Radeon Graphics")
        $gpus += [pscustomobject]@{ Name=$v.Name.Trim(); Vendor=$ven; Driver=$v.DriverVersion; Arch=$arch; Tier=$tier; Integrated=[bool]$integrated }
    }
} catch {}

# ---------------- Sistema ----------------
$chassis = 3; $ramGB = 0; $hasBattery = $false
try {
    $chassis = (Get-CimInstance Win32_SystemEnclosure | Select-Object -First 1).ChassisTypes[0]
    $ramGB = [math]::Round(((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB), 1)
    $hasBattery = [bool](Get-CimInstance Win32_Battery)
} catch {}
$isNotebook = ($chassis -in @(8,9,10,11,14,30,31,32)) -or $hasBattery
$hybrid = $isNotebook -and (@($gpus | Where-Object { $_.Integrated }).Count -gt 0) -and (@($gpus | Where-Object { -not $_.Integrated }).Count -gt 0)

# ---------------- DECISOES (identicas ao Modulo 00 + gates v3.7) ----------------
$vbsBlocked = $false; $vbsReason = "CPU moderna com MBEC/SLAT: VBS/HVCI ligado sem custo relevante."
if ($cpuVendor -eq "Intel" -and $cpuGen -lt 8) { $vbsBlocked = $true; $vbsReason = "Intel geracao $cpuGen (< 8): HVCI por emulacao MBEC = stutter. SERIA DESATIVADO (resto da Fortaleza continua)." }
elseif ($cpuVendor -eq "AMD" -and $zenGen -ge 1 -and $zenGen -lt 2) { $vbsBlocked = $true; $vbsReason = "AMD pre-Zen 2: HVCI sem MBEC nativo. SERIA DESATIVADO." }
elseif (-not $slat) { $vbsBlocked = $true; $vbsReason = "Sem SLAT detectado: VBS/HVCI nao forcado." }

$bestTier = "None"
$tierSource = if (@($gpus | Where-Object { -not $_.Integrated }).Count -gt 0) { @($gpus | Where-Object { -not $_.Integrated }) } else { $gpus }
foreach ($g in $tierSource) { if ($g.Tier -eq "Current") { $bestTier = "Current"; break }; if ($g.Tier -eq "Legacy") { $bestTier = "Legacy" } }
$tool = switch ($bestTier) { "Current" { "DXVK atual" } "Legacy" { "DXVK-Legacy 1.10.3" } default { "Magpie (FSR)" } }

$aplicar = @(
    "Debloat de bloatware/telemetria (Modulos 01/03)",
    "Timer de kernel 0.500 ms + Motor Nirvana (Modulo 02)",
    "Fortaleza BudaShield (Defender fortalecido, sem remover nada de seguranca)"
)
$bloqueados = @()
if ($vbsBlocked) { $bloqueados += "VBS/HVCI (bloqueado p/ esta CPU — evita travamento/stutter)" } else { $aplicar += "VBS/HVCI (CPU suporta MBEC)" }
$aplicar += "MSI Mode SOMENTE em GPU (Display) + placa de rede (Net), com backup"
$bloqueados += "MSI Mode nos demais dispositivos PCI (nunca em todos — regra rigida)"
if ($hybrid) { $aplicar += "GpuPreference=2 automatico nos jogos (notebook hibrido: forca a GPU dedicada)" } else { $bloqueados += "GpuPreference em massa (sem notebook hibrido — nao se acorda dGPU a toa)" }
if ($hasBattery) { $bloqueados += "USB sem economia de energia (notebook com bateria: economia MANTIDA p/ nao drenar)" } else { $aplicar += "USB sem economia (desktop: polling 1000Hz+ estavel)" }
$bloqueados += "Firewall whitelist estrita (so existe na edicao FortressMax — fora dela, evitada)"
$bloqueados += "AppLocker/CFA bloqueando (rodam em modo AUDITORIA: registram, nao bloqueiam saves/apps)"
$bloqueados += "GameDVR/Game Bar desligado (preservado: Win+G funciona)"
$bloqueados += "Impressora/Bluetooth/Busca desligados (automaticos/sob demanda — preservados)"

# ---------------- RELATORIO ----------------
Say ""
Say "[HARDWARE DETECTADO]" "White"
Say "  CPU ............: $cpuName"
Say "  Fabricante .....: $cpuVendor | Geracao: $(if ($cpuVendor -eq 'Intel') { "$cpuGen`a" } elseif ($cpuVendor -eq 'AMD') { "Zen $zenGen" } else { 'n/d' }) | Nucleos: $cores | Threads: $threads | SLAT: $slat"
foreach ($g in $gpus) {
    Say "  GPU $(if ($g.Integrated) { 'integrada' } else { 'DEDICADA ' }): $($g.Name)"
    Say "      Fabricante: $($g.Vendor) | Driver: $($g.Driver) | Arquitetura: $($g.Arch) | Vulkan: $($g.Tier)"
}
Say "  Notebook .......: $isNotebook | Bateria presente: $hasBattery | Hibrido (iGPU+dGPU): $hybrid"
Say "  RAM ............: $ramGB GB"
Say ""
Say "[PERFIL ESCOLHIDO PELO ALGORITMO]" "White"
Say "  Tweaks ATIVOS nesta maquina ...: $($aplicar.Count) grupos"
Say "  Tweaks BLOQUEADOS p/ protecao .: $($bloqueados.Count) grupos"
Say "  (o numero '5000+' do relatorio final sao verificacoes 1:1 lidas na"
Say "   maquina real durante a execucao — aqui listamos as decisoes)"
Say ""
Say "[SERIA APLICADO]" "Green"
$aplicar | ForEach-Object { Say "   [+] $_" "Green" }
Say ""
Say "[BLOQUEADO AUTOMATICAMENTE PARA O SEU HARDWARE]" "Yellow"
$bloqueados | ForEach-Object { Say "   [x] $_" "Yellow" }
Say ""
Say "  VBS/HVCI -> $vbsReason" "Yellow"
Say ""
Say "[FERRAMENTA GRAFICA RECOMENDADA DO PACOTE OFFLINE]" "White"
Say "  >>> $tool <<<" "Cyan"
Say "  Motivo: sua melhor GPU esta no nivel Vulkan '$bestTier'." "Cyan"
if ($bestTier -eq "None") { Say "  Sem Vulkan util (ex.: GeForce 820M Fermi): DXVK nao roda — o ganho real e Magpie com FSR (upscale de qualquer jogo em janela)." "Cyan" }
Say ""
Say "==============================================================" "Cyan"
Say "  FIM DA SIMULACAO — nenhum item acima foi executado." "Cyan"
Say "  Para aplicar de verdade, use o Playbook no AME Wizard." "Cyan"
Say "==============================================================" "Cyan"

$desktop = [Environment]::GetFolderPath("Desktop")
$outFile = Join-Path $desktop "simulacao-hardware.txt"
$Report | Set-Content -Path $outFile -Encoding UTF8
Write-Host "`nRelatorio salvo em: $outFile" -ForegroundColor Magenta
