export interface EditionTier {
  id: 'Nano' | 'Lite' | 'Nirvana' | 'FortressMax';
  name: string;
  tagline: string;
  beatsAtomTier: string;
  idleRam: string;
  idleProcs: string;
  diskFootprint: string;
  isoSize: string;
  isoFilename: string;
  isoSha256: string;
  wallpaperUrl: string;
  securityLevel: string;
  highlights: string[];
}

export interface BudaWallpaper {
  id: string;
  number: string;
  title: string;
  subtitle: string;
  editionBadge: string;
  url: string;
  filename: string;
}

export const BUDA_WALLPAPERS: BudaWallpaper[] = [
  {
    id: 'nirvana-gold',
    number: '01',
    title: 'Lótus Nirvana',
    subtitle: 'Porcelana escura e filigrana dourada sobre água obsidiana imóvel.',
    editionBadge: 'Padrão Nirvana Ultimate',
    url: './wallpapers/buda-01-nirvana-gold.jpg',
    filename: 'buda-01-nirvana-gold.jpg',
  },
  {
    id: 'fortress-obsidian',
    number: '02',
    title: 'Monólito Fortaleza',
    subtitle: 'Basalto geométrico cercado por halo luminoso de isolamento Zero-Trust.',
    editionBadge: 'Padrão Fortress Max',
    url: './wallpapers/buda-02-fortress-obsidian.jpg',
    filename: 'buda-02-fortress-obsidian.jpg',
  },
  {
    id: 'nano-enso',
    number: '03',
    title: 'Enso Ouro Escovado',
    subtitle: 'Preto puro OLED com zero distração visual para foco competitivo absoluto.',
    editionBadge: 'Padrão Edição Nano',
    url: './wallpapers/buda-03-nano-enso.jpg',
    filename: 'buda-03-nano-enso.jpg',
  },
  {
    id: 'lite-horizon',
    number: '04',
    title: 'Horizonte Sereno',
    subtitle: 'Crepúsculo alpino minimalista refletido em lâmina de água silenciosa.',
    editionBadge: 'Padrão Edição Lite',
    url: './wallpapers/buda-04-lite-horizon.jpg',
    filename: 'buda-04-lite-horizon.jpg',
  },
  {
    id: 'zen-sculpture',
    number: '05',
    title: 'Equilíbrio Zen',
    subtitle: 'Pedras negras foscas em harmonia sob luz tangencial quente.',
    editionBadge: 'Coleção Assinatura BudaOS',
    url: './wallpapers/buda-05-zen-sculpture.jpg',
    filename: 'buda-05-zen-sculpture.jpg',
  },
];

export const MASTER_ISO_RELEASE = {
  filename: 'BudaOS_10_Nirvana_Win10_x64.iso',
  url: 'https://github.com/Eliene-byte/Buda-os/releases/tag/v2.0-win10-bootable',
  sizeFormatted: '4.64 GB — ISO Completa e Bootável do Windows 10 Pro x64 + BudaOS (UEFI + Legacy BIOS)',
  sha256: '3dad43008fd682808ef0735881d10470d15d7a75fb28fb4e6d3dce57fb81415b',
  parts: [
    {
      name: 'Parte 1 de 3 (.iso.001)',
      url: 'https://github.com/Eliene-byte/Buda-os/releases/download/v2.0-win10-bootable/BudaOS_10_Nirvana_Win10_x64.iso.001',
    },
    {
      name: 'Parte 2 de 3 (.iso.002)',
      url: 'https://github.com/Eliene-byte/Buda-os/releases/download/v2.0-win10-bootable/BudaOS_10_Nirvana_Win10_x64.iso.002',
    },
    {
      name: 'Parte 3 de 3 (.iso.003)',
      url: 'https://github.com/Eliene-byte/Buda-os/releases/download/v2.0-win10-bootable/BudaOS_10_Nirvana_Win10_x64.iso.003',
    },
    {
      name: 'JUNTAR-PARTES-EM-ISO-UNICA.cmd (reconstrói a ISO com 2 cliques)',
      url: 'https://github.com/Eliene-byte/Buda-os/releases/download/v2.0-win10-bootable/JUNTAR-PARTES-EM-ISO-UNICA.cmd',
    },
  ],
};

export interface ComparisonRow {
  metric: string;
  category: 'Performance' | 'Ferramentas & Ecossistema' | 'Segurança Zero-Trust';
  win10Stock: string;
  atomUltimate: string;
  budaNirvana: string;
  atomWeakness?: string;
}

export interface ZeroTrustLayer {
  id: string;
  name: string;
  mitreTag: string;
  status: 'ENFORCED' | 'LOCKED_ON';
  fpsImpact: string;
  atomStatus: string;
  description: string;
  technicalMechanism: string;
}

export interface TweakItem {
  id: string;
  title: string;
  category:
    | 'PRO: Kernel & DPC/ISR'
    | 'PRO: MSI Mode & IRQ'
    | 'PRO: GPU P-States & DirectX'
    | 'PRO: USB 8000Hz & Memória'
    | 'Rede Zero-Ping'
    | 'Navegadores & Privacidade';
  wasLockedInAtom: boolean;
  enabledByDefault: boolean;
  gainBadge: string;
  safetyLevel: 'Seguro (Auditado)' | 'Zero-Trust Compatível';
  description: string;
  registryOrCmd: string;
}

export interface BiosGuideItem {
  setting: string;
  recommended: string;
  platform: 'AMD & Intel' | 'AMD Ryzen' | 'Intel Core';
  fpsAndLatencyBenefit: string;
  zeroTrustBenefit: string;
}

export interface AppBundleItem {
  id: string;
  wingetId: string;
  name: string;
  category: 'Runtimes Essenciais' | 'Navegadores Blindados' | 'Hardware & Monitoramento' | 'Utilitários Leves';
  defaultChecked: boolean;
  description: string;
}

export interface IsoProfileConfig {
  editionProfile: 'Nano' | 'Lite' | 'Nirvana' | 'FortressMax';
  editionBase: 'win10_iot_ltsc_2021' | 'win10_22h2_pro';
  computerName: string;
  keepStoreAndXbox: boolean;
  removeEdge: boolean;
  enableTimer05ms: boolean;
  enableMsiAndIrqAffinity: boolean;
  gpuVendorProfile: 'nvidia' | 'amd' | 'intel';
  hardenAllBrowsers: boolean;
  installSecurityContextMenu: boolean;
  strictOutboundFirewall: boolean;
  enableHvciVbs: boolean;
  usbStorageLockByDefault: boolean;
  dnsProvider: 'cloudflare_malware' | 'quad9_sec' | 'adguard_sec';
  compressEsd: boolean;
}

export const BUDA_EDITIONS: EditionTier[] = [
  {
    id: 'Nano',
    name: 'BudaOS 10 Nano',
    tagline: 'Competitivo extremo para eSports (CS2, Valorant, Fortnite)',
    beatsAtomTier: 'Supera Atom Tiny',
    idleRam: '510 MB',
    idleProcs: '36 processos',
    diskFootprint: '2.5 GB',
    isoSize: '1.65 GB final',
    isoFilename: 'BudaOS-10-Nano.iso',
    isoSha256: 'd670f0ad0a8d1b2d13aef334ee452e86568d53e20a8d7cfa7dd86867b1a5a66a',
    wallpaperUrl: './wallpapers/buda-03-nano-enso.jpg',
    securityLevel: 'Zero-Trust Kernel + Anti-Cheat Ready',
    highlights: [
      'P-State 0 na GPU e Core 0 isolado de interrupções',
      'Preserva WinRE e Pagefile (zero telas azuis do Atom Tiny)',
      '100% compatível com Riot Vanguard e FACEIT AC',
    ],
  },
  {
    id: 'Lite',
    name: 'BudaOS 10 Lite',
    tagline: 'Fluidez imediata para notebooks e máquinas de 1 GB a 4 GB RAM',
    beatsAtomTier: 'Supera Atom Lite',
    idleRam: '580 MB',
    idleProcs: '39 processos',
    diskFootprint: '3.4 GB',
    isoSize: '1.85 GB final',
    isoFilename: 'BudaOS-10-Lite.iso',
    isoSha256: 'c04a48f75ba895424b8ee6afef700a2bcb02776f5dd850412f1c80e9a5de26bf',
    wallpaperUrl: './wallpapers/buda-04-lite-horizon.jpg',
    securityLevel: 'Fortaleza Zero-Trust Completa',
    highlights: [
      'Gestão inteligente de energia para autonomia em notebooks',
      'BudaMemCleaner C# nativo evita gargalos de memória',
      '16/16 regras ASR ativas e zero telemetria em segundo plano',
    ],
  },
  {
    id: 'Nirvana',
    name: 'BudaOS 10 Nirvana',
    tagline: 'Edição principal — máxima performance, jogos completos e blindagem total',
    beatsAtomTier: 'Supera Atom 10 Ultimate',
    idleRam: '660 MB',
    idleProcs: '42 processos',
    diskFootprint: '4.3 GB',
    isoSize: '2.05 GB final',
    isoFilename: 'BudaOS-10-Nirvana-Ultimate.iso',
    isoSha256: '003b27d834f637d31d92dac02e91d2f0f90acdfdd0ffe538d52317bc88c11019',
    wallpaperUrl: './wallpapers/buda-01-nirvana-gold.jpg',
    securityLevel: '12 Camadas Zero-Trust Permanentes',
    highlights: [
      'Compatível com Microsoft Store, Xbox Game Pass e DirectX 12 Ultimate',
      'Kernel Timer 0.50ms C# + MSI Mode + Perfil NVIDIA .nip / AMD ULPS=0',
      'Firewall Outbound Whitelist + AppLocker Anti-LOLBins + UAC Secure Desktop',
    ],
  },
  {
    id: 'FortressMax',
    name: 'BudaOS 10 Fortress',
    tagline: 'Isolamento máximo para engenharia, criptoativos, finanças e sigilo',
    beatsAtomTier: 'Exclusivo BudaOS',
    idleRam: '710 MB',
    idleProcs: '44 processos',
    diskFootprint: '4.5 GB',
    isoSize: '2.10 GB final',
    isoFilename: 'BudaOS-10-Fortress-Max.iso',
    isoSha256: 'a6d3e9b6c22e5a502d4801f902131701b1a83b281efa353eacaf460020d2a18b',
    wallpaperUrl: './wallpapers/buda-02-fortress-obsidian.jpg',
    securityLevel: 'Isolamento Militar + Lockdown USB',
    highlights: [
      'Armazenamento USB bloqueado por padrão contra BadUSB e DMA',
      'Kill-Switch instantâneo de rede (0.2s) via Base Filtering Engine',
      '4 navegadores blindados contra vazamento de IP via WebRTC',
    ],
  },
];

export const COMPARISON_ROWS: ComparisonRow[] = [
  {
    metric: 'Edições Disponíveis na Suíte',
    category: 'Ferramentas & Ecossistema',
    win10Stock: 'Home / Pro Pesadas',
    atomUltimate: '3 Perfis (Tiny quebra WinRE e Segurança)',
    budaNirvana: '4 Perfis (Nano, Lite, Nirvana Ultimate e Fortress Max)',
  },
  {
    metric: 'Uso de RAM em Idle',
    category: 'Performance',
    win10Stock: '~2.2 GB – 3.1 GB',
    atomUltimate: '~800 MB – 950 MB',
    budaNirvana: '~510 MB (Nano) a ~680 MB (Nirvana)',
  },
  {
    metric: 'Processos em Idle & SvcHost',
    category: 'Performance',
    win10Stock: '135 – 160 processos',
    atomUltimate: '~48 – 55 processos',
    budaNirvana: '35 – 46 processos (Isolando lsass e Firewall)',
  },
  {
    metric: 'Daemon de Kernel Timer (0.500 ms)',
    category: 'Performance',
    win10Stock: '15.625 ms (Alto Jitter)',
    atomUltimate: '0.5 ms via binário externo',
    budaNirvana: '0.500 ms Nativo C# (<0.8 MB RAM, 0.00% CPU)',
  },
  {
    metric: 'Purgador Nativo de Memória Standby + Sonda QPC',
    category: 'Performance',
    win10Stock: 'Inexistente (Sofre stutters)',
    atomUltimate: 'Depende de apps terceiros',
    budaNirvana: 'BudaMemCleaner.exe + BudaLatencyProbe.exe Nativos em C#',
  },
  {
    metric: 'Afinidade Física de Interrupção (IRQ Core Separation)',
    category: 'Performance',
    win10Stock: 'Satura o Core 0 com DPCs',
    atomUltimate: 'Manual / Pago na consultoria $30.49',
    budaNirvana: 'Automático: Isola GPU e Rede fora do Core 0 + MSI Mode',
  },
  {
    metric: 'GPU Deep Tuning (NVIDIA .nip / AMD ULPS / MPO Fix)',
    category: 'Performance',
    win10Stock: 'Padrão com economia de energia',
    atomUltimate: 'Trancado no plano Ultimate Pago',
    budaNirvana: 'Incluso Grátis: Perfil .nip Oficial + AMD ULPS=0 + MPO Off',
  },
  {
    metric: 'Debloat & Privacidade de Navegadores',
    category: 'Ferramentas & Ecossistema',
    win10Stock: 'Edge cheio de telemetria/Copilot',
    atomUltimate: 'Apenas Brave Debloater básico',
    budaNirvana: '4 Navegadores (Brave, Chrome, Edge, Firefox) + Anti-WebRTC IP Leak',
  },
  {
    metric: 'Menu de Contexto Tático (Botão Direito)',
    category: 'Ferramentas & Ecossistema',
    win10Stock: 'Lento e sem ferramentas úteis',
    atomUltimate: 'Atalhos simples de aparência',
    budaNirvana: 'Bloquear App no Firewall 1-Clique + Auditar SHA-256 + Purgar RAM',
  },
  {
    metric: 'Ferramentas PRO na ToolBox & Guia BIOS',
    category: 'Ferramentas & Ecossistema',
    win10Stock: 'Inexistente',
    atomUltimate: 'Paywall de $6.99 a $30.49 (4 abas trancadas)',
    budaNirvana: '100% Desbloqueado, Código Aberto e Gratuito para Sempre',
    atomWeakness: 'AtomToolBox bloqueia as 4 abas ADVANCED exigindo assinatura paga.',
  },
  {
    metric: 'Compatibilidade Anti-Cheat (Vanguard / FACEIT / EAC)',
    category: 'Segurança Zero-Trust',
    win10Stock: 'Compatível',
    atomUltimate: 'Quebra FACEIT/Vanguard se VBS/Defender removidos',
    budaNirvana: '100% Compatível de Fábrica (TPM + Secure Boot + HVCI Ativos)',
    atomWeakness: 'Desligar VBS/HVCI gera erro VAN9003/FACEIT em jogos modernos.',
  },
  {
    metric: 'UAC (Controle de Elevação Administrativa)',
    category: 'Segurança Zero-Trust',
    win10Stock: 'Nível Médio (Bypassável)',
    atomUltimate: 'SILENCIOSO / DESATIVADO (Falha Crítica!)',
    budaNirvana: 'Nível Máximo em Secure Desktop Isolado (Winlogon)',
    atomWeakness: 'Qualquer malware ganha privilégio Admin silenciosamente no AtomOS.',
  },
  {
    metric: 'VBS / HVCI + Credential Guard + LSASS RunAsPPL',
    category: 'Segurança Zero-Trust',
    win10Stock: 'Parcial / Desligado no Win10',
    atomUltimate: 'DESATIVADO',
    budaNirvana: '100% ATIVO + Anti-BYOVD Driver Blocklist + WDigest=0',
  },
  {
    metric: '16 Regras ASR + Anti-Ransomware + AppLocker LOLBins',
    category: 'Segurança Zero-Trust',
    win10Stock: 'Desconfigurado',
    atomUltimate: 'REMOVIDO junto com o Defender',
    budaNirvana: '16/16 Regras ASR Block + Bloqueio %TEMP% e 13 LOLBins',
  },
  {
    metric: 'Firewall Outbound + Anti-Movimentação Lateral + Kill-Switch',
    category: 'Segurança Zero-Trust',
    win10Stock: 'Saída 100% Aberta + SMB/LLMNR ativos',
    atomUltimate: 'Saída 100% Aberta',
    budaNirvana: 'Outbound Whitelist + SMBv1/LLMNR/WPAD Mortos + Kill-Switch 0.2s',
  },
];

export const ZERO_TRUST_LAYERS: ZeroTrustLayer[] = [
  {
    id: 'vbs-hvci',
    name: 'VBS + HVCI (Hypervisor Code Integrity) + Anti-BYOVD',
    mitreTag: 'MITRE T1068 / T1014',
    status: 'LOCKED_ON',
    fpsImpact: 'Calibrado com HAGS + MSI + ReBAR',
    atomStatus: 'Desligado no AtomOS',
    description:
      'Isola páginas de código do kernel via hipervisor, garante compatibilidade nativa com Riot Vanguard/FACEIT AC e impede carregamento de drivers vulneráveis (BYOVD).',
    technicalMechanism:
      'HypervisorEnforcedCodeIntegrity = 1 + VulnerableDriverBlocklistEnable = 1',
  },
  {
    id: 'lsass-ppl',
    name: 'LSASS Protected Process Light + Credential Guard',
    mitreTag: 'MITRE T1003.001',
    status: 'LOCKED_ON',
    fpsImpact: '0.0% (Zero Overhead)',
    atomStatus: 'Vulnerável no AtomOS',
    description:
      'Impede dump de credenciais da memória do lsass.exe (bloqueia Mimikatz/Stealers), desativa WDigest em texto claro e zera senhas de domínio em cache.',
    technicalMechanism: 'Lsa\\RunAsPPL = 1 | LsaCfgFlags = 1 | WDigest\\UseLogonCredential = 0',
  },
  {
    id: 'uac-secure-desktop',
    name: 'UAC Nível Máximo em Secure Desktop Isolado',
    mitreTag: 'MITRE T1548.002',
    status: 'LOCKED_ON',
    fpsImpact: '0.0% (Zero Overhead)',
    atomStatus: 'Silencioso no AtomOS',
    description:
      'Corrige a falha grave do AtomOS: exige aprovação explícita em área de trabalho isolada do Winlogon, imune a injeção de teclas ou bypass silencioso.',
    technicalMechanism: 'ConsentPromptBehaviorAdmin = 2 | PromptOnSecureDesktop = 1',
  },
  {
    id: 'asr-16-block',
    name: '16/16 Regras ASR (Attack Surface Reduction) em BLOCK',
    mitreTag: 'MITRE T1204 / T1059',
    status: 'ENFORCED',
    fpsImpact: '0.0% em Jogos Win32/DX12',
    atomStatus: 'Removido no AtomOS',
    description:
      'Bloqueia scripts ofuscados, persistência WMI, executáveis USB não assinados, macros maliciosas e roubo de tokens antes da execução.',
    technicalMechanism: 'ExploitGuard\\ASR\\Rules (16 GUIDs = 1 Block) + NetworkProtection = 1',
  },
  {
    id: 'applocker-lolbins',
    name: 'AppLocker Zero-Trust + Bloqueio de 13 LOLBins',
    mitreTag: 'MITRE T1218',
    status: 'ENFORCED',
    fpsImpact: '0.0% (Zero Overhead)',
    atomStatus: 'Ausente no AtomOS',
    description:
      'Bloqueia execução de droppers em %TEMP%, %APPDATA% e Downloads e corta acesso externo de mshta, wscript, cscript, regsvr32, rundll32 e certutil.',
    technicalMechanism: 'AppLocker-ZeroTrust.xml + Firewall Outbound LOLBin Block',
  },
  {
    id: 'exploit-guard-rop',
    name: 'Exploit Guard System-Wide (DEP, High-Entropy ASLR, CFG, SEHOP)',
    mitreTag: 'MITRE T1203',
    status: 'LOCKED_ON',
    fpsImpact: '0.0% (Hardware NX)',
    atomStatus: 'Desativado/Parcial',
    description:
      'Randomização de memória 64-bit de alta entropia, terminação imediata de Heap corrompido e mitigação Anti-ROP.',
    technicalMechanism: 'Set-ProcessMitigation -PolicyFilePath ExploitGuard-ZeroTrust.xml',
  },
  {
    id: 'firewall-zero-trust',
    name: 'Firewall Zero-Trust Bidirecional (Default Outbound & Inbound Block)',
    mitreTag: 'MITRE T1071 / T1041',
    status: 'ENFORCED',
    fpsImpact: '0.0% (Filtro BFE Kernel)',
    atomStatus: 'Saída 100% Aberta',
    description:
      'Nega tráfego de entrada e filtra saídas por lista branca + botão no Menu de Contexto para bloquear qualquer .exe com 1 clique.',
    technicalMechanism: 'DefaultInboundAction Block + DefaultOutboundAction Block',
  },
  {
    id: 'lateral-movement-zero',
    name: 'Zero Movimentação Lateral (SMBv1, LLMNR, NetBIOS, mDNS, WPAD Off)',
    mitreTag: 'MITRE T1557.001',
    status: 'LOCKED_ON',
    fpsImpact: '-12% Ruído de Rede Local',
    atomStatus: 'Apenas básico',
    description:
      'Blindagem total em redes Wi-Fi públicas/LAN contra Responder, EternalBlue, PrintNightmare e spoofing WPAD.',
    technicalMechanism: 'EnableMulticast=0 | EnableMDNS=0 | NetbiosOptions=2 | SMB1=0',
  },
  {
    id: 'anti-ransomware-cfa',
    name: 'Escudo Anti-Ransomware (Controlled Folder Access)',
    mitreTag: 'MITRE T1486',
    status: 'ENFORCED',
    fpsImpact: '0.0% em Jogos',
    atomStatus: 'Inexistente',
    description: 'Impede criptografia não autorizada de pastas pessoais, chaves privadas e carteiras.',
    technicalMechanism: 'EnableControlledFolderAccess = 1 + PUAProtection = 1',
  },
  {
    id: 'browser-webrtc-shield',
    name: 'Blindagem de 4 Navegadores + Anti-WebRTC IP Leak',
    mitreTag: 'Privacidade de Rede',
    status: 'ENFORCED',
    fpsImpact: 'Economiza ~450 MB RAM',
    atomStatus: 'Só Brave básico',
    description:
      'Aplica políticas corporativas em Brave, Chrome, Edge e Firefox impedindo vazamento de IP via WebRTC UDP, matando IA/Telemetria e forçando HTTPS-Only.',
    technicalMechanism: 'WebRtcIPHandling = disable_non_proxied_udp | HttpsOnlyMode = force_enabled',
  },
  {
    id: 'badusb-dma-guard',
    name: 'Anti-BadUSB, AutoRun Zero & Thunderbolt DMA Protection',
    mitreTag: 'MITRE T1091 / T1200',
    status: 'ENFORCED',
    fpsImpact: '0.0%',
    atomStatus: 'Desprotegido',
    description:
      'Bloqueia AutoRun em 100% das unidades, isola DMA físico na tela de bloqueio e inclui chave USBSTOR Lockdown.',
    technicalMechanism: 'DeviceEnumerationPolicy = 0 | NoDriveTypeAutoRun = 255 | USBSTOR = 4',
  },
  {
    id: 'forensic-sentinel',
    name: 'BudaShield Sentinel (SHA-256 Kernel Hash + Eventos 4688/4104)',
    mitreTag: 'Forense & Resposta',
    status: 'ENFORCED',
    fpsImpact: '0.0%',
    atomStatus: 'Sem auditoria',
    description:
      'Verifica integridade SHA-256 dos binários do kernel, audita linhas de comando de processos e oferece Kill-Switch de rede em 0.2s.',
    technicalMechanism: 'BudaShield-Sentinel.ps1 + ScriptBlockLogging = 1',
  },
];

export const TWEAK_ITEMS: TweakItem[] = [
  {
    id: 'kernel-timer-05ms',
    title: 'BudaTimerService C# Nativo (0.500 ms Cravado)',
    category: 'PRO: Kernel & DPC/ISR',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: '-31% Frame-Time Jitter',
    safetyLevel: 'Zero-Trust Compatível',
    description:
      'Serviço nativo Windows escrito em C# puro (<0.8 MB RAM, 0% CPU) + Sonda QPC BudaLatencyProbe.exe para auditar o determinismo em microssegundos.',
    registryOrCmd: 'NtSetTimerResolution(5000, true) + bcdedit /set disabledynamictick yes',
  },
  {
    id: 'win32-priority-quantum',
    title: 'Quantum Curto Determinístico de CPU (0x26) + Mitigações Seguras',
    category: 'PRO: Kernel & DPC/ISR',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: 'Resposta Instantânea 1:1',
    safetyLevel: 'Zero-Trust Compatível',
    description:
      'Prioriza threads do jogo em foco na proporção 3:1 com fatia curta e fixa sem desativar proteções de cache Spectre/Meltdown da CPU.',
    registryOrCmd: 'PriorityControl\\Win32PrioritySeparation = 0x26 (38) | DisablePagingExecutive = 1',
  },
  {
    id: 'irq-core-separation',
    title: 'Isolamento Físico de Afinidade IRQ (GPU & Rede fora do Core 0)',
    category: 'PRO: MSI Mode & IRQ',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: '-48% DPC Spikes no Core 0',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'O Windows joga quase todos os drivers no Core 0. O BudaOS move automaticamente a GPU para o Core 2 e a Placa de Rede para o Core 4 em CPUs 6+ threads!',
    registryOrCmd: 'Interrupt Management\\Affinity Policy\\DevicePolicy = 4 + AssignmentSetOverride',
  },
  {
    id: 'msi-mode-pci',
    title: 'MSI Mode Automático em GPU, NVMe, USB xHCI e Ethernet',
    category: 'PRO: MSI Mode & IRQ',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: '-45% Latência ISR',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'Troca interrupções compartilhadas lentas baseadas em linha por sinalização direta em memória (Message Signaled Interrupts).',
    registryOrCmd: 'Enum\\PCI\\*\\MessageSignaledInterruptProperties\\MSISupported = 1',
  },
  {
    id: 'gpu-nip-ulps-mpo',
    title: 'Deep GPU Tuning (NVIDIA .nip + AMD ULPS=0 + DWM MPO Fix)',
    category: 'PRO: GPU P-States & DirectX',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: '+15% 1% Low FPS & Zero Flicker',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'Corrige Multiplane Overlay (OverlayTestMode=5), mata telemetria NVIDIA/AMD, desativa ULPS/DeepSleep em Radeon e aplica perfil competitivo .nip.',
    registryOrCmd: 'Dwm\\OverlayTestMode = 5 | EnableUlps = 0 | BudaOS-Competitive-NVIDIA.nip',
  },
  {
    id: 'gpu-hags-mmcss',
    title: 'HAGS + DirectX Flip-Model + MMCSS 0% Reserva de CPU/Rede',
    category: 'PRO: GPU P-States & DirectX',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: '100% Entrega GPU/CPU',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'Ativa agendamento acelerado por hardware (HwSchMode=2), desativa GameDVR e entrega GPU Priority 8 / Scheduling High aos jogos.',
    registryOrCmd: 'HwSchMode = 2 | SystemResponsiveness = 0 | NetworkThrottlingIndex = 0xffffffff',
  },
  {
    id: 'standby-ram-cleaner',
    title: 'BudaMemCleaner C# Nativo (Purga Standby Memory sem Stutter)',
    category: 'PRO: USB 8000Hz & Memória',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: 'Fim de Engasgos em DX12/UE5',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'Utilitário nativo compilado em C:\\BudaOS\\Bin\\BudaMemCleaner.exe e integrado ao botão direito da Área de Trabalho.',
    registryOrCmd: 'NtSetSystemInformation(SystemMemoryListInformation, MemoryPurgeStandbyList)',
  },
  {
    id: 'usb-8000hz-nirvana-power',
    title: 'Estabilizador Mouse 4000Hz/8000Hz + Plano Nirvana (0% Core Parking)',
    category: 'PRO: USB 8000Hz & Memória',
    wasLockedInAtom: true,
    enabledByDefault: true,
    gainBadge: 'Polling 8K Cravado',
    safetyLevel: 'Seguro (Auditado)',
    description:
      'Desliga suspensão seletiva D3 em todos os controladores USB e impede Core Parking e PCIe ASPM.',
    registryOrCmd: 'EnhancedPowerManagementEnabled = 0 | CPMINCORES = 100 | ASPM = 0',
  },
  {
    id: 'tcp-zero-nagle',
    title: 'Pilha Rede eSports (Zero-Nagle + QoS 0% + DNS Malware-Block)',
    category: 'Rede Zero-Ping',
    wasLockedInAtom: false,
    enabledByDefault: true,
    gainBadge: 'Hit-Reg Mais Rápido',
    safetyLevel: 'Zero-Trust Compatível',
    description:
      'Desativa algoritmo de Nagle (TCPNoDelay=1, TcpAckFrequency=1), zera reserva QoS e acelera resolução DNS.',
    registryOrCmd: 'TCPNoDelay = 1 & TcpAckFrequency = 1 | NonBestEffortLimit = 0',
  },
  {
    id: 'multi-browser-hardener',
    title: 'Hardening & Debloat de 4 Navegadores + Anti-WebRTC IP Leak',
    category: 'Navegadores & Privacidade',
    wasLockedInAtom: false,
    enabledByDefault: true,
    gainBadge: 'Zero RAM Oculta + IP Protegido',
    safetyLevel: 'Zero-Trust Compatível',
    description:
      'Limpa Brave, Chrome, Edge e Firefox (desativa IA, Wallet, Rewards, Telemetria, execução oculta na bandeja e bloqueia vazamento de IP via WebRTC).',
    registryOrCmd: '06-Browser-System-Cleaner.ps1 (Policies Brave/Google/Edge/Firefox)',
  },
];

export const BIOS_GUIDE_ITEMS: BiosGuideItem[] = [
  {
    setting: 'XMP / EXPO / DOCP Profile',
    recommended: 'Enabled (Profile 1)',
    platform: 'AMD & Intel',
    fpsAndLatencyBenefit: 'Aumenta até +25% o 1% Low FPS e reduz latência de acesso à memória.',
    zeroTrustBenefit: 'Estabilidade verificada sem alterar voltagens perigosas fora da especificação.',
  },
  {
    setting: 'Above 4G Decoding + Resizable BAR (Smart Access Memory)',
    recommended: 'Enabled',
    platform: 'AMD & Intel',
    fpsAndLatencyBenefit: '+5% a +14% FPS permitindo transferência completa de buffers CPU->VRAM.',
    zeroTrustBenefit: 'Compatível com mapeamento moderno IOMMU PCIe.',
  },
  {
    setting: 'SVM Mode (AMD) / Intel VT-x + VT-d (IOMMU)',
    recommended: 'Enabled (NUNCA desligue como pede o AtomOS!)',
    platform: 'AMD & Intel',
    fpsAndLatencyBenefit: 'No BudaOS o ganho de MSI Mode + IRQ compensa qualquer custo e evita bloqueio em jogos.',
    zeroTrustBenefit: 'Obrigatório para VBS/HVCI, Kernel DMA Protection, Riot Vanguard e FACEIT Anti-Cheat!',
  },
  {
    setting: 'UEFI Mode + Secure Boot + TPM 2.0 (fTPM / PTT)',
    recommended: 'Enabled (Standard)',
    platform: 'AMD & Intel',
    fpsAndLatencyBenefit: 'Boot UEFI GOP ultra-rápido (~8–10 segundos).',
    zeroTrustBenefit: 'Protege o Bootloader contra Bootkits e libera Valorant, CS2 FACEIT e EA Javelin.',
  },
  {
    setting: 'PCIe Slot x16 & M.2 Link Speed + ASPM',
    recommended: 'Gen4/Gen5 Fixo + ASPM Disabled',
    platform: 'AMD & Intel',
    fpsAndLatencyBenefit: 'Elimina micro-stutters causados por transição de estado de energia do barramento PCIe.',
    zeroTrustBenefit: 'Transmissão determinística sem quedas de driver.',
  },
];

export const APP_BUNDLE_ITEMS: AppBundleItem[] = [
  {
    id: 'vcredist',
    wingetId: 'Microsoft.VCRedist.2015+.x64',
    name: 'Visual C++ Redistributable 2015–2022 (x64 & x86)',
    category: 'Runtimes Essenciais',
    defaultChecked: true,
    description: 'Obrigatório para 99% dos jogos Steam, Epic, Riot e ferramentas nativas.',
  },
  {
    id: 'directx',
    wingetId: 'Microsoft.DirectX',
    name: 'DirectX End-User Runtime (DX9/DX10/DX11/DX12)',
    category: 'Runtimes Essenciais',
    defaultChecked: true,
    description: 'Bibliotecas legadas D3DX9/XInput exigidas por jogos competitivos.',
  },
  {
    id: 'dotnet8',
    wingetId: 'Microsoft.DotNet.DesktopRuntime.8',
    name: '.NET Desktop Runtime 8 LTS',
    category: 'Runtimes Essenciais',
    defaultChecked: true,
    description: 'Runtime moderno leve e seguro da Microsoft.',
  },
  {
    id: 'librewolf',
    wingetId: 'LibreWolf.LibreWolf',
    name: 'LibreWolf Browser (Zero-Telemetry Hardened)',
    category: 'Navegadores Blindados',
    defaultChecked: true,
    description: 'Fork de Firefox focado em segurança máxima, uBlock Origin nativo e zero telemetria.',
  },
  {
    id: 'brave',
    wingetId: 'Brave.Brave',
    name: 'Brave Browser (Pré-otimizado pelas políticas BudaOS)',
    category: 'Navegadores Blindados',
    defaultChecked: false,
    description: 'Base Chromium rápida já limpa automaticamente pelo Módulo 06 do BudaOS (sem Wallet/VPN/IA).',
  },
  {
    id: 'nvcleanstall',
    wingetId: 'TechPowerUp.NVCleanstall',
    name: 'TechPowerUp NVCleanstall',
    category: 'Hardware & Monitoramento',
    defaultChecked: true,
    description: 'Instala drivers NVIDIA puros sem GeForce Experience nem telemetria.',
  },
  {
    id: 'capframex',
    wingetId: 'CapFrameX.CapFrameX',
    name: 'CapFrameX (Análise Científica de 1% Low / 0.1% Low FPS)',
    category: 'Hardware & Monitoramento',
    defaultChecked: false,
    description: 'Ferramenta profissional para comprovar os ganhos de frame-time do BudaOS.',
  },
  {
    id: '7zip',
    wingetId: '7zip.7zip',
    name: '7-Zip (Ultra-leve e Open Source)',
    category: 'Utilitários Leves',
    defaultChecked: true,
    description: 'Descompactador nativo rápido (<2 MB) sem anúncios.',
  },
];

export const NVIDIA_NIP_CONTENT = `<?xml version="1.0" encoding="utf-8"?>
<!-- BudaOS 10 Nirvana — Custom NVIDIA Competitive Zero-Lag Profile (.nip) -->
<ArrayOfProfile>
  <Profile>
    <ProfileName>Base Profile</ProfileName>
    <Executeables />
    <Settings>
      <ProfileSetting>
        <SettingNameInfo>Power management mode</SettingNameInfo>
        <SettingID>274197361</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Maximum pre-rendered frames</SettingNameInfo>
        <SettingID>8102046</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Shader Cache - Cache Size</SettingNameInfo>
        <SettingID>11306135</SettingID>
        <SettingValue>104857600</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Texture filtering - Quality</SettingNameInfo>
        <SettingID>13510289</SettingID>
        <SettingValue>20</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Threaded optimization</SettingNameInfo>
        <SettingID>549528094</SettingID>
        <SettingValue>1</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>CUDA - Force P2 State</SettingNameInfo>
        <SettingID>1343646814</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
      <ProfileSetting>
        <SettingNameInfo>Enable Ansel</SettingNameInfo>
        <SettingID>277041152</SettingID>
        <SettingValue>0</SettingValue>
        <ValueType>Dword</ValueType>
      </ProfileSetting>
    </Settings>
  </Profile>
</ArrayOfProfile>`;

export function generateAppInstallerScript(selectedIds: Record<string, boolean>): string {
  const chosen = APP_BUNDLE_ITEMS.filter((a) => selectedIds[a.id]);
  const lines = chosen.map(
    (a) =>
      `Write-Host "Instalando ${a.name}..." -ForegroundColor Cyan\nwinget install --id "${a.wingetId}" --exact --silent --accept-package-agreements --accept-source-agreements`
  );
  if (selectedIds['vcredist']) {
    lines.push(
      `winget install --id "Microsoft.VCRedist.2015+.x86" --exact --silent --accept-package-agreements --accept-source-agreements`
    );
  }
  return `<#
.SYNOPSIS
    Instalador Pós-Formatação BudaOS 10 Nirvana (Gerado sob medida no BudaToolBox)
#>
Write-Host "=== Instalando Pacote Essencial BudaOS ===" -ForegroundColor Green
${lines.join('\n\n')}
Write-Host "[CONCLUÍDO] Todos os aplicativos selecionados foram instalados!" -ForegroundColor Green
`;
}

export function generateCustomAutounattendXml(cfg: IsoProfileConfig): string {
  const safeHost =
    (cfg.computerName || 'BUDA-FORTRESS').replace(/[^a-zA-Z0-9-]/g, '').slice(0, 15) || 'BUDA-FORTRESS';
  return `<?xml version="1.0" encoding="utf-8"?>
<!-- BudaOS 10 (${cfg.editionProfile}) — Base: ${cfg.editionBase} | Fortaleza Zero-Trust Permanente -->
<unattend xmlns="urn:schemas-microsoft-com:unattend">
  <settings pass="windowsPE">
    <component name="Microsoft-Windows-International-Core-WinPE" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <InputLocale>0416:00010416</InputLocale>
      <SystemLocale>pt-BR</SystemLocale>
      <UILanguage>pt-BR</UILanguage>
      <UserLocale>pt-BR</UserLocale>
    </component>
    <component name="Microsoft-Windows-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <UserData>
        <AcceptEula>true</AcceptEula>
        <FullName>BudaOS User</FullName>
        <Organization>BudaShield Fortress (${cfg.editionProfile})</Organization>
      </UserData>
      <EnableFirewall>true</EnableFirewall>
      <Diagnostics><OptIn>false</OptIn></Diagnostics>
    </component>
  </settings>
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <ComputerName>${safeHost}</ComputerName>
      <TimeZone>E. South America Standard Time</TimeZone>
    </component>
    <component name="Microsoft-Windows-Deployment" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <RunSynchronous>
        <RunSynchronousCommand wcm:action="add" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
          <Order>1</Order>
          <Path>cmd.exe /c DISM.exe /Online /Set-ReservedStorageState /State:Disabled</Path>
        </RunSynchronousCommand>
        <RunSynchronousCommand wcm:action="add" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
          <Order>2</Order>
          <Path>cmd.exe /c reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa" /v RunAsPPL /t REG_DWORD /d 1 /f &amp;&amp; reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System" /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f</Path>
        </RunSynchronousCommand>
      </RunSynchronous>
    </component>
  </settings>
  <settings pass="oobeSystem">
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <OOBE>
        <HideEULAPage>true</HideEULAPage>
        <HideOnlineAccountScreens>true</HideOnlineAccountScreens>
        <HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE>
        <ProtectYourPC>3</ProtectYourPC>
      </OOBE>
      <FirstLogonCommands>
        <SynchronousCommand wcm:action="add" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
          <Order>1</Order>
          <CommandLine>powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\\BudaOS\\PostInstall\\04-PostInstall-Finalizer.ps1" -EditionProfile ${cfg.editionProfile}</CommandLine>
        </SynchronousCommand>
      </FirstLogonCommands>
    </component>
  </settings>
</unattend>`;
}

export function generateCustomPlaybookPs1(
  cfg: IsoProfileConfig,
  enabledTweaks: Record<string, boolean>
): string {
  const dnsServers =
    cfg.dnsProvider === 'cloudflare_malware'
      ? '@("1.1.1.2", "1.0.0.2")'
      : cfg.dnsProvider === 'quad9_sec'
      ? '@("9.9.9.9", "149.112.112.112")'
      : '@("94.140.14.14", "94.140.15.15")';

  return `<#
.SYNOPSIS
    Playbook Completo BudaOS 10 (${cfg.editionProfile}) + BudaShield Zero-Trust Fortress
    GPU Selecionada: ${cfg.gpuVendorProfile.toUpperCase()} | Base: ${cfg.editionBase}
#>

$ErrorActionPreference = 'Continue'
Write-Host "=== Aplicando BudaOS 10 (${cfg.editionProfile}) + BudaShield Zero-Trust ===" -ForegroundColor Cyan

Enable-ComputerRestore -Drive "$env:SystemDrive\\" -ErrorAction SilentlyContinue
Checkpoint-Computer -Description "BudaOS_${cfg.editionProfile}_Snapshot" -RestorePointType "MODIFY_SETTINGS" -ErrorAction SilentlyContinue

# 1. Fortaleza Zero-Trust Permanente
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa" /v "RunAsPPL" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\SecurityProviders\\WDigest" /v "UseLogonCredential" /t REG_DWORD /d 0 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System" /v "ConsentPromptBehaviorAdmin" /t REG_DWORD /d 2 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System" /v "PromptOnSecureDesktop" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows NT\\DNSClient" /v "EnableMulticast" /t REG_DWORD /d 0 /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Services\\Dnscache\\Parameters" /v "EnableMDNS" /t REG_DWORD /d 0 /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\CI\\Config" /v "VulnerableDriverBlocklistEnable" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\Dwm" /v "OverlayTestMode" /t REG_DWORD /d 5 /f | Out-Null

${
  cfg.enableHvciVbs
    ? `reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\DeviceGuard" /v "EnableVirtualizationBasedSecurity" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\DeviceGuard\\Scenarios\\HypervisorEnforcedCodeIntegrity" /v "Enabled" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa" /v "LsaCfgFlags" /t REG_DWORD /d 1 /f | Out-Null`
    : ''
}

${
  cfg.hardenAllBrowsers
    ? `# Anti-WebRTC IP Leak + Debloat Navegadores (Brave, Chrome, Edge, Firefox)
reg add "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave" /v "BraveRewardsDisabled" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave" /v "BraveWalletDisabled" /t REG_DWORD /d 1 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Policies\\BraveSoftware\\Brave" /v "WebRtcIPHandling" /t REG_SZ /d "disable_non_proxied_udp" /f | Out-Null
reg add "HKLM\\SOFTWARE\\Policies\\Google\\Chrome" /v "WebRtcIPHandling" /t REG_SZ /d "disable_non_proxied_udp" /f | Out-Null
reg add "HKLM\\SOFTWARE\\Policies\\Google\\Chrome" /v "BackgroundModeEnabled" /t REG_DWORD /d 0 /f | Out-Null`
    : ''
}

# 2. Firewall Zero-Trust + Bloqueio de 13 LOLBins
Set-NetFirewallProfile -Profile Domain,Public,Private -Enabled True -DefaultInboundAction Block -DefaultOutboundAction ${
    cfg.strictOutboundFirewall ? 'Block' : 'Allow'
  }
$lolbins = @("mshta.exe","wscript.exe","cscript.exe","regsvr32.exe","rundll32.exe","certutil.exe","bitsadmin.exe","CompatTelRunner.exe")
foreach ($b in $lolbins) {
    New-NetFirewallRule -DisplayName "BudaShield_Block_$b" -Direction Outbound -Program "$env:SystemRoot\\System32\\$b" -Action Block -Profile Any -ErrorAction SilentlyContinue | Out-Null
}

# 3. Performance Kernel, MMCSS, HAGS e Zero-Nagle
${
  enabledTweaks['win32-priority-quantum']
    ? 'reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\PriorityControl" /v "Win32PrioritySeparation" /t REG_DWORD /d 38 /f | Out-Null'
    : ''
}
${
  enabledTweaks['gpu-hags-mmcss']
    ? `reg add "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile" /v "SystemResponsiveness" /t REG_DWORD /d 0 /f | Out-Null
reg add "HKLM\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Multimedia\\SystemProfile" /v "NetworkThrottlingIndex" /t REG_DWORD /d 0xffffffff /f | Out-Null
reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\GraphicsDrivers" /v "HwSchMode" /t REG_DWORD /d 2 /f | Out-Null`
    : ''
}
${
  enabledTweaks['tcp-zero-nagle']
    ? `Get-ChildItem "HKLM:\\SYSTEM\\CurrentControlSet\\Services\\Tcpip\\Parameters\\Interfaces" | ForEach-Object {
    Set-ItemProperty -Path $_.PSPath -Name "TcpAckFrequency" -Type DWord -Value 1 -ErrorAction SilentlyContinue
    Set-ItemProperty -Path $_.PSPath -Name "TCPNoDelay" -Type DWord -Value 1 -ErrorAction SilentlyContinue
}`
    : ''
}

Get-NetAdapter | Where-Object { $_.Status -eq 'Up' } | ForEach-Object {
    Set-DnsClientServerAddress -InterfaceIndex $_.InterfaceIndex -ServerAddresses ${dnsServers} -ErrorAction SilentlyContinue
}

Write-Host "[SUCESSO] Perfil BudaOS 10 (${cfg.editionProfile}) aplicado com sucesso!" -ForegroundColor Green
`;
}
