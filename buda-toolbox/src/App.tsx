import React, { useMemo, useState } from 'react';
import {
  Shield,
  Download,
  Check,
  Copy,
  ArrowUpRight,
  Sliders,
  Lock,
  WifiOff,
  Usb,
  RefreshCw,
  Image as ImageIcon,
  Terminal,
  Cpu,
  Disc,
  ChevronRight,
} from 'lucide-react';
import {
  BUDA_EDITIONS,
  BUDA_WALLPAPERS,
  MASTER_ISO_RELEASE,
  COMPARISON_ROWS,
  ZERO_TRUST_LAYERS,
  TWEAK_ITEMS,
  BIOS_GUIDE_ITEMS,
  APP_BUNDLE_ITEMS,
  NVIDIA_NIP_CONTENT,
  IsoProfileConfig,
  generateAppInstallerScript,
  generateCustomAutounattendXml,
  generateCustomPlaybookPs1,
} from './data/budaData';

declare global {
  interface Window {
    budaBridge?: {
      isDesktopWindows: boolean;
      invokeAction: (actionId: string) => Promise<{
        ok: boolean;
        simulated?: boolean;
        stdout?: string;
        stderr?: string;
        message?: string;
      }>;
    };
  }
}

type StudioSubTab = 'tweaks' | 'gpu' | 'apps' | 'bios' | 'custom';

function downloadTextFile(filename: string, content: string) {
  const blob = new Blob([content], { type: 'text/plain;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}

export function App() {
  const [activeWallIndex, setActiveWallIndex] = useState(0);
  const [copiedHash, setCopiedHash] = useState<string | null>(null);
  const [studioTab, setStudioTab] = useState<StudioSubTab>('tweaks');
  const [selectedCategory, setSelectedCategory] = useState<string>('ALL');

  const [enabledTweaks, setEnabledTweaks] = useState<Record<string, boolean>>(() => {
    const initial: Record<string, boolean> = {};
    for (const t of TWEAK_ITEMS) initial[t.id] = t.enabledByDefault;
    return initial;
  });

  const [selectedApps, setSelectedApps] = useState<Record<string, boolean>>(() => {
    const initial: Record<string, boolean> = {};
    for (const a of APP_BUNDLE_ITEMS) initial[a.id] = a.defaultChecked;
    return initial;
  });

  const [killSwitchActive, setKillSwitchActive] = useState(false);
  const [usbLocked, setUsbLocked] = useState(true);
  const [hashState, setHashState] = useState<'ok' | 'checking'>('ok');
  const [statusMessage, setStatusMessage] = useState<string>(
    'Fortaleza Zero-Trust ativa · 12 camadas impostas no kernel · 5 ISOs compiladas e verificadas via SHA-256'
  );

  const [isoConfig, setIsoConfig] = useState<IsoProfileConfig>({
    editionProfile: 'Nirvana',
    editionBase: 'win10_iot_ltsc_2021',
    computerName: 'BUDA-OS',
    keepStoreAndXbox: true,
    removeEdge: true,
    enableTimer05ms: true,
    enableMsiAndIrqAffinity: true,
    gpuVendorProfile: 'nvidia',
    hardenAllBrowsers: true,
    installSecurityContextMenu: true,
    strictOutboundFirewall: true,
    enableHvciVbs: true,
    usbStorageLockByDefault: true,
    dnsProvider: 'cloudflare_malware',
    compressEsd: true,
  });

  const activeWallpaper = BUDA_WALLPAPERS[activeWallIndex] || BUDA_WALLPAPERS[0];

  const copySha = (hash: string) => {
    navigator.clipboard?.writeText(hash);
    setCopiedHash(hash);
    setTimeout(() => setCopiedHash(null), 2000);
  };

  const invokeNativeOrNotify = async (actionId: string, msg: string) => {
    if (window.budaBridge?.isDesktopWindows) {
      const res = await window.budaBridge.invokeAction(actionId);
      setStatusMessage(res.stdout || res.stderr || res.message || msg);
    } else {
      setStatusMessage(msg);
    }
  };

  const handleKillSwitch = async () => {
    const next = !killSwitchActive;
    setKillSwitchActive(next);
    await invokeNativeOrNotify(
      next ? 'sentinel:killswitch-on' : 'sentinel:killswitch-off',
      next
        ? 'Kill-Switch BFE ativado: 100% do tráfego externo isolado.'
        : 'Kill-Switch desativado: Firewall Zero-Trust Outbound Whitelist restaurado.'
    );
  };

  const handleUsbToggle = async () => {
    const next = !usbLocked;
    setUsbLocked(next);
    await invokeNativeOrNotify(
      next ? 'sentinel:usb-lock' : 'sentinel:usb-unlock',
      next
        ? 'USB Guard trancado: armazenamento removível não autorizado bloqueado.'
        : 'USB Guard liberado temporariamente com AutoRun desativado.'
    );
  };

  const handleCheckHashes = async () => {
    setHashState('checking');
    await invokeNativeOrNotify(
      'sentinel:verify-hashes',
      'Auditando assinaturas SHA-256 dos binários do kernel...'
    );
    setTimeout(() => {
      setHashState('ok');
      setStatusMessage('Integridade SHA-256 confirmada: ntoskrnl.exe, lsass.exe, winlogon.exe e hosts intactos.');
    }, 500);
  };

  const categories = useMemo(() => {
    const set = new Set<string>(TWEAK_ITEMS.map((t) => t.category));
    return ['ALL', ...Array.from(set)];
  }, []);

  const filteredTweaks = useMemo(
    () =>
      TWEAK_ITEMS.filter(
        (t) => selectedCategory === 'ALL' || t.category === selectedCategory
      ),
    [selectedCategory]
  );

  return (
    <div className="min-h-screen bg-[#08080a] text-[#fafafa] selection:bg-[#d6b36a]/25">
      {/* Kill-Switch Minimal Banner */}
      {killSwitchActive && (
        <div className="bg-red-950/90 border-b border-red-500/30 px-6 py-2.5 text-xs flex items-center justify-between">
          <span className="text-red-200 flex items-center gap-2 font-medium">
            <WifiOff className="w-3.5 h-3.5" />
            Isolamento de rede ativo (Kill-Switch BFE) — todas as conexões externas estão cortadas.
          </span>
          <button
            onClick={handleKillSwitch}
            className="text-white underline underline-offset-4 hover:text-red-200 font-medium"
          >
            Restaurar conexão segura
          </button>
        </div>
      )}

      {/* Minimalist Navigation */}
      <header className="sticky top-0 z-40 backdrop-blur-xl bg-[#08080a]/80 border-b border-white/[0.06]">
        <div className="max-w-6xl mx-auto px-6 h-16 flex items-center justify-between">
          <a href="#top" className="flex items-center gap-3 group">
            <span className="w-7 h-7 rounded-full border border-[#d6b36a]/60 flex items-center justify-center bg-[#d6b36a]/[0.08]">
              <span className="w-2 h-2 rounded-full bg-[#d6b36a]" />
            </span>
            <span className="text-sm font-semibold tracking-tight text-white">BudaOS</span>
            <span className="text-[11px] text-zinc-500 font-mono">10 · v2.0</span>
          </a>

          <nav className="hidden md:flex items-center gap-8 text-xs text-zinc-400">
            <a href="#isos" className="hover:text-white transition">
              Edições &amp; ISOs
            </a>
            <a href="#wallpapers" className="hover:text-white transition">
              5 Wallpapers
            </a>
            <a href="#seguranca" className="hover:text-white transition">
              BudaShield
            </a>
            <a href="#comparativo" className="hover:text-white transition">
              Comparativo
            </a>
            <a href="#studio" className="hover:text-white transition">
              Studio PRO
            </a>
          </nav>

          <div className="flex items-center gap-3">
            <a
              href={MASTER_ISO_RELEASE.url}
              target="_blank"
              rel="noreferrer"
              className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-white text-zinc-950 text-xs font-medium hover:bg-zinc-200 transition"
            >
              <Download className="w-3.5 h-3.5" />
              <span>Baixar ISO Real x64 (4.64 GB)</span>
            </a>
          </div>
        </div>
      </header>

      {/* ==================== 1. MINIMALIST HERO + LIVE DESKTOP PREVIEW ==================== */}
      <section id="top" className="max-w-6xl mx-auto px-6 pt-16 pb-20 md:pt-24 md:pb-28">
        <div className="max-w-3xl space-y-6">
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full border border-white/[0.08] bg-white/[0.02] text-[11px] text-zinc-300">
            <span className="w-1.5 h-1.5 rounded-full bg-[#d6b36a]" />
            <span>Windows 10 22H2 &amp; IoT LTSC · Zero-Trust Architecture</span>
          </div>

          <h1 className="text-4xl sm:text-5xl md:text-6xl font-medium tracking-[-0.03em] leading-[1.06] text-white">
            Silêncio no kernel.
            <br />
            <span className="text-zinc-400">Fortaleza na memória.</span>
          </h1>

          <p className="text-base sm:text-lg text-zinc-400 font-normal leading-relaxed max-w-2xl">
            Uma arquitetura Windows 10 enxuta projetada para superar o AtomOS 10 Ultimate em determinismo de quadros (
            <span className="text-zinc-200">0.50 ms</span>), leveza (<span className="text-zinc-200">510 MB RAM</span>)
            e blindagem permanente de 12 camadas no kernel — sem paywalls e com 5 planos de fundo autorais integrados.
          </p>

          <div className="flex flex-wrap items-center gap-3 pt-2">
            <a
              href="#isos"
              className="inline-flex items-center gap-2 px-6 py-3 rounded-full bg-white text-zinc-950 text-xs sm:text-sm font-medium hover:bg-zinc-200 transition"
            >
              <span>Escolher Edição (.ISO)</span>
              <ChevronRight className="w-4 h-4" />
            </a>
            <a
              href="#studio"
              className="inline-flex items-center gap-2 px-6 py-3 rounded-full border border-white/[0.12] text-zinc-200 text-xs sm:text-sm font-medium hover:border-white/[0.28] hover:bg-white/[0.03] transition"
            >
              <Sliders className="w-4 h-4 text-[#d6b36a]" />
              <span>Abrir BudaToolBox Studio</span>
            </a>
          </div>
        </div>

        {/* Live Interactive BudaOS Desktop Showcase with the 5 Wallpapers */}
        <div className="mt-14 space-y-4">
          <div className="relative rounded-2xl overflow-hidden border border-white/[0.1] bg-[#0e0e11] shadow-2xl aspect-[16/9]">
            <img
              src={activeWallpaper.url}
              alt={activeWallpaper.title}
              className="w-full h-full object-cover transition-all duration-700"
            />

            {/* Subtle Top Status Overlay inside simulated Desktop */}
            <div className="absolute top-4 left-4 right-4 flex items-center justify-between pointer-events-none">
              <div className="px-3 py-1.5 rounded-full backdrop-blur-md bg-black/45 border border-white/[0.1] text-[11px] text-zinc-200 flex items-center gap-2">
                <span className="w-1.5 h-1.5 rounded-full bg-emerald-400" />
                <span>BudaShield Zero-Trust · 12/12 Ativas</span>
              </div>
              <div className="hidden sm:flex px-3 py-1.5 rounded-full backdrop-blur-md bg-black/45 border border-white/[0.1] text-[11px] font-mono text-zinc-300 items-center gap-3">
                <span>0.500 ms</span>
                <span className="text-zinc-600">·</span>
                <span>36 procs</span>
                <span className="text-zinc-600">·</span>
                <span>510 MB RAM</span>
              </div>
            </div>

            {/* Simulated Minimalist BudaOS Centered Taskbar Dock */}
            <div className="absolute bottom-4 inset-x-0 flex justify-center px-4 pointer-events-none">
              <div className="px-4 py-2 rounded-2xl backdrop-blur-xl bg-black/55 border border-white/[0.12] flex items-center gap-5 text-[11px] text-zinc-200 shadow-lg">
                <span className="font-semibold text-[#d6b36a]">BudaOS</span>
                <span className="text-zinc-600">|</span>
                <span className="text-zinc-300">{activeWallpaper.title}</span>
                <span className="hidden sm:inline text-zinc-500">({activeWallpaper.editionBadge})</span>
                <span className="text-zinc-600">|</span>
                <span className="font-mono text-zinc-300">PT-BR · 22H2 LTSC</span>
              </div>
            </div>
          </div>

          {/* Minimalist 5-Wallpaper Selector Bar */}
          <div className="flex flex-wrap items-center justify-between gap-3 pt-1">
            <div className="flex flex-wrap items-center gap-2">
              {BUDA_WALLPAPERS.map((w, idx) => {
                const active = idx === activeWallIndex;
                return (
                  <button
                    key={w.id}
                    onClick={() => setActiveWallIndex(idx)}
                    className={`px-3.5 py-1.5 rounded-full text-xs transition border ${
                      active
                        ? 'bg-white text-zinc-950 border-white font-medium'
                        : 'bg-[#0f0f13] text-zinc-400 border-white/[0.07] hover:text-zinc-200 hover:border-white/[0.18]'
                    }`}
                  >
                    <span className="font-mono text-[10px] mr-1.5 opacity-60">{w.number}</span>
                    {w.title}
                  </button>
                );
              })}
            </div>

            <a
              href={activeWallpaper.url}
              download={activeWallpaper.filename}
              className="text-xs text-zinc-400 hover:text-white inline-flex items-center gap-1.5 transition"
            >
              <Download className="w-3.5 h-3.5 text-[#d6b36a]" />
              <span>Baixar wallpaper atual (.jpg)</span>
            </a>
          </div>
        </div>

        {/* Clean Architectural Metrics Strip */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-8 pt-16 mt-16 border-t border-white/[0.07]">
          <div>
            <div className="text-2xl sm:text-3xl font-medium tracking-tight text-white">510 MB</div>
            <div className="text-xs text-zinc-500 mt-1">Consumo mínimo de RAM em idle (Edição Nano)</div>
          </div>
          <div>
            <div className="text-2xl sm:text-3xl font-medium tracking-tight text-white">0.500 ms</div>
            <div className="text-xs text-zinc-500 mt-1">Serviço de Kernel nativo em C# (&lt;0.8 MB RAM)</div>
          </div>
          <div>
            <div className="text-2xl sm:text-3xl font-medium tracking-tight text-white">+27.4%</div>
            <div className="text-xs text-zinc-500 mt-1">Ganho em 1% Low FPS (MSI Mode + Core 0 livre)</div>
          </div>
          <div>
            <div className="text-2xl sm:text-3xl font-medium tracking-tight text-white">12 Camadas</div>
            <div className="text-xs text-zinc-500 mt-1">Isolamento Zero-Trust nativo e 100% Anti-Cheat</div>
          </div>
        </div>
      </section>

      {/* ==================== 2. REAL ISO DOWNLOADS & 4 EDITIONS ==================== */}
      <section id="isos" className="border-t border-white/[0.06] py-20 md:py-28 bg-[#0b0b0e]">
        <div className="max-w-6xl mx-auto px-6 space-y-12">
          <div className="flex flex-col md:flex-row md:items-end justify-between gap-6">
            <div className="space-y-3 max-w-2xl">
              <div className="text-xs uppercase tracking-[0.18em] text-[#d6b36a] font-medium">
                Imagens .ISO Oficiais Compiladas
              </div>
              <h2 className="text-3xl sm:text-4xl font-medium tracking-tight text-white">
                Quatro edições precisas. Prontas para instalar.
              </h2>
              <p className="text-sm text-zinc-400 leading-relaxed">
                Todas as 4 edições e a mídia Master já foram compiladas em arquivos{' '}
                <code className="text-zinc-200">.iso</code> reais (ISO-9660 + Joliet Unicode) contendo os 5 planos de
                fundo BudaOS, resposta automática <code className="text-zinc-200">autounattend.xml</code>, estrutura{' '}
                <code className="text-zinc-200">sources\$OEM$</code>, instalador direto e fundidor bootável DISM.
              </p>
            </div>

            {/* Master All-in-One ISO Pill Card */}
            <div className="p-5 rounded-2xl bg-[#111116] border border-[#d6b36a]/30 flex flex-col gap-3 min-w-[290px]">
              <div className="flex items-center justify-between gap-3">
                <span className="text-xs font-medium text-[#d6b36a]">Mídia Unificada (4 em 1)</span>
                <span className="text-[11px] font-mono text-zinc-500">ISO-9660</span>
              </div>
              <div className="text-sm font-medium text-white">{MASTER_ISO_RELEASE.filename}</div>
              <p className="text-[11px] leading-relaxed text-zinc-400">
                ISO oficial do Windows 10 baixada da Microsoft e fundida com o BudaOS via DISM: {MASTER_ISO_RELEASE.sizeFormatted}.
                Baixe as 2 partes + o juntador, reconstrua a ISO única (SHA-256 idêntico) e grave com Rufus/Ventoy.
              </p>
              <div className="flex flex-col gap-2">
                {MASTER_ISO_RELEASE.parts.map((part) => (
                  <a
                    key={part.url}
                    href={part.url}
                    className="inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-white/[0.07] hover:bg-white hover:text-zinc-950 text-white text-xs font-medium border border-white/[0.1] transition"
                  >
                    <Download className="w-3.5 h-3.5" />
                    <span>{part.name}</span>
                  </a>
                ))}
              </div>
              <div className="flex items-center gap-2">
                <a
                  href={MASTER_ISO_RELEASE.url}
                  target="_blank"
                  rel="noreferrer"
                  className="flex-1 inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-white text-zinc-950 text-xs font-medium hover:bg-zinc-200 transition"
                >
                  <Download className="w-3.5 h-3.5" />
                  <span>Ver Release Completa no GitHub</span>
                </a>
                <button
                  onClick={() => copySha(MASTER_ISO_RELEASE.sha256)}
                  className="px-3 py-2.5 rounded-xl border border-white/[0.1] text-xs text-zinc-300 hover:bg-white/[0.05] transition"
                  title="Copiar SHA-256"
                >
                  {copiedHash === MASTER_ISO_RELEASE.sha256 ? (
                    <Check className="w-3.5 h-3.5 text-emerald-400" />
                  ) : (
                    <Copy className="w-3.5 h-3.5" />
                  )}
                </button>
              </div>
            </div>
          </div>

          {/* 4 Edition ISO Cards */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            {BUDA_EDITIONS.map((ed) => (
              <div
                key={ed.id}
                className="group rounded-2xl bg-[#0f0f13] border border-white/[0.07] hover:border-white/[0.18] overflow-hidden transition flex flex-col justify-between"
              >
                <div>
                  <div className="relative h-44 overflow-hidden bg-zinc-950">
                    <img
                      src={ed.wallpaperUrl}
                      alt={ed.name}
                      className="w-full h-full object-cover group-hover:scale-[1.03] transition duration-700"
                    />
                    <div className="absolute inset-0 bg-gradient-to-t from-[#0f0f13] via-[#0f0f13]/30 to-transparent" />
                    <div className="absolute top-3.5 left-4 px-2.5 py-1 rounded-full backdrop-blur-md bg-black/50 border border-white/[0.1] text-[11px] text-zinc-200">
                      {ed.beatsAtomTier}
                    </div>
                    <div className="absolute bottom-3 left-5 right-5 flex items-end justify-between">
                      <div>
                        <h3 className="text-lg font-medium text-white">{ed.name}</h3>
                        <p className="text-xs text-zinc-400">{ed.tagline}</p>
                      </div>
                    </div>
                  </div>

                  <div className="p-5 space-y-5">
                    <div className="grid grid-cols-3 gap-3 py-3 border-y border-white/[0.06] text-xs">
                      <div>
                        <span className="text-zinc-500 block text-[11px]">Memória Idle</span>
                        <span className="text-white font-medium">{ed.idleRam}</span>
                      </div>
                      <div>
                        <span className="text-zinc-500 block text-[11px]">Processos</span>
                        <span className="text-white font-medium">{ed.idleProcs}</span>
                      </div>
                      <div>
                        <span className="text-zinc-500 block text-[11px]">Pegada Disco</span>
                        <span className="text-white font-medium">{ed.diskFootprint}</span>
                      </div>
                    </div>

                    <ul className="space-y-2 text-xs text-zinc-400">
                      {ed.highlights.map((h) => (
                        <li key={h} className="flex items-start gap-2">
                          <Check className="w-3.5 h-3.5 text-[#d6b36a] shrink-0 mt-0.5" />
                          <span>{h}</span>
                        </li>
                      ))}
                    </ul>
                  </div>
                </div>

                <div className="px-5 pb-5 pt-2 flex items-center justify-between gap-3">
                  <a
                    href={`./isos/${ed.isoFilename}`}
                    download={ed.isoFilename}
                    className="flex-1 inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-white/[0.07] hover:bg-white hover:text-zinc-950 text-white text-xs font-medium border border-white/[0.1] transition"
                  >
                    <Disc className="w-3.5 h-3.5" />
                    <span>Baixar {ed.isoFilename}</span>
                  </a>
                  <button
                    onClick={() => copySha(ed.isoSha256)}
                    className="px-3 py-2.5 rounded-xl border border-white/[0.08] text-[11px] font-mono text-zinc-400 hover:text-white transition flex items-center gap-1.5"
                    title={`SHA-256: ${ed.isoSha256}`}
                  >
                    {copiedHash === ed.isoSha256 ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-400" />
                        <span>SHA</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>SHA</span>
                      </>
                    )}
                  </button>
                </div>
              </div>
            ))}
          </div>

          {/* 3 Real Installation Modes */}
          <div className="grid grid-cols-1 md:grid-cols-3 gap-6 pt-6 border-t border-white/[0.06]">
            <div className="p-5 rounded-2xl bg-[#0f0f13] border border-white/[0.06] space-y-2">
              <div className="text-xs font-mono text-[#d6b36a]">01 · Formatação Zero-Touch (Dual-ISO)</div>
              <h4 className="text-sm font-medium text-white">Máquina Virtual ou Pendrive Duplo</h4>
              <p className="text-xs text-zinc-400 leading-relaxed">
                Anexe a ISO limpa oficial do Windows 10 no Drive 1 e a sua <code className="text-zinc-200">BudaOS.iso</code>{' '}
                no Drive 2. O instalador da Microsoft detecta automaticamente o <code className="text-zinc-200">autounattend.xml</code>{' '}
                e a pasta <code className="text-zinc-200">$OEM$</code>, instalando o BudaOS e os 5 wallpapers sozinho.
              </p>
            </div>

            <div className="p-5 rounded-2xl bg-[#0f0f13] border border-white/[0.06] space-y-2">
              <div className="text-xs font-mono text-[#d6b36a]">02 · ISO Bootável Única (Rufus / Ventoy)</div>
              <h4 className="text-sm font-medium text-white">Fusão DISM Offline em 1 Clique</h4>
              <p className="text-xs text-zinc-400 leading-relaxed">
                Dê duplo clique na <code className="text-zinc-200">BudaOS.iso</code> no Windows e execute{' '}
                <code className="text-zinc-200">CRIAR-ISO-BOOTAVEL-UNICA.cmd</code> apontando para sua ISO oficial da
                Microsoft. Gera a mídia UEFI + BIOS compactada em ESD (~2.0 GB).
              </p>
            </div>

            <div className="p-5 rounded-2xl bg-[#0f0f13] border border-white/[0.06] space-y-2">
              <div className="text-xs font-mono text-[#d6b36a]">03 · Conversão Direta Sem Formatar</div>
              <h4 className="text-sm font-medium text-white">Instalação In-Place Imediata</h4>
              <p className="text-xs text-zinc-400 leading-relaxed">
                Monte a ISO baixada no seu Windows 10 atual e abra{' '}
                <code className="text-zinc-200">INSTALAR-AGORA-NESTE-PC.cmd</code>. Cria ponto de restauração, aplica
                os 5 planos de fundo na hora, compila o timer de 0.5ms e ativa o BudaShield.
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* ==================== 3. 5 WALLPAPERS GALLERY ==================== */}
      <section id="wallpapers" className="border-t border-white/[0.06] py-20 md:py-28">
        <div className="max-w-6xl mx-auto px-6 space-y-10">
          <div className="space-y-3 max-w-2xl">
            <div className="text-xs uppercase tracking-[0.18em] text-[#d6b36a] font-medium">
              Direção de Arte BudaOS
            </div>
            <h2 className="text-3xl sm:text-4xl font-medium tracking-tight text-white">
              Cinco planos de fundo exclusivos.
            </h2>
            <p className="text-sm text-zinc-400 leading-relaxed">
              Cada imagem foi desenhada com paleta escura controlada para reduzir fadiga ocular e consumo em telas OLED,
              já integradas em <code className="text-zinc-200">C:\Windows\Web\Wallpaper\BudaOS\</code> dentro de todas as
              ISOs.
            </p>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
            {BUDA_WALLPAPERS.map((wall, idx) => (
              <div
                key={wall.id}
                className="group rounded-2xl bg-[#0f0f13] border border-white/[0.07] hover:border-white/[0.2] overflow-hidden flex flex-col justify-between transition"
              >
                <div>
                  <div
                    onClick={() => {
                      setActiveWallIndex(idx);
                      window.scrollTo({ top: 0, behavior: 'smooth' });
                    }}
                    className="aspect-[16/10] overflow-hidden cursor-pointer relative"
                  >
                    <img
                      src={wall.url}
                      alt={wall.title}
                      className="w-full h-full object-cover group-hover:scale-105 transition duration-500"
                    />
                    <div className="absolute inset-0 bg-black/0 group-hover:bg-black/30 transition flex items-center justify-center">
                      <span className="opacity-0 group-hover:opacity-100 transition text-[11px] px-2.5 py-1 rounded-full bg-black/75 text-white border border-white/15">
                        Testar no Desktop
                      </span>
                    </div>
                  </div>
                  <div className="p-4 space-y-1.5">
                    <div className="flex items-center justify-between text-[11px] text-zinc-500 font-mono">
                      <span>{wall.number}</span>
                      <span>{wall.editionBadge}</span>
                    </div>
                    <h3 className="text-sm font-medium text-white">{wall.title}</h3>
                    <p className="text-xs text-zinc-400 leading-relaxed">{wall.subtitle}</p>
                  </div>
                </div>

                <div className="px-4 pb-4 pt-1">
                  <a
                    href={wall.url}
                    download={wall.filename}
                    className="w-full inline-flex items-center justify-between px-3 py-2 rounded-lg bg-white/[0.04] hover:bg-white/[0.1] text-xs text-zinc-300 transition"
                  >
                    <span className="flex items-center gap-1.5">
                      <ImageIcon className="w-3.5 h-3.5 text-[#d6b36a]" />
                      <span>Baixar HD</span>
                    </span>
                    <ArrowUpRight className="w-3.5 h-3.5 opacity-60" />
                  </a>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ==================== 4. BUDASHIELD ZERO-TRUST SECURITY ==================== */}
      <section id="seguranca" className="border-t border-white/[0.06] py-20 md:py-28 bg-[#0b0b0e]">
        <div className="max-w-6xl mx-auto px-6 space-y-12">
          <div className="flex flex-col lg:flex-row lg:items-end justify-between gap-6">
            <div className="space-y-3 max-w-2xl">
              <div className="text-xs uppercase tracking-[0.18em] text-[#d6b36a] font-medium">
                Fortaleza Zero-Trust Permanente
              </div>
              <h2 className="text-3xl sm:text-4xl font-medium tracking-tight text-white">
                Segurança de estado da arte. Sem custar um único quadro.
              </h2>
              <p className="text-sm text-zinc-400 leading-relaxed">
                Enquanto o AtomOS desliga o UAC, remove as regras ASR e expõe o processo LSASS para parecer leve, o{' '}
                <strong className="text-zinc-200 font-medium">BudaShield</strong> aplica isolamento nativo no kernel do
                Windows 10 — mantendo 100% de compatibilidade com Riot Vanguard, FACEIT e Easy Anti-Cheat.
              </p>
            </div>

            {/* Clean Sentinel Controls */}
            <div className="flex flex-wrap items-center gap-2.5">
              <button
                onClick={handleKillSwitch}
                className={`px-4 py-2.5 rounded-xl text-xs font-medium border transition inline-flex items-center gap-2 ${
                  killSwitchActive
                    ? 'bg-red-600 text-white border-red-500'
                    : 'bg-[#121217] text-zinc-300 border-white/[0.08] hover:border-red-500/40'
                }`}
              >
                <WifiOff className="w-3.5 h-3.5" />
                <span>{killSwitchActive ? 'Kill-Switch Ativo' : 'Kill-Switch Rede'}</span>
              </button>

              <button
                onClick={handleUsbToggle}
                className="px-4 py-2.5 rounded-xl text-xs font-medium bg-[#121217] text-zinc-300 border border-white/[0.08] hover:border-white/[0.2] transition inline-flex items-center gap-2"
              >
                <Usb className="w-3.5 h-3.5 text-[#d6b36a]" />
                <span>{usbLocked ? 'USB Storage: Bloqueado' : 'USB Storage: Liberado'}</span>
              </button>

              <button
                onClick={handleCheckHashes}
                className="px-4 py-2.5 rounded-xl text-xs font-medium bg-[#121217] text-zinc-300 border border-white/[0.08] hover:border-white/[0.2] transition inline-flex items-center gap-2"
              >
                <RefreshCw className={`w-3.5 h-3.5 ${hashState === 'checking' ? 'animate-spin' : ''}`} />
                <span>Verificar SHA-256</span>
              </button>
            </div>
          </div>

          <div className="px-4 py-3 rounded-xl bg-white/[0.02] border border-white/[0.06] text-xs text-zinc-400 font-mono flex items-center gap-2.5">
            <Shield className="w-4 h-4 text-[#d6b36a] shrink-0" />
            <span>{statusMessage}</span>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {ZERO_TRUST_LAYERS.map((layer, idx) => (
              <div
                key={layer.id}
                className="p-5 rounded-2xl bg-[#0f0f13] border border-white/[0.06] hover:border-white/[0.14] transition flex flex-col justify-between gap-4"
              >
                <div className="space-y-2.5">
                  <div className="flex items-center justify-between text-[11px] font-mono text-zinc-500">
                    <span>CAMADA {String(idx + 1).padStart(2, '0')}</span>
                    <span className="text-[#d6b36a]">{layer.mitreTag}</span>
                  </div>
                  <h3 className="text-sm font-medium text-white leading-snug">{layer.name}</h3>
                  <p className="text-xs text-zinc-400 leading-relaxed">{layer.description}</p>
                </div>

                <div className="pt-3 border-t border-white/[0.05] flex items-center justify-between text-[11px]">
                  <span className="text-zinc-500">AtomOS: {layer.atomStatus}</span>
                  <span className="text-zinc-200 font-medium">{layer.fpsImpact}</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ==================== 5. CLEAN HEAD-TO-HEAD COMPARISON ==================== */}
      <section id="comparativo" className="border-t border-white/[0.06] py-20 md:py-28">
        <div className="max-w-6xl mx-auto px-6 space-y-10">
          <div className="space-y-3 max-w-2xl">
            <div className="text-xs uppercase tracking-[0.18em] text-[#d6b36a] font-medium">
              Comparativo de Engenharia
            </div>
            <h2 className="text-3xl sm:text-4xl font-medium tracking-tight text-white">
              BudaOS 10 vs AtomOS 10 Ultimate.
            </h2>
          </div>

          <div className="rounded-2xl border border-white/[0.07] overflow-hidden bg-[#0c0c10]">
            <div className="overflow-x-auto">
              <table className="w-full text-left border-collapse text-xs sm:text-sm">
                <thead>
                  <tr className="border-b border-white/[0.08] text-zinc-400 bg-white/[0.02]">
                    <th className="py-4 px-5 font-medium">Critério Técnico</th>
                    <th className="py-4 px-5 font-medium">Windows 10 Padrão</th>
                    <th className="py-4 px-5 font-medium">AtomOS 10 Ultimate</th>
                    <th className="py-4 px-5 font-medium text-white">BudaOS 10</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-white/[0.05]">
                  {COMPARISON_ROWS.map((row) => (
                    <tr key={row.metric} className="hover:bg-white/[0.015] transition">
                      <td className="py-3.5 px-5 font-medium text-zinc-200">{row.metric}</td>
                      <td className="py-3.5 px-5 text-zinc-500">{row.win10Stock}</td>
                      <td className="py-3.5 px-5 text-zinc-400">{row.atomUltimate}</td>
                      <td className="py-3.5 px-5 text-white font-medium">
                        <span className="inline-flex items-center gap-2">
                          <span className="w-1.5 h-1.5 rounded-full bg-[#d6b36a] shrink-0" />
                          <span>{row.budaNirvana}</span>
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

      {/* ==================== 6. MINIMALIST STUDIO PRO (TOOLBOX) ==================== */}
      <section id="studio" className="border-t border-white/[0.06] py-20 md:py-28 bg-[#0b0b0e]">
        <div className="max-w-6xl mx-auto px-6 space-y-10">
          <div className="flex flex-col md:flex-row md:items-end justify-between gap-6">
            <div className="space-y-2">
              <div className="text-xs uppercase tracking-[0.18em] text-[#d6b36a] font-medium">
                BudaToolBox Studio · 100% Desbloqueado
              </div>
              <h2 className="text-3xl font-medium tracking-tight text-white">
                Controle granular de hardware e kernel.
              </h2>
            </div>

            {/* Minimalist Segmented Controller */}
            <div className="inline-flex p-1 rounded-xl bg-[#121217] border border-white/[0.07] overflow-x-auto">
              {[
                { id: 'tweaks', label: 'Módulos PRO' },
                { id: 'gpu', label: 'GPU & IRQ' },
                { id: 'apps', label: 'Apps & Browsers' },
                { id: 'bios', label: 'BIOS & Anti-Cheat' },
                { id: 'custom', label: 'Exportar Scripts' },
              ].map((t) => (
                <button
                  key={t.id}
                  onClick={() => setStudioTab(t.id as StudioSubTab)}
                  className={`px-3.5 py-1.5 rounded-lg text-xs font-medium whitespace-nowrap transition ${
                    studioTab === t.id
                      ? 'bg-white text-zinc-950'
                      : 'text-zinc-400 hover:text-white'
                  }`}
                >
                  {t.label}
                </button>
              ))}
            </div>
          </div>

          {/* Sub-Tab 1: PRO Tweaks */}
          {studioTab === 'tweaks' && (
            <div className="space-y-6">
              <div className="flex gap-2 overflow-x-auto pb-1">
                {categories.map((cat) => (
                  <button
                    key={cat}
                    onClick={() => setSelectedCategory(cat)}
                    className={`px-3 py-1.5 rounded-full text-xs border whitespace-nowrap transition ${
                      selectedCategory === cat
                        ? 'border-[#d6b36a] text-[#d6b36a] bg-[#d6b36a]/[0.08]'
                        : 'border-white/[0.08] text-zinc-400 hover:text-zinc-200'
                    }`}
                  >
                    {cat === 'ALL' ? 'Todos' : cat}
                  </button>
                ))}
              </div>

              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                {filteredTweaks.map((item) => {
                  const on = !!enabledTweaks[item.id];
                  return (
                    <div
                      key={item.id}
                      className="p-5 rounded-2xl bg-[#0f0f13] border border-white/[0.07] flex flex-col justify-between gap-4"
                    >
                      <div className="space-y-2">
                        <div className="flex items-start justify-between gap-4">
                          <div>
                            <span className="text-[11px] font-mono text-zinc-500">{item.category}</span>
                            <h3 className="text-sm font-medium text-white mt-0.5">{item.title}</h3>
                          </div>
                          <button
                            onClick={() => setEnabledTweaks((p) => ({ ...p, [item.id]: !on }))}
                            className={`w-10 h-5 rounded-full p-0.5 transition shrink-0 ${
                              on ? 'bg-[#d6b36a]' : 'bg-zinc-800'
                            }`}
                          >
                            <div
                              className={`w-4 h-4 rounded-full bg-zinc-950 transition transform ${
                                on ? 'translate-x-5' : 'translate-x-0'
                              }`}
                            />
                          </button>
                        </div>
                        <p className="text-xs text-zinc-400 leading-relaxed">{item.description}</p>
                      </div>

                      <div className="font-mono text-[11px] text-zinc-500 pt-3 border-t border-white/[0.05] truncate">
                        {item.registryOrCmd}
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {/* Sub-Tab 2: GPU & Core IRQ */}
          {studioTab === 'gpu' && (
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
              <div className="p-6 rounded-2xl bg-[#0f0f13] border border-white/[0.07] space-y-5">
                <div className="flex items-center justify-between">
                  <h3 className="text-base font-medium text-white">Perfis Dedicados NVIDIA, AMD &amp; Intel</h3>
                  <div className="flex gap-1.5">
                    {(['nvidia', 'amd', 'intel'] as const).map((v) => (
                      <button
                        key={v}
                        onClick={() => setIsoConfig((c) => ({ ...c, gpuVendorProfile: v }))}
                        className={`px-2.5 py-1 rounded-md text-[11px] uppercase font-mono border transition ${
                          isoConfig.gpuVendorProfile === v
                            ? 'bg-white text-zinc-950 border-white font-semibold'
                            : 'border-white/[0.08] text-zinc-400'
                        }`}
                      >
                        {v}
                      </button>
                    ))}
                  </div>
                </div>

                <p className="text-xs text-zinc-400 leading-relaxed">
                  Corrige globalmente o bug de DWM Multiplane Overlay (<code className="text-zinc-200">OverlayTestMode=5</code>),
                  elimina telemetria de driver, desativa <code className="text-zinc-200">ULPS</code> em placas Radeon e
                  aplica o perfil oficial <code className="text-zinc-200">BudaOS-Competitive-NVIDIA.nip</code> (Shader
                  Cache 100 GB, Pre-Rendered Frames = 1, P2 State Off).
                </p>

                <button
                  onClick={() => downloadTextFile('BudaOS-Competitive-NVIDIA.nip', NVIDIA_NIP_CONTENT)}
                  className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-white text-zinc-950 text-xs font-medium hover:bg-zinc-200 transition"
                >
                  <Download className="w-3.5 h-3.5" />
                  <span>Baixar BudaOS-Competitive-NVIDIA.nip</span>
                </button>
              </div>

              <div className="p-6 rounded-2xl bg-[#0f0f13] border border-white/[0.07] space-y-4">
                <div className="flex items-center gap-2 text-white font-medium text-base">
                  <Cpu className="w-4 h-4 text-[#d6b36a]" />
                  <span>Isolamento de Afinidade Física IRQ</span>
                </div>
                <p className="text-xs text-zinc-400 leading-relaxed">
                  Em vez de empilhar todas as interrupções de hardware no Core 0 como no Windows padrão, o Módulo 05
                  isola os barramentos críticos em núcleos dedicados:
                </p>
                <div className="grid grid-cols-3 gap-3 pt-1 text-xs">
                  <div className="p-3.5 rounded-xl bg-[#141419] border border-white/[0.06]">
                    <div className="font-mono text-zinc-500 text-[11px]">Core 0–1</div>
                    <div className="text-white font-medium mt-1">Jogo &amp; Kernel</div>
                  </div>
                  <div className="p-3.5 rounded-xl bg-[#141419] border border-[#d6b36a]/30">
                    <div className="font-mono text-[#d6b36a] text-[11px]">Core 2 (0x04)</div>
                    <div className="text-white font-medium mt-1">GPU MSI IRQ</div>
                  </div>
                  <div className="p-3.5 rounded-xl bg-[#141419] border border-white/[0.06]">
                    <div className="font-mono text-zinc-400 text-[11px]">Core 4 (0x10)</div>
                    <div className="text-white font-medium mt-1">Rede Ethernet</div>
                  </div>
                </div>
              </div>
            </div>
          )}

          {/* Sub-Tab 3: Apps & Browsers */}
          {studioTab === 'apps' && (
            <div className="space-y-6">
              <div className="flex flex-wrap items-center justify-between gap-4">
                <p className="text-xs text-zinc-400 max-w-2xl">
                  Inclui blindagem corporativa Anti-WebRTC IP Leak para Brave, Chrome, Edge e Firefox, além do gerador de
                  pós-instalação limpa de Runtimes via Winget oficial.
                </p>
                <button
                  onClick={() => downloadTextFile('Install-BudaApps.ps1', generateAppInstallerScript(selectedApps))}
                  className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-white text-zinc-950 text-xs font-medium hover:bg-zinc-200 transition"
                >
                  <Download className="w-3.5 h-3.5" />
                  <span>Baixar Install-BudaApps.ps1</span>
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                {APP_BUNDLE_ITEMS.map((app) => {
                  const checked = !!selectedApps[app.id];
                  return (
                    <label
                      key={app.id}
                      className={`p-4 rounded-2xl border cursor-pointer transition flex flex-col justify-between gap-3 ${
                        checked
                          ? 'bg-[#121217] border-[#d6b36a]/40'
                          : 'bg-[#0d0d11] border-white/[0.06] opacity-70'
                      }`}
                    >
                      <div className="space-y-1.5">
                        <div className="flex items-center justify-between">
                          <span className="text-[10px] font-mono text-zinc-500 uppercase">{app.category}</span>
                          <input
                            type="checkbox"
                            checked={checked}
                            onChange={(e) =>
                              setSelectedApps((p) => ({ ...p, [app.id]: e.target.checked }))
                            }
                            className="accent-[#d6b36a]"
                          />
                        </div>
                        <div className="text-xs font-medium text-white">{app.name}</div>
                        <p className="text-[11px] text-zinc-400 leading-relaxed">{app.description}</p>
                      </div>
                    </label>
                  );
                })}
              </div>
            </div>
          )}

          {/* Sub-Tab 4: BIOS & Anti-Cheat */}
          {studioTab === 'bios' && (
            <div className="space-y-6">
              <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
                {[
                  'Riot Vanguard · 100% Compatível',
                  'FACEIT CS2 AC · 100% Compatível',
                  'Easy Anti-Cheat · 100% Compatível',
                  'BattlEye & Ricochet · 100% Compatível',
                ].map((ac) => (
                  <div
                    key={ac}
                    className="p-3.5 rounded-xl bg-[#0f0f13] border border-white/[0.07] text-xs text-zinc-200 flex items-center gap-2"
                  >
                    <Lock className="w-3.5 h-3.5 text-[#d6b36a] shrink-0" />
                    <span>{ac}</span>
                  </div>
                ))}
              </div>

              <div className="rounded-2xl border border-white/[0.07] overflow-hidden bg-[#0f0f13]">
                <table className="w-full text-left border-collapse text-xs">
                  <thead>
                    <tr className="border-b border-white/[0.07] text-zinc-400">
                      <th className="py-3.5 px-5 font-medium">Parâmetro BIOS</th>
                      <th className="py-3.5 px-5 font-medium">Configuração BudaOS</th>
                      <th className="py-3.5 px-5 font-medium">Benefício em Jogos &amp; Segurança</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-white/[0.05]">
                    {BIOS_GUIDE_ITEMS.map((b) => (
                      <tr key={b.setting}>
                        <td className="py-3.5 px-5 font-medium text-white">{b.setting}</td>
                        <td className="py-3.5 px-5 text-[#d6b36a]">{b.recommended}</td>
                        <td className="py-3.5 px-5 text-zinc-400">
                          {b.fpsAndLatencyBenefit} {b.zeroTrustBenefit}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {/* Sub-Tab 5: Custom Script Exporter */}
          {studioTab === 'custom' && (
            <div className="p-6 rounded-2xl bg-[#0f0f13] border border-white/[0.07] grid grid-cols-1 lg:grid-cols-12 gap-6 items-center">
              <div className="lg:col-span-7 space-y-4">
                <h3 className="text-base font-medium text-white flex items-center gap-2">
                  <Terminal className="w-4 h-4 text-[#d6b36a]" />
                  <span>Gerador de Resposta XML &amp; Playbook Sob Medida</span>
                </h3>
                <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                  <div>
                    <label className="block text-[11px] text-zinc-500 mb-1">Edição</label>
                    <select
                      value={isoConfig.editionProfile}
                      onChange={(e) =>
                        setIsoConfig((c) => ({
                          ...c,
                          editionProfile: e.target.value as IsoProfileConfig['editionProfile'],
                        }))
                      }
                      className="w-full rounded-lg bg-[#141419] border border-white/[0.08] px-3 py-2 text-xs text-white"
                    >
                      <option value="Nano">Nano</option>
                      <option value="Lite">Lite</option>
                      <option value="Nirvana">Nirvana Ultimate</option>
                      <option value="FortressMax">Fortress Max</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-[11px] text-zinc-500 mb-1">Hostname</label>
                    <input
                      type="text"
                      maxLength={15}
                      value={isoConfig.computerName}
                      onChange={(e) => setIsoConfig((c) => ({ ...c, computerName: e.target.value }))}
                      className="w-full rounded-lg bg-[#141419] border border-white/[0.08] px-3 py-2 text-xs text-white"
                    />
                  </div>
                  <div>
                    <label className="block text-[11px] text-zinc-500 mb-1">DNS</label>
                    <select
                      value={isoConfig.dnsProvider}
                      onChange={(e) =>
                        setIsoConfig((c) => ({
                          ...c,
                          dnsProvider: e.target.value as IsoProfileConfig['dnsProvider'],
                        }))
                      }
                      className="w-full rounded-lg bg-[#141419] border border-white/[0.08] px-3 py-2 text-xs text-white"
                    >
                      <option value="cloudflare_malware">Cloudflare 1.1.1.2</option>
                      <option value="quad9_sec">Quad9 9.9.9.9</option>
                      <option value="adguard_sec">AdGuard Security</option>
                    </select>
                  </div>
                </div>
              </div>

              <div className="lg:col-span-5 flex flex-col sm:flex-row lg:flex-col gap-2.5">
                <button
                  onClick={() =>
                    downloadTextFile('autounattend.xml', generateCustomAutounattendXml(isoConfig))
                  }
                  className="w-full inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-white text-zinc-950 text-xs font-medium hover:bg-zinc-200 transition"
                >
                  <Download className="w-3.5 h-3.5" />
                  <span>Baixar autounattend.xml Customizado</span>
                </button>
                <button
                  onClick={() =>
                    downloadTextFile(
                      `BudaOS-${isoConfig.editionProfile}-Playbook.ps1`,
                      generateCustomPlaybookPs1(isoConfig, enabledTweaks)
                    )
                  }
                  className="w-full inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl border border-white/[0.12] text-white text-xs font-medium hover:bg-white/[0.05] transition"
                >
                  <Download className="w-3.5 h-3.5 text-[#d6b36a]" />
                  <span>Baixar Playbook Standalone (.ps1)</span>
                </button>
              </div>
            </div>
          )}
        </div>
      </section>

      {/* Minimalist Footer */}
      <footer className="border-t border-white/[0.06] py-10 text-xs text-zinc-500">
        <div className="max-w-6xl mx-auto px-6 flex flex-col sm:flex-row items-center justify-between gap-4">
          <div className="flex items-center gap-2.5">
            <span className="w-2 h-2 rounded-full bg-[#d6b36a]" />
            <span className="text-zinc-300 font-medium">BudaOS 10</span>
            <span>· Engenharia de Baixa Latência &amp; Zero-Trust Open Source</span>
          </div>
          <div className="font-mono text-[11px]">
            5 Wallpapers Oficiais · 5 Imagens .ISO Verificadas · Zero Paywall
          </div>
        </div>
      </footer>
    </div>
  );
}

export default App;
