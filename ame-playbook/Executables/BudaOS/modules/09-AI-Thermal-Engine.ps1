<#
.SYNOPSIS
    Modulo 09 — BudaAI Cooling Engine (Resfriamento Inteligente para Notebooks)
.DESCRIPTION
    Compila e instala o BudaAICooler.exe (alguns KB): um algoritmo adaptativo
    que amostra carga/temperatura a cada 2s, preve a tendencia termica com
    media movel exponencial e ajusta teto de CPU, modo boost e politica de
    resfriamento ativa (ventoinha primeiro) via powercfg — com histerese
    para nao ficar oscilando. Roda como tarefa na inicializacao (SYSTEM).
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS\native\BudaAICooler.cs") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$exe = Join-Path $BudaRoot "Bin\BudaAICooler.exe"
$src = Join-Path $BudaRoot "native\BudaAICooler.cs"

Write-Host "`n[Modulo 09] Instalando BudaAI Cooling Engine (resfriamento inteligente)..." -ForegroundColor Cyan

New-Item -ItemType Directory -Path (Join-Path $BudaRoot "Bin") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $BudaRoot "config") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $BudaRoot "Logs") -Force | Out-Null

# Configuracao do algoritmo (modo automatico adaptativo)
@{ Mode = "Auto"; SampleSeconds = 2; HysteresisSeconds = 5 } |
    ConvertTo-Json | Set-Content -Path (Join-Path $BudaRoot "config\ai-cooling.json") -Encoding UTF8

# Compila o binario nativo (poucos KB) com o csc.exe do Windows
$csc = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if ((Test-Path $csc) -and (Test-Path $src)) {
    & $csc /target:exe /optimize+ /out:$exe $src | Out-Null
}

if (-not (Test-Path $exe)) {
    Write-Host "  [AVISO] Nao foi possivel compilar o BudaAICooler.exe." -ForegroundColor Yellow
    return
}

Write-Host "  -> Binario compilado: $exe ($([math]::Round((Get-Item $exe).Length / 1KB, 1)) KB)" -ForegroundColor Green

# Politica de resfriamento ativa desde ja (ventoinha primeiro, clock depois)
powercfg /setacvalueindex SCHEME_CURRENT SUB_PROCESSOR SYSCOOLPOL 1 | Out-Null
powercfg /setdcvalueindex SCHEME_CURRENT SUB_PROCESSOR SYSCOOLPOL 1 | Out-Null
powercfg /setactive SCHEME_CURRENT | Out-Null

# Tarefa agendada na inicializacao, como SYSTEM, sem limite de tempo
$action  = New-ScheduledTaskAction -Execute $exe
$trigger = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1)

Register-ScheduledTask -TaskName "BudaAI-CoolingEngine" -Action $action -Trigger $trigger `
    -Principal $principal -Settings $settings -Description "BudaOS: resfriamento inteligente adaptativo (IA termica) para notebooks." -Force | Out-Null

Start-ScheduledTask -TaskName "BudaAI-CoolingEngine" -ErrorAction SilentlyContinue
Write-Host "  [OK] BudaAI Cooling Engine ativo (tarefa BudaAI-CoolingEngine, log em C:\BudaOS\Logs\AICooling.log)." -ForegroundColor Green
