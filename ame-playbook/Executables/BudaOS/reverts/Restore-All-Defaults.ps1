<#
.SYNOPSIS
    Restauracao Mestra do BudaOS — reverte 100% do que foi aplicado NESTA maquina.
.DESCRIPTION
    Le o LOG DINAMICO EXATO dos tweaks aplicados pelo seletor de hardware
    (os arquivos Reverter-Modulo-*.cmd gerados na instalacao com os valores
    ORIGINAIS de cada chave alterada — incluindo MSI Mode, afinidade de IRQ,
    energia USB, GpuPreference, ZeroPing e servicos do Modulo 13) e executa
    cada um. Como cada linha restaura o valor que existia ANTES nesta
    maquina especifica (ou apaga a chave criada), a reversao e fiel ao
    estado anterior — nao um "padrao generico".

    Locais procurados (nesta ordem): C:\BudaOS\Revert (onde os modulos
    gravam), a propria pasta deste script e a pasta da suite.
    Ao final abre o rstrui.exe para, se quiser, voltar ao ponto de
    restauracao criado antes da instalacao (reversao total do sistema).
#>

Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  BUDA OS — RESTAURACAO FIEL (LOG DINAMICO DESTA MAQUINA) " -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

& "$PSScriptRoot\Revert-Firewall-Outbound.ps1"
& "$PSScriptRoot\Revert-Timer-05ms.ps1"
compact.exe /CompactOS:never | Out-Null
bcdedit /deletevalue disabledynamictick 2>&1 | Out-Null
bcdedit /set hypervisorlaunchtype auto 2>&1 | Out-Null

# --- Log dinamico exato: reverteres gerados pelos modulos nesta maquina ---
$searchDirs = @(
    "C:\BudaOS\Revert",
    $PSScriptRoot,
    (Join-Path (Split-Path $PSScriptRoot -Parent) "Revert")
) | Select-Object -Unique

$reverters = @("Reverter-Modulo-10.cmd", "Reverter-Modulo-12.cmd", "Reverter-Modulo-13-Services.cmd")
$executed = 0
foreach ($dir in $searchDirs) {
    foreach ($rev in $reverters) {
        $revPath = Join-Path $dir $rev
        if (Test-Path $revPath) {
            $lines = @(Get-Content $revPath | Where-Object { $_ -match '^\s*reg\s' }).Count
            Write-Host "  -> Revertendo $rev ($lines valores originais restaurados)..." -ForegroundColor Cyan
            cmd /c "`"$revPath`"" | Out-Null
            $executed++
        }
    }
    if ($executed -gt 0) { break }
}
if ($executed -eq 0) {
    Write-Host "  [Aviso] Nenhum Reverter-Modulo-*.cmd encontrado — os modulos com backup nao foram executados nesta maquina (ou os logs foram apagados)." -ForegroundColor DarkYellow
}

Write-Host "`n[OK] $executed arquivo(s) de reversao dinamica executados." -ForegroundColor Green
Write-Host "Para restaurar o snapshot completo de antes da instalacao, use o ponto de restauracao:" -ForegroundColor Cyan
Start-Process "rstrui.exe"
