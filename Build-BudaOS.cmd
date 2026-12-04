@echo off
chcp 65001 >nul
title BudaOS 10 Suite v2.0 — Construtor de ISO (Nano / Lite / Nirvana / FortressMax)
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo [*] Solicitando privilegios de Administrador no Secure Desktop...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

cls
echo ============================================================================
echo   BUDA OS 10 SUITE v2.0 + BUDASHIELD ZERO-TRUST FORTRESS
echo   Construtor Automatizado de ISO Customizada (Windows 10 22H2 / IoT LTSC)
echo ============================================================================
echo.
echo Escolha o Perfil da Edicao BudaOS:
echo   [1] Nano         (~510 MB RAM / ~2.5 GB Disco — Competitivo Extremo eSports)
echo   [2] Lite         (~580 MB RAM / ~3.4 GB Disco — Notebooks e PCs Antigos)
echo   [3] Nirvana      (~680 MB RAM / ~4.3 GB Disco — Padrao Completo Recomendado)
echo   [4] FortressMax  (Blindagem Nivel Militar + USB Mass Storage Trancado)
echo.
set /p ED_CHOICE="Opcao [Padrao=3 Nirvana]: "
set EDITION=Nirvana
if "%ED_CHOICE%"=="1" set EDITION=Nano
if "%ED_CHOICE%"=="2" set EDITION=Lite
if "%ED_CHOICE%"=="3" set EDITION=Nirvana
if "%ED_CHOICE%"=="4" set EDITION=FortressMax

echo.
set /p SOURCE_ISO="Cole o caminho completo da ISO oficial do Windows 10 (.iso): "
set /p IMG_INDEX="Informe o Indice da Edicao no WIM [Padrao=1]: "
if "%IMG_INDEX%"=="" set IMG_INDEX=1

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0iso-builder\Build-BudaOS-ISO.ps1" -SourceIso "%SOURCE_ISO%" -ImageIndex %IMG_INDEX% -EditionProfile %EDITION%
echo.
pause
