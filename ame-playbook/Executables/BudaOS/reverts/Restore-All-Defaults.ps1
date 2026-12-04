<#
.SYNOPSIS
    Revert Script 05 — Restauração Mestra (CompactOS, Serviços Padrão e Ponto de Restauração)
#>
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  BUDA OS — RESTAURAÇÃO DE PADRÕES E REVERSÃO SEGURA      " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

& "$PSScriptRoot\Revert-Firewall-Outbound.ps1"
& "$PSScriptRoot\Revert-Timer-05ms.ps1"
# Reversoes granulares geradas pelos modulos (valores originais reais)
foreach ($rev in @("Reverter-Modulo-10.cmd", "Reverter-Modulo-12.cmd", "Reverter-Modulo-13-Services.cmd")) {
    $revPath = Join-Path $PSScriptRoot $rev
    if (Test-Path $revPath) { cmd /c "`"$revPath`"" | Out-Null }
}
compact.exe /CompactOS:never | Out-Null
bcdedit /deletevalue disabledynamictick 2>&1 | Out-Null

Write-Host "`n[OK] Configurações revertidas. Para restaurar snapshot completo do sistema, abrindo rstrui.exe..." -ForegroundColor Cyan
Start-Process "rstrui.exe"
