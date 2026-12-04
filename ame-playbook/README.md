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
| Antivirus | Remove o Defender | **Fortalece** o Defender: VBS/HVCI, Credential Guard, LSASS PPL, 16 regras ASR em BLOCK |
| UAC | Silenciado | Maximo em Secure Desktop |
| Mitigacoes de CPU | Desligadas (Spectre off) | **Mantidas** — FPS vem de MMCSS, MSI Mode e timer de 0.5 ms |
| Timer de kernel | Nao possui | **BudaTimerService.exe 0.500 ms** compilado na hora (C#) |
| Debloat | Basico | 180+ pacotes AppX provisionados + capabilities + protocolos legados |
| Wallpapers | Nenhum | **5 wallpapers oficiais** + tema escuro OLED |
| Reversao | Limitada | Ponto de restauracao + `C:\BudaOS\reverts\` com scripts individuais |
| Auditoria | Nenhuma | Relatorio em `C:\BudaOS\BudaOS-Audit-Report.txt` + log em `C:\BudaOS\Logs\AME-Deploy.log` |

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
