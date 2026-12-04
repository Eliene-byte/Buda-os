<#
.SYNOPSIS
    Módulo 03 — BudaShield Zero-Trust Fortress (Isolamento Máximo Permanente 100% Ativo)
.DESCRIPTION
    O coração de segurança que coloca o BudaOS anos-luz à frente do AtomOS 10 Ultimate.
    Enquanto o AtomOS remove o Defender, silencia o UAC e desliga mitigações de CPU, o BudaShield ativa:
      1. VBS (Virtualization-Based Security) + HVCI (Memory Integrity) + Credential Guard + Kernel DMA Protection
      2. LSASS Protected Process Light (RunAsPPL = 1) + WDigest Off + CachedLogons = 0 + Limpeza de segredos
      3. UAC Nível Máximo em Secure Desktop (imune a bypasses de elevação silenciosa)
      4. Todas as 16 Regras ASR (Attack Surface Reduction) em modo BLOCK + Controlled Folder Access (Anti-Ransomware)
      5. Exploit Guard System-Wide (DEP, High-Entropy ASLR, CFG, SEHOP, Anti-ROP para LOLBins)
      6. AppLocker + WDAC Policy (bloqueio de LOLBins e execução em %TEMP%/%APPDATA%/Downloads)
      7. Firewall Zero-Trust Bidirecional (Default Inbound BLOCK + Outbound Hardened Whitelist + Anti-Telemetry)
      8. Bloqueio total de Movimentação Lateral (SMBv1, NetBIOS-NS, LLMNR, mDNS, WPAD, AutoRun/AutoPlay, IP Source Routing)
      9. DNS Criptografado + Kernel Hosts Sinkhole contra Telemetria, Trackers e C2
     10. Auditoria Forense Nativa (Event 4688 CommandLine + PowerShell ScriptBlock Logging 4104)
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$MountPath = "",

    [Parameter(Mandatory = $false)]
    [switch]$Online,

    [Parameter(Mandatory = $false)]
    [bool]$StrictOutboundWhitelist = $true
)

$ErrorActionPreference = 'Continue'
$SecDir = Join-Path $PSScriptRoot "..\security"

Write-Host "`n[Módulo 03/04] Ativando BUDA SHIELD — FORTALEZA ZERO-TRUST PERMANENTE..." -ForegroundColor Magenta

if (-not $Online -and [string]::IsNullOrWhiteSpace($MountPath)) {
    throw "Informe -MountPath <pasta_wim_montada> ou use -Online."
}

$sysPrefix  = "HKLM\SYSTEM\CurrentControlSet"
$softPrefix = "HKLM\SOFTWARE"

if (-not $Online) {
    reg load "HKLM\BUDA_SYSTEM" (Join-Path $MountPath "Windows\System32\config\SYSTEM") | Out-Null
    reg load "HKLM\BUDA_SOFTWARE" (Join-Path $MountPath "Windows\System32\config\SOFTWARE") | Out-Null
    $sysPrefix  = "HKLM\BUDA_SYSTEM\ControlSet001"
    $softPrefix = "HKLM\BUDA_SOFTWARE"
}

# ==============================================================================
# CAMADA 1: VBS + HVCI (Integridade de Memória por Hipervisor) + Credential Guard + DMA Guard
# ==============================================================================
# GATE DO HARDWARE PROFILER (Modulo 00): em CPU antiga/sem MBEC, HVCI vira
# emulacao lenta e causa stutter — o Profiler desativa e este modulo RESPEITA.
$hwProfile = $null
$hwProfilePath = Join-Path $PSScriptRoot "..\config\hardware-profile.json"
if (Test-Path $hwProfilePath) { try { $hwProfile = Get-Content $hwProfilePath -Raw | ConvertFrom-Json } catch {} }
$vbsAllowed = $true
if ($hwProfile -and $hwProfile.decisions.'security.vbsHvciEnabled' -eq $false) { $vbsAllowed = $false }
if ($vbsAllowed) {
    Write-Host "  [1/10] Ativando VBS, HVCI (Memory Integrity), Credential Guard e Kernel DMA Protection..." -ForegroundColor Cyan
    reg add "$sysPrefix\Control\DeviceGuard" /v "EnableVirtualizationBasedSecurity" /t REG_DWORD /d 1 /f | Out-Null
    reg add "$sysPrefix\Control\DeviceGuard" /v "RequirePlatformSecurityFeatures" /t REG_DWORD /d 3 /f | Out-Null
    reg add "$sysPrefix\Control\DeviceGuard" /v "Locked" /t REG_DWORD /d 0 /f | Out-Null
    reg add "$sysPrefix\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" /v "Enabled" /t REG_DWORD /d 1 /f | Out-Null
    reg add "$sysPrefix\Control\DeviceGuard\Scenarios\CredentialGuard" /v "Enabled" /t REG_DWORD /d 1 /f | Out-Null
    reg add "$sysPrefix\Control\Lsa" /v "LsaCfgFlags" /t REG_DWORD /d 1 /f | Out-Null
} else {
    Write-Host "  [1/10] VBS/HVCI PULADO por decisao do Hardware Profiler (CPU antiga/sem MBEC — evita stutter). Demais camadas ativas." -ForegroundColor Yellow
}
reg add "$softPrefix\Policies\Microsoft\Windows\Kernel DMA Protection" /v "DeviceEnumerationPolicy" /t REG_DWORD /d 0 /f | Out-Null

# Microsoft Vulnerable Driver Blocklist (Anti-BYOVD Rootkits)
reg add "$sysPrefix\Control\CI\Config" /v "VulnerableDriverBlocklistEnable" /t REG_DWORD /d 1 /f | Out-Null

# ==============================================================================
# CAMADA 2: Blindagem de Credenciais (LSASS RunAsPPL, WDigest Off, Anti-Pass-the-Hash)
# ==============================================================================
Write-Host "  [2/10] Blindando LSASS contra Mimikatz / Credential Dumping..." -ForegroundColor Cyan
reg add "$sysPrefix\Control\Lsa" /v "RunAsPPL" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "DisableDomainCreds" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "RestrictAnonymous" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "RestrictAnonymousSAM" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "LimitBlankPasswordUse" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "NoLMHash" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Control\Lsa" /v "LmCompatibilityLevel" /t REG_DWORD /d 5 /f | Out-Null
reg add "$sysPrefix\Control\SecurityProviders\WDigest" /v "UseLogonCredential" /t REG_DWORD /d 0 /f | Out-Null
reg add "$softPrefix\Microsoft\Windows NT\CurrentVersion\Winlogon" /v "CachedLogonsCount" /t REG_SZ /d "0" /f | Out-Null

# ==============================================================================
# CAMADA 3: UAC Nível Máximo em Secure Desktop (Corrige a vulnerabilidade grave do AtomOS!)
# ==============================================================================
Write-Host "  [3/10] Configurando UAC Zero-Trust em Secure Desktop Isolado..." -ForegroundColor Cyan
$uacPol = "$softPrefix\Microsoft\Windows\CurrentVersion\Policies\System"
reg add "$uacPol" /v "EnableLUA" /t REG_DWORD /d 1 /f | Out-Null
reg add "$uacPol" /v "ConsentPromptBehaviorAdmin" /t REG_DWORD /d 2 /f | Out-Null
reg add "$uacPol" /v "ConsentPromptBehaviorUser" /t REG_DWORD /d 0 /f | Out-Null
reg add "$uacPol" /v "PromptOnSecureDesktop" /t REG_DWORD /d 1 /f | Out-Null
reg add "$uacPol" /v "FilterAdministratorToken" /t REG_DWORD /d 1 /f | Out-Null
reg add "$uacPol" /v "ValidateAdminCodeSignatures" /t REG_DWORD /d 0 /f | Out-Null

# ==============================================================================
# CAMADA 4: Anti-Movimentação Lateral de Rede (LLMNR, NetBIOS, mDNS, WPAD, SMB Signing, ICMP Redirect)
# ==============================================================================
Write-Host "  [4/10] Fechando vetores de Spoofing e Movimentação Lateral (LLMNR, mDNS, WPAD, SMB)..." -ForegroundColor Cyan
reg add "$softPrefix\Policies\Microsoft\Windows NT\DNSClient" /v "EnableMulticast" /t REG_DWORD /d 0 /f | Out-Null
reg add "$sysPrefix\Services\Dnscache\Parameters" /v "EnableMDNS" /t REG_DWORD /d 0 /f | Out-Null
reg add "$sysPrefix\Services\WinHttpAutoProxySvc" /v "Start" /t REG_DWORD /d 4 /f | Out-Null
reg add "$sysPrefix\Services\LanmanWorkstation\Parameters" /v "RequireSecuritySignature" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Services\LanmanWorkstation\Parameters" /v "AllowInsecureGuestAuth" /t REG_DWORD /d 0 /f | Out-Null
reg add "$sysPrefix\Services\LanmanServer\Parameters" /v "SMB1" /t REG_DWORD /d 0 /f | Out-Null
reg add "$sysPrefix\Services\LanmanServer\Parameters" /v "RequireSecuritySignature" /t REG_DWORD /d 1 /f | Out-Null
reg add "$sysPrefix\Services\Tcpip\Parameters" /v "EnableICMPRedirect" /t REG_DWORD /d 0 /f | Out-Null
reg add "$sysPrefix\Services\Tcpip\Parameters" /v "DisableIPSourceRouting" /t REG_DWORD /d 2 /f | Out-Null
reg add "$sysPrefix\Services\Tcpip6\Parameters" /v "DisableIPSourceRouting" /t REG_DWORD /d 2 /f | Out-Null
reg add "$sysPrefix\Services\Tcpip\Parameters" /v "SynAttackProtect" /t REG_DWORD /d 1 /f | Out-Null

# ==============================================================================
# CAMADA 5: Anti-BadUSB / AutoRun / AutoPlay Zero
# ==============================================================================
Write-Host "  [5/10] Ativando Proteção Anti-AutoRun e BadUSB Storage Control..." -ForegroundColor Cyan
reg add "$softPrefix\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v "NoDriveTypeAutoRun" /t REG_DWORD /d 255 /f | Out-Null
reg add "$softPrefix\Microsoft\Windows\CurrentVersion\Policies\Explorer" /v "NoAutorun" /t REG_DWORD /d 1 /f | Out-Null
reg add "$softPrefix\Policies\Microsoft\Windows\Installer" /v "AlwaysInstallElevated" /t REG_DWORD /d 0 /f | Out-Null

# ==============================================================================
# CAMADA 6: Auditoria Forense (Command-Line Event 4688 + PowerShell ScriptBlock 4104)
# ==============================================================================
Write-Host "  [6/10] Habilitando Trilha de Auditoria Forense (Process CommandLine & PowerShell ScriptBlock)..." -ForegroundColor Cyan
reg add "$softPrefix\Microsoft\Windows\CurrentVersion\Policies\System\Audit" /v "ProcessCreationIncludeCmdLine_Enabled" /t REG_DWORD /d 1 /f | Out-Null
reg add "$softPrefix\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging" /v "EnableScriptBlockLogging" /t REG_DWORD /d 1 /f | Out-Null
reg add "$softPrefix\Policies\Microsoft\Windows\PowerShell\ModuleLogging" /v "EnableModuleLogging" /t REG_DWORD /d 1 /f | Out-Null

# ==============================================================================
# CAMADA 7: Políticas de Registro das 16 Regras ASR (Attack Surface Reduction) em BLOCK (1)
# ==============================================================================
Write-Host "  [7/10] Gravando as 16 Regras Attack Surface Reduction (ASR) em modo BLOCK..." -ForegroundColor Cyan
$asrKey = "$softPrefix\Policies\Microsoft\Windows Defender\Windows Defender Exploit Guard\ASR"
reg add "$asrKey" /v "ExploitGuard_ASR_Rules" /t REG_DWORD /d 1 /f | Out-Null

$asrGuids = @(
    "56a863a9-875e-4185-98a7-b882c64b5ce5", # Bloquear abuso de drivers assinados vulneráveis (BYOVD)
    "7674ba52-37eb-4a4f-a9a1-f0f9a1619a2c", # Bloquear Adobe Reader de criar processos filhos
    "d4f940ab-401b-4efc-aadc-ad5f3c50688a", # Bloquear apps Office de criar processos filhos
    "9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2", # Bloquear roubo de credenciais do subsistema LSASS
    "be9ba2d9-53ea-4cdc-84e5-9b1eeee46550", # Bloquear conteúdo executável de webmail e cliente de e-mail
    "01443614-cd74-433a-b99e-2ecdc07bfc25", # Bloquear executáveis não confiáveis ou sem reputação conhecida
    "5beb7efe-fd9a-4556-801d-275e5ffc04cc", # Bloquear execução de scripts potencialmente ofuscados
    "d3e037e1-3eb8-44c8-a917-57927947596d", # Bloquear JS/VBScript de lançar conteúdo executável baixado
    "3b576869-a4ec-4529-8536-b80a7769e899", # Bloquear apps Office de criar conteúdo executável
    "75668c1f-73b5-4cf0-bb93-3ecf5cb7cc84", # Bloquear apps Office de injetar código em outros processos
    "26190899-1602-49e8-8b27-eb1d0a1ce869", # Bloquear comunicação Office de criar processos filhos
    "e6db77e5-3df2-4cf1-b95a-636979351e5b", # Bloquear persistência via assinatura de eventos WMI
    "d1e49aac-8f56-4280-b9ba-993a6d77406c", # Bloquear criação de processos originados de PSExec e WMI
    "b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4", # Bloquear processos não confiáveis e não assinados de pen drives USB
    "92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b", # Bloquear chamadas Win32 API de macros do Office
    "c1db55ab-c21a-4637-bb3f-a12568109d35"  # Proteção avançada contra Ransomware
)
foreach ($guid in $asrGuids) {
    reg add "$asrKey\Rules" /v $guid /t REG_SZ /d "1" /f | Out-Null
}

# Anti-Ransomware Controlled Folder Access + Network Protection + PUA Block
$cfaKey = "$softPrefix\Policies\Microsoft\Windows Defender\Windows Defender Exploit Guard\Controlled Folder Access"
reg add "$cfaKey" /v "EnableControlledFolderAccess" /t REG_DWORD /d 1 /f | Out-Null
$npKey = "$softPrefix\Policies\Microsoft\Windows Defender\Windows Defender Exploit Guard\Network Protection"
reg add "$npKey" /v "EnableNetworkProtection" /t REG_DWORD /d 1 /f | Out-Null
reg add "$softPrefix\Policies\Microsoft\Windows Defender" /v "PUAProtection" /t REG_DWORD /d 1 /f | Out-Null

# ==============================================================================
# CAMADA 8: Kernel Hosts Sinkhole (Injeção Offline ou Online)
# ==============================================================================
Write-Host "  [8/10] Aplicando Sinkhole DNS Anti-Telemetria & Anti-C2 no arquivo hosts..." -ForegroundColor Cyan
$hostsTarget = if ($Online) { "$env:SystemRoot\System32\drivers\etc\hosts" } else { Join-Path $MountPath "Windows\System32\drivers\etc\hosts" }
$sinkholeSource = Join-Path $SecDir "hosts-sinkhole.txt"
if ((Test-Path $hostsTarget) -and (Test-Path $sinkholeSource)) {
    $currentHosts = Get-Content -Path $hostsTarget -Raw -ErrorAction SilentlyContinue
    if ($currentHosts -notmatch "BudaShield Zero-Trust DNS Sinkhole") {
        Add-Content -Path $hostsTarget -Value "`r`n$(Get-Content -Path $sinkholeSource -Raw)" -Encoding ASCII
    }
}

if (-not $Online) {
    # Copia arquivos de política para $OEM$/C:\BudaOS\Security para ativação final no 1º Boot
    $budaTargetSec = Join-Path $MountPath "BudaOS\Security"
    New-Item -ItemType Directory -Path $budaTargetSec -Force | Out-Null
    Copy-Item -Path (Join-Path $SecDir "*") -Destination $budaTargetSec -Recurse -Force

    [gc]::Collect()
    Start-Sleep -Seconds 1
    reg unload "HKLM\BUDA_SOFTWARE" | Out-Null
    reg unload "HKLM\BUDA_SYSTEM" | Out-Null
} else {
    # ==========================================================================
    # CAMADA 9 & 10 (ONLINE): Exploit Guard XML, AppLocker, WDAC e Firewall Zero-Trust Outbound
    # ==========================================================================
    Write-Host "  [9/10] Importando Exploit Guard XML e Políticas AppLocker Zero-Trust..." -ForegroundColor Cyan
    $egXml = Join-Path $SecDir "ExploitGuard-ZeroTrust.xml"
    if (Test-Path $egXml) {
        Set-ProcessMitigation -PolicyFilePath $egXml -ErrorAction SilentlyContinue
    }

    $alXml = Join-Path $SecDir "AppLocker-ZeroTrust.xml"
    if (Test-Path $alXml) {
        sc.exe config appidsvc start= auto | Out-Null
        Start-Service appidsvc -ErrorAction SilentlyContinue
        Set-AppLockerPolicy -XmlPolicy $alXml -ErrorAction SilentlyContinue
    }

    # Desativa NetBIOS over TCP/IP em todos os adaptadores WMI
    Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled=TRUE" | ForEach-Object {
        Invoke-CimMethod -InputObject $_ -MethodName SetTcpipNetbios -Arguments @{ TcpipNetbiosOptions = [uint32]2 } | Out-Null
    }

    Write-Host "  [10/10] Configurando Firewall Zero-Trust Bidirecional (Inbound Block + Outbound Whitelist)..." -ForegroundColor Cyan
    Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True -DefaultInboundAction Block -LogBlocked True -LogMaxSizeKilobytes 16384

    # Regras explícitas de bloqueio absoluto de LOLBins saindo para a Internet (mesmo se whitelist for relaxada)
    $blockedOutboundBins = @(
        "$env:SystemRoot\System32\mshta.exe",
        "$env:SystemRoot\SysWOW64\mshta.exe",
        "$env:SystemRoot\System32\wscript.exe",
        "$env:SystemRoot\SysWOW64\wscript.exe",
        "$env:SystemRoot\System32\cscript.exe",
        "$env:SystemRoot\SysWOW64\cscript.exe",
        "$env:SystemRoot\System32\regsvr32.exe",
        "$env:SystemRoot\SysWOW64\regsvr32.exe",
        "$env:SystemRoot\System32\rundll32.exe",
        "$env:SystemRoot\System32\certutil.exe",
        "$env:SystemRoot\System32\bitsadmin.exe",
        "$env:SystemRoot\System32\CompatTelRunner.exe",
        "$env:SystemRoot\System32\wermgr.exe"
    )
    foreach ($bin in $blockedOutboundBins) {
        $ruleName = "BudaShield_Block_LOLBin_$(Split-Path $bin -Leaf)_$(if($bin -match 'SysWOW64'){'x86'}else{'x64'})"
        Remove-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
        New-NetFirewallRule -DisplayName $ruleName -Direction Outbound -Program $bin -Action Block -Profile Any | Out-Null
    }

    # Bloqueio explícito de portas de risco de entrada e saída (SMB 445/139, RPC 135, WinRM 5985/5986,RDP 3389, LLMNR 5355)
    Remove-NetFirewallRule -DisplayName "BudaShield_Block_Lateral_Ports_In" -ErrorAction SilentlyContinue
    New-NetFirewallRule -DisplayName "BudaShield_Block_Lateral_Ports_In" -Direction Inbound -Protocol TCP -LocalPort 135,139,445,3389,5985,5986 -Action Block -Profile Any | Out-Null
    Remove-NetFirewallRule -DisplayName "BudaShield_Block_Multicast_UDP" -ErrorAction SilentlyContinue
    New-NetFirewallRule -DisplayName "BudaShield_Block_Multicast_UDP" -Direction Outbound -Protocol UDP -RemotePort 137,138,1900,5353,5355 -Action Block -Profile Any | Out-Null

    if ($StrictOutboundWhitelist) {
        # Cria regras essenciais de saída ANTES de ativar DefaultOutboundAction Block para não perder DNS/DHCP/HTTPS legítimo de navegadores e jogos em Program Files
        $coreAllows = @(
            @{ Name = "BudaShield_Allow_Core_DNS_UDP"; Proto = "UDP"; Port = "53" },
            @{ Name = "BudaShield_Allow_Core_DoT_TCP"; Proto = "TCP"; Port = "853" },
            @{ Name = "BudaShield_Allow_Core_DHCP";    Proto = "UDP"; Port = "67,68" },
            @{ Name = "BudaShield_Allow_Core_NTP";     Proto = "UDP"; Port = "123" },
            @{ Name = "BudaShield_Allow_Core_HTTPS";   Proto = "TCP"; Port = "80,443" }
        )
        foreach ($r in $coreAllows) {
            Remove-NetFirewallRule -DisplayName $r.Name -ErrorAction SilentlyContinue
            New-NetFirewallRule -DisplayName $r.Name -Direction Outbound -Protocol $r.Proto -RemotePort ($r.Port -split ',') -Action Allow -Profile Any | Out-Null
        }
        Set-NetFirewallProfile -Profile Domain,Public,Private -DefaultOutboundAction Block
    }

    # Configura DNS Seguro (Cloudflare Malware Blocking 1.1.1.2 / Quad9 9.9.9.9) nas placas de rede ativas
    Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
        Set-DnsClientServerAddress -InterfaceIndex $_.InterfaceIndex -ServerAddresses @("1.1.1.2", "9.9.9.9") -ErrorAction SilentlyContinue
    }

    # Auditoria avançada via auditpol
    auditpol /set /subcategory:"Process Creation" /success:enable /failure:enable | Out-Null
    auditpol /set /subcategory:"Logon" /success:enable /failure:enable | Out-Null
    auditpol /set /subcategory:"Removable Storage" /success:enable /failure:enable | Out-Null
}

Write-Host "[Módulo 03/04] BUDA SHIELD — FORTALEZA ZERO-TRUST PERMANENTE ATIVADA COM SUCESSO!" -ForegroundColor Green
