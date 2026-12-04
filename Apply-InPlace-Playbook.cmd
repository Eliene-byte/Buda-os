@echo off
chcp 65001 >nul
title BudaOS 10 Nirvana Playbook — Aplicacao In-Place (Sem Formatar)
:: Auto-elevação para Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [*] Solicitando privilegios de Administrador no Secure Desktop...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cls
echo ============================================================================
echo   BUDA OS PLAYBOOK IN-PLACE + BUDASHIELD ZERO-TRUST FORTRESS
echo   Transforma seu Windows 10 atual no BudaOS Nirvana sem precisar formatar!
echo ============================================================================
echo.
echo [!] Um Ponto de Restauracao e Backup de Registro serao criados automaticamente.
pause

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0iso-builder\modules\01-Debloat-Offline.ps1" -Online -KeepStoreAndXbox $true
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0iso-builder\modules\04-PostInstall-Finalizer.ps1"

echo.
echo [CONCLUIDO] Reinicie o computador para ativar o VBS/HVCI, LSASS PPL e Kernel Timer 0.5ms!
pause
