<#
.SYNOPSIS
    Revert Script 03 — Desativa ou Reativa o Serviço BudaTimerSvc (0.500 ms)
#>
param([switch]$Enable)

if ($Enable) {
    sc.exe config "BudaTimerSvc" start= auto | Out-Null
    Start-Service "BudaTimerSvc"
    Write-Host "[BudaOS] BudaTimerSvc (0.5ms) REATIVADO." -ForegroundColor Green
} else {
    Stop-Service "BudaTimerSvc" -Force -ErrorAction SilentlyContinue
    sc.exe config "BudaTimerSvc" start= demand | Out-Null
    Write-Host "[BudaOS Revert] Timer de Kernel retornou ao padrão dinâmico do Windows (15.6ms)." -ForegroundColor Yellow
}
