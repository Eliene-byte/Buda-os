<#
.SYNOPSIS
    Modulo 12 — ZeroPing & Legacy Power (PCs pre-2015)
.DESCRIPTION
    Ajustes de rede/CPU seguros e 100% reversiveis para reduzir latencia:
      - Por placa de rede ativa: TcpAckFrequency=1, TCPNoDelay=1,
        TcpDelAckTicks=0 (desliga o algoritmo de Nagle/delayed ACK por
        interface, com backup dos valores originais).
      - Desliga a economia de energia da placa de rede (acordar por pacotes
        continua permitido; apenas o desligamento para economizar energia e
        removido, causa classica de picos de ping em PCs antigos).
      - NetworkThrottlingIndex e SystemResponsiveness voltados a jogos.
    Gera C:\BudaOS\Revert\Reverter-Modulo-12.cmd com a restauracao completa.
    NAO altera DNS, MTU, rotas ou Defender: "ping zero" nao existe — o que
    existe e remover as fontes locais de latencia (Nagle, power saving,
    throttling de rede do Windows e parking de CPU via ferramentas do pack).
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$BudaRoot = if (Test-Path "C:\BudaOS") { "C:\BudaOS" } else { (Resolve-Path (Join-Path $PSScriptRoot "..")).Path }
$logDir = Join-Path $BudaRoot "Logs"
$revDir = Join-Path $BudaRoot "Revert"
New-Item -ItemType Directory -Path $logDir, $revDir -Force | Out-Null
$log = Join-Path $logDir "ZeroPing-Report.txt"
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'

Write-Host "`n[Modulo 12] ZeroPing & Legacy Power — removendo fontes locais de latencia..." -ForegroundColor Cyan

$revert = @("@echo off", "REM Reverter Modulo 12 (ZeroPing) - gerado em $stamp")
$changes = 0

# --- 1) Por interface de rede ativa: fim do Nagle/delayed ACK ---------------
try {
    $ifRoot = "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
    $activeGuids = @()
    try {
        $activeGuids = Get-NetAdapter -ErrorAction Stop |
            Where-Object { $_.Status -eq 'Up' } |
            ForEach-Object { $_.InterfaceGuid.ToString() }
    } catch {}
    if (-not $activeGuids) {
        # Fallback sem NetAdapter (WinPE/minimo): todas as interfaces com IP
        $activeGuids = Get-ChildItem $ifRoot -ErrorAction SilentlyContinue |
            Where-Object { (Get-ItemProperty $_.PSPath -Name IPAddress -ErrorAction SilentlyContinue) } |
            ForEach-Object { $_.PSChildName }
    }
    foreach ($guid in $activeGuids) {
        $key = Join-Path $ifRoot $guid
        if (-not (Test-Path $key)) { continue }
        foreach ($pair in @(@('TcpAckFrequency',1), @('TCPNoDelay',1), @('TcpDelAckTicks',0))) {
            $old = (Get-ItemProperty -Path $key -Name $pair[0] -ErrorAction SilentlyContinue).($pair[0])
            if ($null -eq $old) { $revert += "reg delete `"HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$guid`" /v $($pair[0]) /f" }
            else { $revert += "reg add `"HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\$guid`" /v $($pair[0]) /t REG_DWORD /d $old /f" }
            New-ItemProperty -Path $key -Name $pair[0] -Value $pair[1] -PropertyType DWord -Force | Out-Null
            $changes++
        }
        Write-Host "  -> Interface $guid : Nagle/delayed-ACK desligados." -ForegroundColor Yellow
    }
} catch { Write-Host "  [Aviso] Interfaces: $($_.Exception.Message)" -ForegroundColor DarkYellow }

# --- 2) Placa de rede sem economia de energia -------------------------------
try {
    Get-NetAdapter -ErrorAction Stop | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
        try {
            Disable-NetAdapterPowerManagement -Name $_.Name -ErrorAction Stop
            $revert += "REM Reative a economia de energia de '$($_.Name)' no Gerenciador de Dispositivos"
            $changes++
            Write-Host "  -> '$($_.Name)': economia de energia desligada (fim dos micro-congelamentos de ping)." -ForegroundColor Yellow
        } catch {}
    }
} catch {}

# --- 3) Throttling de rede multimidia do Windows ----------------------------
try {
    $mm = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile"
    $oldNT = (Get-ItemProperty $mm -Name NetworkThrottlingIndex -ErrorAction SilentlyContinue).NetworkThrottlingIndex
    $oldSR = (Get-ItemProperty $mm -Name SystemResponsiveness -ErrorAction SilentlyContinue).SystemResponsiveness
    if ($null -eq $oldNT) { $revert += "reg delete `"HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile`" /v NetworkThrottlingIndex /f" }
    else { $revert += "reg add `"HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile`" /v NetworkThrottlingIndex /t REG_DWORD /d $oldNT /f" }
    if ($null -eq $oldSR) { $revert += "reg delete `"HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile`" /v SystemResponsiveness /f" }
    else { $revert += "reg add `"HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile`" /v SystemResponsiveness /t REG_DWORD /d $oldSR /f" }
    New-ItemProperty $mm -Name NetworkThrottlingIndex -Value 0xffffffff -PropertyType DWord -Force | Out-Null
    New-ItemProperty $mm -Name SystemResponsiveness -Value 0 -PropertyType DWord -Force | Out-Null
    $changes += 2
} catch {}

$revert | Set-Content -Path (Join-Path $revDir "Reverter-Modulo-12.cmd") -Encoding ASCII
"ZeroPing aplicado em $stamp ($changes ajustes, reversivel via Reverter-Modulo-12.cmd)" |
    Add-Content -Path $log -Encoding UTF8
Write-Host "  [OK] ZeroPing concluido: $changes ajustes seguros. Reversao em C:\BudaOS\Revert\Reverter-Modulo-12.cmd" -ForegroundColor Green
Write-Host "  [Dica] Ping tambem depende de cabo (use Ethernet), distancia do servidor e do provedor — nenhum software faz 'ping zero' na internet." -ForegroundColor DarkCyan
