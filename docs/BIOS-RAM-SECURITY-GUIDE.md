# Guia Mestre BudaOS: BIOS, Memória RAM, Latência Zero & Compatibilidade Anti-Cheat

> No **AtomOS Ultimate**, este guia técnico de BIOS, Overclock Seguro e Anti-Cheat faz parte do pacote pago de **$21.49 a $30.49**. No **BudaOS 10 Nirvana**, ele é **100% aberto, auditado e alinhado com a Fortaleza Zero-Trust**.

---

## 1. Configurações Essenciais de BIOS (Máximo FPS + Blindagem de Hardware)

| Configuração na BIOS (AMD / Intel) | Valor Recomendado no BudaOS | Por que isso supera a configuração do AtomOS? |
| :--- | :--- | :--- |
| **XMP / EXPO / DOCP** | **Enabled (Perfil 1)** | Destrava frequência e timings primários reais da RAM (ganho de até +25% no 1% Low FPS). |
| **Above 4G Decoding & Resizable BAR (SAM)** | **Enabled** | Permite acesso direto da CPU a toda a VRAM da placa de vídeo em blocos completos. |
| **SVM Mode (AMD) / Intel VT-x + VT-d (IOMMU)** | **Enabled** | **Essencial!** O AtomOS manda desligar perdendo toda a proteção; no BudaOS mantemos **Enabled** para alimentar o **VBS/HVCI + Kernel DMA Protection** contra ataques físicos PCIe/Thunderbolt e exigências modernas do **Riot Vanguard / Faceit**. |
| **Secure Boot + TPM 2.0 (fTPM / PTT)** | **Enabled (Standard UEFI)** | Garante cadeia de boot criptografada (Measured Boot) e compatibilidade 100% com Valorant, Faceit, EA Javelin e CoD Ricochet. *(Nota AMD AM4: mantenha a BIOS atualizada AGESA 1.2.0.7+ para zero fTPM stutter).* |
| **Global C-State Control / Package C-States** | **Enabled em Notebooks / Disabled ou C1E Off em Desktop Competitivo** | Reduz latência de despertar dos núcleos físicos entre quadros renderizados. |
| **PCIe Link Speed (Slot GPU x16 e NVMe M.2)** | **Gen4 / Gen5 Fixo (ao invés de Auto)** | Evita renegociação de velocidade do barramento PCIe e micro-travamentos de áudio/vídeo. |
| **ASPM (Active State Power Management)** | **Disabled** | Impede economia de energia no barramento PCIe da GPU e placa de rede Ethernet. |
| **HPET (High Precision Event Timer na BIOS)** | **Enabled na BIOS + TSC no Windows** | Nunca desligue o HPET na BIOS (quebra anti-cheats); o BudaOS já configura o Windows para usar o contador invariante TSC (`disabledynamictick yes`) com resolução de `0.500 ms`. |

---

## 2. Compatibilidade Total com Anti-Cheats (Zero-Trust Amigável a Jogos)

Muitas ISOs modificadas quebram jogos competitivos porque removem certificados raiz, apagam o `WinDefend`, desligam o `Secure Boot` ou aplicam patches ilegais no kernel (`TestSigning`). O **BudaOS 10 Nirvana** foi projetado para **100% de compatibilidade**:

- **Riot Vanguard (Valorant / LoL)**: Requer **TPM 2.0 + Secure Boot + HVCI compatível**. O BudaShield já entrega **VBS + HVCI nativos ativados** — funciona de primeira sem avisos VAN9003/VAN9005!
- **FACEIT Anti-Cheat (CS2)**: Exige **IOMMU + VBS/HVCI + Secure Boot + Vulnerable Driver Blocklist**. Todas essas 4 exigências já vêm pré-ativadas pelo módulo `03-BudaShield-Fortress.ps1`!
- **Easy Anti-Cheat (EAC) & BattlEye (Fortnite, Apex, R6 Siege, Rust)**: Validam assinaturas `CryptSvc` e `WinTrust`. O BudaOS protege esses serviços como `protectedSecurityCritical`.

---

## 3. Os 4 Perfis Oficiais de Construção do BudaOS 10

1. **`Nano` (Destruidor do Atom Tiny)**: ~2.5 GB em disco, ~36 processos em idle, ideal para PCs dedicados exclusivamente a eSports competitivos — mantendo WinRE de recuperação e blindagem de kernel!
2. **`Lite` (PCs Antigos & Notebooks 2GB–4GB RAM)**: Ultra econômico, ideal para reviver máquinas antigas com segurança empresarial.
3. **`Nirvana` (Padrão Recomendado — Supera o AtomOS 10 Ultimate)**: Suporte completo a Microsoft Store, Xbox, todos os jogos, Anti-Cheats + 12 camadas Zero-Trust + GPU/IRQ Deep Tuning.
4. **`FortressMax` (Nível Militar / Cripto / Dev Seguro)**: Tranca USB Mass Storage por padrão, AppLocker + WDAC estrito, Firewall Outbound Whitelist fechado, ideal para workstations críticas.
