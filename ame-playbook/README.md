<img src="logo-buda-source.png" width="180" alt="Logo BudaOS — Buda dourado com órbita atômica" />

# BudaOS 10 Nirvana — Playbook para AME Wizard

Playbook completo do BudaOS para o **AME Wizard** (Windows 10 22H2 19045 / LTSC 19044, x64).
Substitui a instalacao manual por ISO/particao: voce instala um Windows 10 limpo e comum,
abre o AME Wizard, arrasta o arquivo `.apbx` e ele faz **tudo** automaticamente.

## Como usar

1. Instale o Windows 10 22H2 x64 normalmente (pendrive comum da Microsoft serve).
2. Instale todas as atualizacoes do Windows Update e conecte o notebook na tomada.
3. Baixe e abra o **AME Wizard** (amelabs.net) como Administrador.
4. Arraste o arquivo **`BudaOS-10-Nirvana-AME.apbx`** para dentro do AME Wizard.
5. Escolha a edicao (Nano, Lite, **Nirvana** ou Fortress Max) e os modulos extras.
6. Clique em executar e, ao final, **reinicie o computador**.

## O que o Playbook faz (superando o Atom Playbook)

| Area | Atom Playbook | BudaOS neste Playbook |
|---|---|---|
| Antivirus | Remove o Defender | **Fortalece** o Defender: VBS/HVCI **quando a CPU tem MBEC** (o Profiler desliga em CPU antiga p/ nao travar), Credential Guard, LSASS PPL, 16 regras ASR |
| UAC | Silenciado | Maximo em Secure Desktop |
| Mitigacoes de CPU | Desligadas (Spectre off) | **Mantidas** — FPS vem de MMCSS, MSI Mode e timer de 0.5 ms |
| Timer de kernel | Nao possui | **BudaTimerService.exe 0.500 ms** compilado na hora (C#) |
| Debloat | Basico | 67+ AppX provisionados + lista extrema opcional + capabilities + protocolos legados |
| Wallpapers | Nenhum | **5 wallpapers oficiais** + tema escuro OLED |
| Reversao | Ferramentas proprias (varia por projeto) | Ponto de restauracao + reverteres dinamicos com os valores originais desta maquina (`C:\BudaOS\Revert\`) |
| Auditoria | Nenhuma | Relatorio em `C:\BudaOS\BudaOS-Audit-Report.txt` + log em `C:\BudaOS\Logs\AME-Deploy.log` |

## Tecnologia (descrita com precisao)

### Motor UltraGamer (orientado por hardware, com backup)
Motor orientado por dados (`modules/10-UltraGamer-Engine.ps1`) que, sob as
decisoes do Hardware Profiler (Modulo 00), aplica: MSI Mode **somente em GPU
e placa de rede** (nunca em todos os PCI), afinidade de IRQ real fora da
CPU 0 nessas classes, USB sem economia **apenas em desktop** (notebook com
bateria mantem a economia) e `GpuPreference=2` por jogo **apenas em
notebook hibrido**. Cada alteracao grava o valor original antes
(`Reverter-Modulo-10.cmd`). A auditoria conta 1:1 os itens reais lidos na
maquina (sem multiplicadores) em `C:\BudaOS\Logs\UltraGamer-Report.txt`.

### BudaAI Cooling (controlador termico adaptativo)
Binario nativo de poucos KB (`native/BudaAICooler.cs` -> `BudaAICooler.exe`).
Transparencia de engenharia: **nao e machine learning** — e um controlador
preditivo deterministico e muito eficaz: amostra CPU/temperatura a cada 2 s,
usa media movel exponencial (EMA) + inclinacao de tendencia para antecipar
o pico termico e ajusta com histerese o teto de CPU, o boost e a politica
de resfriamento via `powercfg`. Sem sensor ACPI, usa proxy por carga
sustentada. Log em `C:\BudaOS\Logs\AICooling.log`.
**Fontes de temperatura (em ordem):** 1) **LibreHardwareMonitor via WMI**
(se você deixar o LHM aberto — sensores reais de CPU/GPU, sem carregarmos
nenhum driver); 2) zona térmica ACPI; 3) proxy por carga sustentada. A
fonte usada aparece no log (`[fonte: ...]`). Decisão deliberada de
segurança: **não** criamos exclusão no Defender para o WinRing0 — esse
driver está na blocklist de drivers vulneráveis que a própria Fortaleza
ativa; quem usa o LHM por conta própria assume essa escolha, e sem ele o
controlador continua funcionando pelos fallbacks. O serviço roda como
SYSTEM (tarefa `BudaAI-CoolingEngine`, RunLevel Highest).

### Sobre o ganho de FPS
O conjunto (debloat + timer de 0,5 ms + MSI Mode + perfis por jogo +
controlador termico anti-throttling) **pode** render ganhos grandes em
cenarios limitados por CPU, bloatware e throttling — ja vimos a faixa de
ate +75% citada como teto nesse cenario especifico, **nao como promessa**.
Em jogo limitado pela GPU, o ganho e pequeno ou nulo. Nenhum ajuste remove
o Defender ou desliga mitigacoes de CPU.

## Estrutura

```
ame-playbook/
├── playbook.conf                  # Metadados, builds 19044/19045, telas de opcoes
├── playbook.png                   # Icone 256x256
├── BudaOS-10-Nirvana-AME.apbx     # Arquivo pronto para o AME (gerado)
├── Configuration/
│   ├── main.yml                   # Orquestracao principal
│   └── Tasks/
│       ├── debloat.yml            # Remocoes nativas !appx do AME
│       ├── deploy.yml             # Escolhe a edicao e roda o Deploy
│       └── extras.yml             # GPU, navegadores, runtimes, CompactOS
└── Executables/BudaOS/            # Suite completa copiada para C:\BudaOS
    ├── Deploy-BudaOS.ps1          # Implantador principal (online)
    ├── modules/  config/  native/  security/  reverts/  wallpapers/  profiles/
```

## Dry-Run Seguro antes de aplicar (v3.8)

Antes de rodar o Playbook no PC real, simule sem alterar **nada**:
baixe `Test-BudaProfiler.ps1` (nesta pasta / em `C:\BudaOS` após o Deploy),
botão direito → **Executar com o PowerShell**. Ele usa a mesma lógica do
Módulo 00, é somente leitura (não toca Registro/serviços/sistema) e salva
**`simulacao-hardware.txt`** na Área de Trabalho com: hardware detectado
(CPU/geração, GPUs, driver, Fermi×Kepler×Maxwell, Vulkan, bateria, RAM),
quantos grupos de tweaks seriam aplicados×bloqueados para a sua máquina,
os bloqueios automáticos (VBS/HVCI, MSI só GPU/rede, whitelist/AppLocker
evitados, USB respeitando a bateria) e a ferramenta recomendada
(Magpie × DXVK legado × DXVK atual).

E a reversão ficou fiel: o `Restore-All-Defaults.ps1` lê os
`Reverter-Modulo-*.cmd` — o log dinâmico com os valores originais
daquela máquina (MSI, IRQ, USB, GpuPreference, ZeroPing, serviços) —
e restaura exatamente o estado anterior.

## Modo Blindado — zero efeito colateral por padrão (v3.7)

Após a auditoria de conflitos, tudo que podia "quebrar sem avisar" saiu do
padrão: **Game Bar e gravação (Win+G) funcionam**, saves em nuvem do Xbox
funcionam, **impressora e Bluetooth automáticos**, busca do Windows sob
demanda, Controlled Folder Access e AppLocker em **modo auditoria**
(registram, nunca bloqueiam saves/apps), **DNS intocado**,
Chromecast/DLNA/impressoras de rede descobertos, whitelist estrita de
saída **só na edição FortressMax**, Wake-on-LAN preservado e
QuickAssist/Paint clássico/SSH mantidos. As remoções agressivas estilo
Atom viraram opções **desmarcadas**, com avisos na própria tela do AME.
Garantia honesta: risco zero absoluto não existe em nenhum software —
mas por padrão, nada que você usa é desligado.

## Hardware Profiler — decisões corretas por máquina (v3.6)

O novo **Módulo 00** roda antes de todos e gera
`C:\BudaOS\config\hardware-profile.json` detectando CPU (fabricante,
geração Intel/Zen, SLAT/MBEC), GPU(s) (fabricante, arquitetura, driver,
nível Vulkan estimado, integrada×dedicada) e se é notebook híbrido.
Com isso, cada tweak só entra onde faz sentido — nada de travar PC antigo
com ajuste de hardware novo:

1. **VBS/HVCI automático:** CPU anterior à 8ª geração Intel / Zen 2 ou sem
   MBEC → HVCI é desativado pelo Profiler e o Módulo 03 **respeita** (o
   resto da Fortaleza continua). CPU moderna → HVCI ligado sem custo.
2. **MSI Mode cirúrgico:** somente GPU (Display) e placa de rede (Net) —
   nunca todos os dispositivos PCI.
3. **GpuPreference=2 automático** para jogos apenas em **notebook híbrido**
   (força a GPU dedicada); em desktop, nada de acordar a dGPU em launcher.
4. **Ferramenta certa no relatório final:** Vulkan 1.3+ → **DXVK atual**;
   Vulkan 1.1/1.2 → **DXVK-Legacy 1.10.3**; sem Vulkan útil → **Magpie (FSR)**,
   com o motivo explicado no `BudaOS-Audit-Report.txt`.

Sem perfil (falha de detecção), todos os módulos caem para o padrão
conservador — nenhum ajuste pesado é forçado no escuro.

**Nota de engenharia (CPUs 2 núcleos/4 threads, ex.: i5-4210U):** a
afinidade de IRQ isola o **núcleo físico 0 inteiro** — com Hyper-Threading,
a CPU 1 é a irmã lógica da CPU 0, então "tirar só da CPU 0" não isolaria
nada. Num 2c/4t, as interrupções de GPU/rede passam às CPUs lógicas
restantes (2–3): isso normalmente reduz stutter em jogos DX9/DX11, mas
concentra trabalho em menos threads. Valide no **seu jogo principal**: se
um núcleo específico saturar, rode `Reverter-Modulo-10.cmd`, compare o
frametime no CapFrameX e fique com o melhor resultado **medido**.

## Auditoria e Correções (v3.5 — "Rígido")

Auditoria pública dos conflitos corrigiu 100% dos achados:

1. **Afinidade de IRQ agora é real:** `Affinity Policy` com `DevicePolicy=4`
   e máscara em todos os núcleos exceto a CPU 0 (GPU/rede/armazenamento).
2. **Backup total de hardware:** todo ajuste de MSI/IRQ/USB/GpuPreference
   grava o valor original antes, em `C:\BudaOS\Revert\Reverter-Modulo-10.cmd`
   (e o `Restore-All-Defaults.ps1` executa todas as reversões granulares).
3. **Fim da duplicidade:** Módulo 02 não aplica mais MSI/USB/Nagle — cada
   ajuste tem um único dono (10 = hardware, 12 = rede), sempre com backup.
4. **Remoção verificada:** Edge/OneDrive só contam como removidos se o
   executável sumir; se a build proteger, o relatório avisa sem mentir.
5. **Métricas honestas:** contagem 1:1 de itens reais verificados, separada
   dos ajustes aplicados — sem multiplicadores de marketing.
6. **Avisos na tela do AME:** captura de tela (Win+Shift+S) sai com os apps
   extremos, e a opção Edge/OneDrive alerta para baixar arquivos
   "somente online" antes.

## Debloat Extremo estilo Atom (v3.4)

Nova página no AME — **"Remoção pesada estilo Atom"** — com o Módulo 13:

- **Apps extremos (marcado):** Fotos, Paint 3D, Calculadora UWP, ScreenSketch,
  OneDrive Sync e patrocinados restantes — removidos dos usuários **e dos
  pacotes provisionados** (não voltam para perfis novos), mais Capabilities,
  PowerShell v2 legado e tarefas consumidoras extras. Reinstala pela Store.
- **Serviços consumidores (marcado):** SysMain, Busca do Windows, telemetria,
  sensores, fax, cartão inteligente e cia desativados — com backup do estado
  original e `C:\BudaOS\Revert\Reverter-Modulo-13-Services.cmd`.
- **Edge + OneDrive completos (opcional, desmarcado):** desinstala os dois,
  desliga os serviços de update do Edge e **preserva o WebView2 Runtime**
  (apps dependem dele).

Diferente de playbooks que apagam o Defender, o BudaOS **mantém a Fortaleza
BudaShield**: a remoção é pesada no bloat, zero na segurança.

## Edição ZeroPing & Potência Legado (v3.3, +até 300 MB)

A Release `v3.3-ame-zeroping-legacy` soma ao pacote de 170 MB um acréscimo
medido e limitado a **300 MB** para quem busca latência mínima e potência
extrema em PCs **anteriores a 2015**:

- **ZeroPing (módulo 12, próprio e reversível):** fim do algoritmo de
  Nagle/delayed-ACK por placa de rede, NIC sem economia de energia e sem
  throttling de rede do Windows — com `Reverter-Modulo-12.cmd`. Transparência:
  *ping zero na internet não existe*; removemos as fontes **locais** de
  latência. Cabo Ethernet continua sendo o maior ganho real.
- **Latência/FPS:** DXVK atual + **DXVK 1.10.3 legado** (GPUs Vulkan antigas),
  Magpie (upscaling para GPU fraca), Special K, GoInterruptPolicy (afinidade
  de IRQ), Sysinternals oficiais (TCPView/Procmon/RAMMap), Angry IP Scanner,
  Mem Reduct, **ParkControl + Process Lasso** (fim do core parking).
  DXVK/Special K são só extraídos — nunca injetados (anti-cheat).
- **Legado:** DirectX End-User Runtime jun/2010 oficial da Microsoft
  (jogos antigos), FanControl e PCSX2.
- **Streaming LAN:** Sunshine — jogue do PC antigo para TV/celular com
  latência de poucos milissegundos na rede local.

## Pacote Completo de ~170 MB (v3.2)

A Release `v3.2-ame-170mb` traz o `.apbx` completo com as ferramentas gamer
**embutidas para uso offline** (baixadas das Releases oficiais no GitHub pela
esteira `.github/workflows/build-ame-playbook.yml`, com manifesto SHA-256
`OFFLINE-MANIFEST.txt` dentro do pacote): CapFrameX (benchmark de FPS),
LibreHardwareMonitor (sensores do controlador termico), NVIDIA Profile Inspector,
7-Zip, BCUninstaller, HandBrake, Rainmeter, Notepad++, Windows Terminal,
NanaZip e TranslucentTB. No AME, a pagina **Pacote Offline Completo** deixa
voce escolher o que instalar (monitoramento vem marcado por padrao).
Os binarios **nao** ficam no Git — a esteira os baixa a cada build.

## Regenerar o .apbx apos editar os scripts

```bash
.venv/bin/pip install py7zr
.venv/bin/python tools/build_ame_playbook.py
```

O `.apbx` e um arquivo 7z com criptografia AES e a senha padrao `malte`,
exatamente como o AME Wizard espera, com o `playbook.conf` na raiz.

## Seguranca

- Teste primeiro em **maquina virtual** (VirtualBox/VMware) com snapshot.
- O Playbook cria ponto de restauracao e backup de chaves do Registro antes de mudar qualquer coisa.
- Nada de ativadores ou chaves: o licenciamento do seu Windows e respeitado.
