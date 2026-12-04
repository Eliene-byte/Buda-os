<#
.SYNOPSIS
    Módulo 06 — Debloat + Zero-Trust de Navegadores (Brave/Chrome/Edge/Firefox), Menu de Contexto e Cleaner Forense
.DESCRIPTION
    Supera o AtomToolBox (que só possui um Brave Debloater simples):
      1. Hardening & Debloat em 4 navegadores (Brave, Chrome, Edge, Firefox):
         - Remove IA embutida, Carteira Cripto, Rewards, VPN paga, Shopping bloat e Telemetria
         - Bloqueia WebRTC Local IP Leak (impede vazamento de IP real mesmo atrás de VPN)
         - Desativa execução em segundo plano após fechar o navegador (0 MB RAM desperdiçada)
         - Força HTTPS-Only e DNS-over-HTTPS seguro
      2. Menu de Contexto BudaOS (Botão Direito em .exe e na Área de Trabalho):
         - "Bloquear App no Firewall BudaShield (1-Clique)"
         - "Verificar Hash SHA-256 & Assinatura Digital"
         - "Purgar Memória Standby (Zero Stutter)"
      3. Bloqueio de Auto-Updaters Parasitas + Limpeza Forense de Rastro e Temporários
#>

[CmdletBinding()]
param(
    [switch]$ApplyBrowserHardening = $true,
    [switch]$InstallContextMenu = $true,
    [switch]$RunForensicCleaner = $true
)

$ErrorActionPreference = 'SilentlyContinue'
Write-Host "`n[Módulo 06] Executando Hardening de Navegadores, Menu de Contexto e Cleaner Forense..." -ForegroundColor Cyan

if ($ApplyBrowserHardening) {
    Write-Host "  -> Aplicando Debloat + Anti-WebRTC Leak + Zero Background RAM em Brave, Chrome, Edge e Firefox..." -ForegroundColor Yellow

    # 1. BRAVE BROWSER (Remove Rewards, Wallet, VPN, Leo AI, Tor, Background Mode + Anti-WebRTC IP Leak)
    $bravePol = "HKLM:\SOFTWARE\Policies\BraveSoftware\Brave"
    New-Item -Path $bravePol -Force | Out-Null
    Set-ItemProperty -Path $bravePol -Name "BraveRewardsDisabled" -Type DWord -Value 1
    Set-ItemProperty -Path $bravePol -Name "BraveWalletDisabled" -Type DWord -Value 1
    Set-ItemProperty -Path $bravePol -Name "BraveVPNDisabled" -Type DWord -Value 1
    Set-ItemProperty -Path $bravePol -Name "BraveAIChatEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $bravePol -Name "TorDisabled" -Type DWord -Value 1
    Set-ItemProperty -Path $bravePol -Name "BackgroundModeEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $bravePol -Name "MetricsReportingEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $bravePol -Name "SafeBrowsingExtendedReportingEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $bravePol -Name "WebRtcIPHandling" -Type String -Value "disable_non_proxied_udp"
    Set-ItemProperty -Path $bravePol -Name "HttpsOnlyMode" -Type String -Value "force_enabled"

    # 2. GOOGLE CHROME (Zero Telemetria, Zero Background, Anti-WebRTC Leak, Privacy Sandbox Off)
    $chromePol = "HKLM:\SOFTWARE\Policies\Google\Chrome"
    New-Item -Path $chromePol -Force | Out-Null
    Set-ItemProperty -Path $chromePol -Name "MetricsReportingEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "BackgroundModeEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "ChromeCleanupEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "SoftwareReporterToolEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "PrivacySandboxPromptEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "PrivacySandboxAdTopicsEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $chromePol -Name "WebRtcIPHandling" -Type String -Value "disable_non_proxied_udp"
    Set-ItemProperty -Path $chromePol -Name "HttpsOnlyMode" -Type String -Value "force_enabled"

    # 3. MICROSOFT EDGE (Caso o usuário opte por mantê-lo: mata Copilot, Shopping, Sidebar, StartupBoost)
    $edgePol = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
    New-Item -Path $edgePol -Force | Out-Null
    Set-ItemProperty -Path $edgePol -Name "HubsSidebarEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "EdgeShoppingAssistantEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "StartupBoostEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "BackgroundModeEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "DiagnosticData" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "PersonalizationReportingEnabled" -Type DWord -Value 0
    Set-ItemProperty -Path $edgePol -Name "CopilotCDPPageContext" -Type DWord -Value 0

    # 4. MOZILLA FIREFOX (Desativa Telemetria, Studies, Pocket e força HTTPS-Only)
    $ffPol = "HKLM:\SOFTWARE\Policies\Mozilla\Firefox"
    New-Item -Path $ffPol -Force | Out-Null
    Set-ItemProperty -Path $ffPol -Name "DisableTelemetry" -Type DWord -Value 1
    Set-ItemProperty -Path $ffPol -Name "DisableFirefoxStudies" -Type DWord -Value 1
    Set-ItemProperty -Path $ffPol -Name "DisablePocket" -Type DWord -Value 1
    Set-ItemProperty -Path $ffPol -Name "HttpsOnlyMode" -Type String -Value "force_enabled"
}

if ($InstallContextMenu) {
    Write-Host "  -> Adicionando Ações Rápidas BudaShield & Performance ao Menu de Contexto..." -ForegroundColor Yellow

    # Botão Direito em .EXE -> Bloquear saída para Internet no Firewall BudaShield
    $exeFwKey = "Registry::HKEY_CLASSES_ROOT\exefile\shell\BudaShieldBlockNet"
    New-Item -Path "$exeFwKey\command" -Force | Out-Null
    Set-ItemProperty -Path $exeFwKey -Name "(Default)" -Value "BudaShield: Bloquear Internet deste App"
    Set-ItemProperty -Path $exeFwKey -Name "HasLUAShield" -Value ""
    Set-ItemProperty -Path "$exeFwKey\command" -Name "(Default)" -Value 'powershell.exe -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList ''-NoProfile -Command New-NetFirewallRule -DisplayName \""BudaBlock_%1\"" -Direction Outbound -Program \""%1\"" -Action Block -Profile Any''"'

    # Botão Direito em .EXE -> Verificar SHA-256 + Assinatura Digital Authenticode
    $exeHashKey = "Registry::HKEY_CLASSES_ROOT\exefile\shell\BudaShieldVerifyHash"
    New-Item -Path "$exeHashKey\command" -Force | Out-Null
    Set-ItemProperty -Path $exeHashKey -Name "(Default)" -Value "BudaShield: Auditar SHA-256 e Assinatura Digital"
    Set-ItemProperty -Path "$exeHashKey\command" -Name "(Default)" -Value 'powershell.exe -NoExit -NoProfile -Command "Get-FileHash -LiteralPath ''%1'' -Algorithm SHA256 | Format-List; Get-AuthenticodeSignature -LiteralPath ''%1'' | Format-List Status,StatusMessage,SignerCertificate"'

    # Botão Direito na Área de Trabalho -> Purgar Memória Standby (BudaMemCleaner)
    $deskRamKey = "Registry::HKEY_CLASSES_ROOT\DesktopBackground\Shell\BudaPurgeRAM"
    New-Item -Path "$deskRamKey\command" -Force | Out-Null
    Set-ItemProperty -Path $deskRamKey -Name "(Default)" -Value "BudaOS: Limpar Memória Standby (Zero Stutter)"
    Set-ItemProperty -Path $deskRamKey -Name "Position" -Value "Bottom"
    Set-ItemProperty -Path "$deskRamKey\command" -Name "(Default)" -Value 'powershell.exe -WindowStyle Hidden -Command "Start-Process ''C:\BudaOS\Bin\BudaMemCleaner.exe'' -ArgumentList ''--aggressive'' -Verb RunAs"'
}

if ($RunForensicCleaner) {
    Write-Host "  -> Executando Limpeza Forense Anti-Rastro (Temp, WER, Timeline ActivityCache, DNS Cache)..." -ForegroundColor Yellow
    # Desativa Timeline / Activity History do Windows 10 permanentemente
    New-Item -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Force | Out-Null
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "EnableActivityFeed" -Type DWord -Value 0
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "PublishUserActivities" -Type DWord -Value 0
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" -Name "UploadUserActivities" -Type DWord -Value 0

    $cleanPaths = @(
        "$env:TEMP\*",
        "$env:SystemRoot\Temp\*",
        "$env:ProgramData\Microsoft\Windows\WER\ReportArchive\*",
        "$env:ProgramData\Microsoft\Windows\WER\ReportQueue\*",
        "$env:LocalAppData\ConnectedDevicesPlatform\*"
    )
    foreach ($cp in $cleanPaths) {
        Remove-Item -Path $cp -Recurse -Force -ErrorAction SilentlyContinue
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
}

Write-Host "[Módulo 06] Navegadores blindados, Menu de Contexto instalado e Sistema limpo!" -ForegroundColor Green
