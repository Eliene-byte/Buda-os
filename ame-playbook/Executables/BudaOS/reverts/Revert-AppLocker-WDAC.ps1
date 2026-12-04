<#
.SYNOPSIS
    Revert Script 02 — Modo Manutenção Temporário AppLocker (AuditOnly)
.DESCRIPTION
    Coloca AppLocker em modo AuditOnly caso precise rodar um instalador antigo a partir de pasta temporária.
#>
param([switch]$ReEnforce)

$alXml = "C:\BudaOS\security\AppLocker-ZeroTrust.xml"
if (-not (Test-Path $alXml)) { $alXml = Join-Path $PSScriptRoot "..\security\AppLocker-ZeroTrust.xml" }

if ($ReEnforce -and (Test-Path $alXml)) {
    Set-AppLockerPolicy -XmlPolicy $alXml
    Write-Host "[BudaShield] AppLocker Zero-Trust REATIVADO em modo Enforce." -ForegroundColor Green
} else {
    $raw = Get-Content $alXml -Raw
    $auditXml = $raw -replace 'EnforcementMode="Enabled"', 'EnforcementMode="AuditOnly"'
    $tmp = "$env:TEMP\AppLocker-Audit.xml"
    $auditXml | Set-Content $tmp -Encoding UTF8
    Set-AppLockerPolicy -XmlPolicy $tmp
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    Write-Host "[BudaOS Revert] AppLocker em modo AuditOnly (Apenas registrando logs, sem bloquear)." -ForegroundColor Yellow
}
