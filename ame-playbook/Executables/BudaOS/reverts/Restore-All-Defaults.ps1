<#
.SYNOPSIS
    Revert Script 05 — Restauração Mestra (CompactOS, Serviços Padrão e Ponto de Restauração)
#>
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  BUDA OS — RESTAURAÇÃO DE PADRÕES E REVERSÃO SEGURA      " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

& "$PSScriptRoot\Revert-Firewall-Outbound.ps1"
& "$PSScriptRoot\Revert-Timer-05ms.ps1"
compact.exe /CompactOS:never | Out-Null
bcdedit /deletevalue disabledynamictick 2>&1 | Out-Null

Write-Host "`n[OK] Configurações revertidas. Para restaurar snapshot completo do sistema, abrindo rstrui.exe..." -ForegroundColor Cyan
Start-Process "rstrui.exe"
