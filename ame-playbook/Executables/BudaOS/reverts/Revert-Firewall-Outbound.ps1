<#
.SYNOPSIS
    Revert Script 01 — Alterna Firewall Outbound entre Strict Whitelist e Standard Hardened
.DESCRIPTION
    Útil caso algum instalador ou jogo legado use portas efêmeras não padronizadas,
    mantendo Inbound Block, LOLBins bloqueados e Portas SMB/LLMNR/WPAD fechadas.
#>
param([switch]$ReEnableStrict)

if ($ReEnableStrict) {
    Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultOutboundAction Block
    Write-Host "[BudaShield] Firewall Outbound Strict Whitelist REATIVADO." -ForegroundColor Green
} else {
    Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultOutboundAction Allow
    Write-Host "[BudaOS Revert] Firewall Outbound alterado para Standard Hardened (Inbound Block + LOLBin Block continuam ativos)." -ForegroundColor Yellow
}
