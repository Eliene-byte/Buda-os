<#
.SYNOPSIS
    AmeSimulator — simulador do carregamento de Playbooks do AME Wizard.
.DESCRIPTION
    Reproduz, etapa por etapa, o que o AME Wizard faz ao abrir um .apbx:
      1. Extrai o 7z com a senha padrao "malte" (7z.exe oficial).
      2. Confere playbook.conf + playbook.png na raiz.
      3. Faz o parse do playbook.conf com o parser XML real do .NET,
         em modo estrito (DTD proibido), como o AME faz.
      4. Valida o ICONE com System.Drawing (o AME decodifica a imagem).
      5. Valida o ESQUEMA das paginas contra o conjunto comprovado de
         playbooks que o AME aceita (ReviOS + Chamber): elementos e
         atributos desconhecidos sao apontados um a um.
      6. Confere regras semanticas: RadioPage com IsRequired +
         DefaultOption apontando para uma opcao existente; toda opcao
         tem Text + Name; nomes de opcao unicos.
      7. Lista os arquivos Configuration/*.yml e confere os caminhos
         !task e as opcoes option: referenciadas.
    Uso:  powershell -ExecutionPolicy Bypass -File AmeSimulator.ps1 -Apbx .\arquivo.apbx
    Saida: relatorio no terminal; codigo de saida 0 = tudo certo.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Apbx
)

$ErrorActionPreference = 'Continue'
$script:Fail = 0
$script:Warn = 0
function Ok([string]$m)   { Write-Host "  [OK]   $m" -ForegroundColor Green }
function Bad([string]$m)  { Write-Host "  [ERRO] $m" -ForegroundColor Red; $script:Fail++ }
function Warn([string]$m) { Write-Host "  [AVISO] $m" -ForegroundColor DarkYellow; $script:Warn++ }

Write-Host "=== AmeSimulator: $Apbx ===" -ForegroundColor Cyan
if (-not (Test-Path $Apbx)) { Bad "Arquivo nao encontrado"; exit 1 }

# --- 1. Extracao -------------------------------------------------------------
$seven = @("C:\Program Files\7-Zip\7z.exe", "C:\Program Files (x86)\7-Zip\7z.exe") |
    Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $seven) { $seven = (Get-Command 7z.exe -ErrorAction SilentlyContinue).Source }
if (-not $seven) { Bad "7z.exe nao encontrado (instale o 7-Zip)"; exit 1 }
$dir = Join-Path $env:TEMP ("amesim-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $dir -Force | Out-Null
& $seven x -y -p"malte" "-o$dir" $Apbx | Out-Null
if ($LASTEXITCODE -ne 0) { Bad "7z nao conseguiu extrair (senha/formato)"; exit 1 }
Ok "Extraido com 7z.exe oficial (senha malte)"

# --- 2. Raiz -----------------------------------------------------------------
$confPath = Join-Path $dir "playbook.conf"
$pngPath = Join-Path $dir "playbook.png"
if (Test-Path $confPath) { Ok "playbook.conf na raiz" } else { Bad "playbook.conf AUSENTE na raiz" }
if (Test-Path $pngPath) { Ok "playbook.png na raiz" } else { Bad "playbook.png AUSENTE na raiz" }
$rootFiles = Get-ChildItem $dir -File | ForEach-Object { $_.Name }
$extra = $rootFiles | Where-Object { $_ -notin @("playbook.conf", "playbook.png") }
if ($extra) { Warn "Arquivos extras na raiz: $($extra -join ', ')" }

# --- 3. XML estrito (.NET) ----------------------------------------------------
$xml = $null
try {
    $settings = New-Object System.Xml.XmlReaderSettings
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null
    $reader = [System.Xml.XmlReader]::Create($confPath, $settings)
    $doc = New-Object System.Xml.XmlDocument
    $doc.Load($reader)
    $reader.Close()
    $xml = [xml]$doc.OuterXml
    Ok "Parser XML .NET (estrito): documento bem-formado"
} catch {
    Bad "Parser XML .NET: $($_.Exception.Message)"
    exit 1
}

# --- 4. Icone ------------------------------------------------------------------
try {
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile($pngPath)
    Ok "Icone decodificado: $($img.Width)x$($img.Height), formato $($img.RawFormat)"
    if ($img.Width -lt 64 -or $img.Height -lt 64) { Warn "Icone muito pequeno (AME pode rejeitar)" }
    $img.Dispose()
} catch { Bad "Icone NAO decodifica como imagem: $($_.Exception.Message)" }

# --- 5/6. Esquema das paginas (conjunto comprovado ReviOS+Chamber) -------------
$allowedRoot = @("Name","Username","UniqueId","ShortDescription","Title","Description","Details","Version","ProgressText","EstimatedMinutes","UpgradableFrom","SupportedBuilds","Requirements","Git","Website","DonateLink","SupportsISO","UseKernelDriver","ProductCode","ISO","OOBE","Software","FeaturePages")
foreach ($el in $xml.Playbook.ChildNodes) {
    if ($el.NodeType -eq 'Element' -and $el.Name -notin $allowedRoot) { Warn "Elemento raiz fora do conjunto comprovado: <$($el.Name)>" }
}

# Ordem da raiz: o AME Beta usa parser sequencial rigido — a ordem comprovada e a do Atlas 0.4.1.
# (Descoberto na bisseccao A-AA: nossa raiz em outra ordem era rejeitada com "erro de XML".)
$canon = @("Name","Username","Title","ShortDescription","Description","Details","ProgressText","Version","SupportedBuilds","Requirements","UniqueId","InstallGuide","Overhaul","UseKernelDriver","AllowUnsupportedUpgrades","ProductCode","EstimatedMinutes","Git","Website","DonateLink","FeaturePages")
$lastIdx = -1; $orderBad = $false
foreach ($el in $xml.Playbook.ChildNodes) {
    if ($el.NodeType -ne 'Element') { continue }
    $idx = [array]::IndexOf($canon, $el.Name)
    if ($idx -lt 0) { continue }
    if ($idx -lt $lastIdx) { $orderBad = $true; Bad "Ordem da raiz fora do molde Atlas: <$($el.Name)> aparece tarde demais" }
    $lastIdx = [Math]::Max($lastIdx, $idx)
}
if (-not $orderBad) { Ok "Ordem da raiz no molde Atlas (parser sequencial do AME)" }

# Regra real do AME Beta: <Name> longo demais e rejeitado ("playbook name is too long").
# "BudaOS 10 Nirvana" (17) falhou; AtlasOS (7) passa. Limite adotado: 16.
$pbName = $xml.Playbook.Name
if ($pbName -and $pbName.Length -gt 16) { Bad "<Name> com $($pbName.Length) caracteres (AME Beta: max. 16; erro 'playbook name is too long')" }
$allowedPage = @("RadioPage","CheckboxPage","RadioImagePage","InfoPage")

# Regra real do AME Beta (mensagem oficial): RadioPage com TopLine E BottomLine = max. 2 opcoes.
foreach ($pg in $xml.Playbook.FeaturePages.ChildNodes) {
    if ($pg.NodeType -ne 'Element') { continue }
    $hasTop = $null -ne $pg.SelectSingleNode('TopLine')
    $hasBot = $null -ne $pg.SelectSingleNode('BottomLine')
    $opts = $pg.SelectSingleNode('Options')
    $n = if ($opts) { @($opts.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count } else { 0 }
    if ($pg.LocalName -like 'Radio*' -and $hasTop -and $hasBot -and $n -gt 2) {
        Bad "RadioPage com TopLine e BottomLine tem $n opcoes (AME Beta exige no maximo 2)"
    }
}
$allowedPageAttr = @("IsRequired","DefaultOption","Description","DependsOn","CheckDefaultBrowser")
$allowedOpt = @("RadioOption","CheckboxOption","RadioImageOption")
$seenNames = @{}
$pages = $xml.Playbook.FeaturePages
if (-not $pages) { Bad "<FeaturePages> ausente" }
else {
    foreach ($page in $pages.ChildNodes) {
        if ($page.NodeType -ne 'Element') { continue }
        if ($page.Name -notin $allowedPage) { Bad "Pagina desconhecida: <$($page.Name)>"; continue }
        foreach ($attr in $page.Attributes) {
            if ($attr.Name -notin $allowedPageAttr) { Warn "$($page.Name): atributo fora do conjunto comprovado: $($attr.Name)" }
        }
        $optNames = @()
        if ($page.Options) {
            foreach ($opt in $page.Options.ChildNodes) {
                if ($opt.NodeType -ne 'Element') { continue }
                $tag = $opt.LocalName
                $nameNode = $opt.SelectSingleNode('Name')
                $textNode = $opt.SelectSingleNode('Text')
                $optName = if ($nameNode) { $nameNode.InnerText } else { '' }
                if ($tag -notin $allowedOpt) { Bad "$($page.Name): opcao desconhecida <$tag>"; continue }
                if (-not $textNode -or -not $nameNode) { Bad "$($page.Name)/${tag}: opcao sem <Text> ou <Name>" }
                if ($tag -eq 'CheckboxOption') {
                    $ic = $opt.GetAttribute('IsChecked')
                    if ($ic -and $ic -notin @('true','false')) { Bad "CheckboxOption ${optName}: IsChecked invalido '$ic'" }
                }
                if ($seenNames.ContainsKey($optName)) { Bad "Nome de opcao DUPLICADO: $optName" }
                $seenNames[$optName] = $true
                $optNames += $optName
            }
        }
        if ($page.Name -eq 'RadioPage') {
            if (-not $page.GetAttribute('IsRequired')) { Warn "RadioPage sem IsRequired (Chamber/ReviOS sempre definem)" }
            $def = $page.GetAttribute('DefaultOption')
            if (-not $def) { Warn "RadioPage sem DefaultOption" }
            elseif ($def -notin $optNames) { Bad "RadioPage DefaultOption='$def' nao existe nas opcoes" }
        }
        Ok "Pagina $($page.Name): $($optNames.Count) opcoes validas"
    }
}

# --- 7. YAMLs e referencias -----------------------------------------------------
$cfgDir = Join-Path $dir "Configuration"
if (Test-Path $cfgDir) {
    $yamls = Get-ChildItem $cfgDir -Recurse -Filter *.yml
    Ok "Configuration: $($yamls.Count) arquivo(s) YAML presentes"
    foreach ($y in $yamls) {
        $txt = Get-Content $y.FullName -Raw
        foreach ($m in [regex]::Matches($txt, "option:\s*([A-Za-z0-9\-]+)")) {
            if (-not $seenNames.ContainsKey($m.Groups[1].Value)) {
                Bad "$($y.Name): option '$($m.Groups[1].Value)' nao existe no playbook.conf"
            }
        }
        foreach ($m in [regex]::Matches($txt, "path:\s*'([^']+)'")) {
            $rel = $m.Groups[1].Value -replace '/', '\'
            if (-not (Test-Path (Join-Path $cfgDir $rel))) { Bad "$($y.Name): !task '$($m.Groups[1].Value)' nao encontrado" }
        }
    }
} else { Warn "Pasta Configuration ausente (playbook so de telas?)" }

Write-Host "# Regra real do AME Beta: timeout de !powerShell e em MILISSEGUNDOS (900 = 0,9s e mata o script).
foreach ($yml in (Get-ChildItem (Join-Path $dir "Configuration") -Recurse -Filter *.yml -ErrorAction SilentlyContinue)) {
    foreach ($m in [regex]::Matches([IO.File]::ReadAllText($yml.FullName), 'timeout:\s*(\d+)')) {
        if ([int]$m.Groups[1].Value -lt 60000) { Bad "timeout $($m.Groups[1].Value) em $($yml.Name) parece segundos (AME Beta usa ms; script seria morto)" }
    }
}
Write-Host "=== Resultado: $script:Fail erro(s), $script:Warn aviso(s) ===" -ForegroundColor Cyan
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
if ($script:Fail -gt 0) { exit 1 } else { exit 0 }
