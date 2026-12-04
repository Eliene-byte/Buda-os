<#
.SYNOPSIS
    Revert Script 04 — Reativa Impressoras (Print Spooler), Bluetooth ou Windows Search sob demanda
#>
param(
    [switch]$EnablePrinting,
    [switch]$EnableBluetooth,
    [switch]$EnableSearch
)

if ($EnablePrinting) {
    sc.exe config Spooler start= auto | Out-Null
    Start-Service Spooler
    Write-Host "[BudaOS] Serviço de Impressão (Spooler) ativado." -ForegroundColor Green
}
if ($EnableBluetooth) {
    sc.exe config bthserv start= auto | Out-Null
    Start-Service bthserv
    Write-Host "[BudaOS] Suporte Bluetooth ativado." -ForegroundColor Green
}
if ($EnableSearch) {
    sc.exe config WSearch start= delayed-auto | Out-Null
    Start-Service WSearch
    Write-Host "[BudaOS] Windows Search Indexer reativado." -ForegroundColor Green
}
