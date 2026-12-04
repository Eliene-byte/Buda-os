#!/usr/bin/env python3
"""
Gerador Oficial de Imagens .ISO Reais (ISO-9660 + Joliet Unicode) do BudaOS 10 Suite v2.0.
Cria 5 imagens .iso reais, montáveis nativamente no Windows Explorer, VirtualBox, VMware, Hyper-V, QEMU e Ventoy:
  1. BudaOS-10-Nano.iso
  2. BudaOS-10-Lite.iso
  3. BudaOS-10-Nirvana-Ultimate.iso
  4. BudaOS-10-Fortress-Max.iso
  5. BudaOS-10-Master-AllInOne.iso

Cada .iso funciona em 3 Modos Reais de Instalação:
  - Modo 1 (Zero-Touch Dual-Drive em VM ou PC Físico): Anexe junto à ISO oficial do Windows 10;
    o Windows Setup lê automaticamente o autounattend.xml + pasta sources/$OEM$ desta ISO e instala
    o BudaOS completo com os 5 Wallpapers sem intervenção manual!
  - Modo 2 (Fusão em ISO Bootável Única para Rufus/Ventoy): Monte a ISO no Windows e clique em
    CRIAR-ISO-BOOTAVEL-UNICA.cmd para fundir com o install.wim oficial da Microsoft.
  - Modo 3 (Instalação Direta In-Place): Monte a ISO no Windows 10 atual e clique em
    INSTALAR-AGORA-NESTE-PC.cmd para converter o sistema e aplicar os 5 Wallpapers imediatamente!
"""

import hashlib
import io
import json
import os
from pathlib import Path
import pycdlib

REPO_ROOT = Path(__file__).resolve().parent.parent
ISO_BUILDER_DIR = REPO_ROOT / "iso-builder"
DOCS_DIR = REPO_ROOT / "docs"
OUT_DIR = REPO_ROOT / "buda-toolbox" / "public" / "isos"

EDITIONS = [
    {
        "profile": "Nano",
        "filename": "BudaOS-10-Nano.iso",
        "vol_id": "BUDAOS_10_NANO",
        "wallpaper": "buda-03-nano-enso.jpg",
        "keep_store": "$false",
        "title": "BudaOS 10 Nano (Competitivo Extremo eSports)",
    },
    {
        "profile": "Lite",
        "filename": "BudaOS-10-Lite.iso",
        "vol_id": "BUDAOS_10_LITE",
        "wallpaper": "buda-04-lite-horizon.jpg",
        "keep_store": "$true",
        "title": "BudaOS 10 Lite (Notebooks & PCs Antigos)",
    },
    {
        "profile": "Nirvana",
        "filename": "BudaOS-10-Nirvana-Ultimate.iso",
        "vol_id": "BUDAOS_NIRVANA",
        "wallpaper": "buda-01-nirvana-gold.jpg",
        "keep_store": "$true",
        "title": "BudaOS 10 Nirvana Ultimate (Edicao Principal Zero-Trust)",
    },
    {
        "profile": "FortressMax",
        "filename": "BudaOS-10-Fortress-Max.iso",
        "vol_id": "BUDAOS_FORTRESS",
        "wallpaper": "buda-02-fortress-obsidian.jpg",
        "keep_store": "$true",
        "title": "BudaOS 10 Fortress Max (Blindagem Militar Zero-Trust)",
    },
    {
        "profile": "Master",
        "filename": "BudaOS-10-Master-AllInOne.iso",
        "vol_id": "BUDAOS_MASTER",
        "wallpaper": "buda-01-nirvana-gold.jpg",
        "keep_store": "$true",
        "title": "BudaOS 10 Master All-In-One (Todas as 4 Edicoes Inclusas)",
    },
]


def make_iso9660_name(name: str, is_dir: bool = False) -> str:
    clean = "".join(c if c.isalnum() else "_" for c in name.upper())
    if is_dir:
        return "/" + (clean[:30] or "DIR")
    if "." in name:
        stem, ext = name.rsplit(".", 1)
        s_clean = "".join(c if c.isalnum() else "_" for c in stem.upper())[:24] or "FILE"
        e_clean = "".join(c if c.isalnum() else "_" for c in ext.upper())[:3] or "DAT"
        return f"{s_clean}.{e_clean};1"
    return f"{clean[:26] or 'FILE'};1"


def build_autounattend_xml(profile: str) -> bytes:
    effective_profile = "Nirvana" if profile == "Master" else profile
    host = f"BUDA-{effective_profile[:8].upper()}"
    xml = f"""<?xml version="1.0" encoding="utf-8"?>
<!-- BudaOS 10 ({effective_profile}) — Dual-ISO Zero-Touch & Slipstream Autounattend -->
<unattend xmlns="urn:schemas-microsoft-com:unattend">
  <settings pass="windowsPE">
    <component name="Microsoft-Windows-International-Core-WinPE" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <SetupUILanguage><UILanguage>pt-BR</UILanguage><WillShowUI>OnError</WillShowUI></SetupUILanguage>
      <InputLocale>0416:00010416</InputLocale>
      <SystemLocale>pt-BR</SystemLocale>
      <UILanguage>pt-BR</UILanguage>
      <UILanguageFallback>en-US</UILanguageFallback>
      <UserLocale>pt-BR</UserLocale>
    </component>
    <component name="Microsoft-Windows-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <UserData>
        <AcceptEula>true</AcceptEula>
        <FullName>BudaOS User</FullName>
        <Organization>BudaOS {effective_profile}</Organization>
        <ProductKey><WillShowUI>Never</WillShowUI></ProductKey>
      </UserData>
      <EnableFirewall>true</EnableFirewall>
      <Diagnostics><OptIn>false</OptIn></Diagnostics>
    </component>
  </settings>
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS">
      <ComputerName>{host}</ComputerName>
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
          <Path>cmd.exe /c reg add "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa" /v RunAsPPL /t REG_DWORD /d 1 /f &amp;&amp; reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System" /v PromptOnSecureDesktop /t REG_DWORD /d 1 /f &amp;&amp; reg add "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Policies\\System" /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 2 /f</Path>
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
          <Description>Localiza unidade BudaOS e executa instalacao completa + 5 Wallpapers</Description>
          <CommandLine>powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$d = Get-PSDrive -PSProvider FileSystem | Where-Object {{ Test-Path ($_.Root + 'BudaOS\\modules\\04-PostInstall-Finalizer.ps1') }} | Select-Object -First 1; if ($d -and $d.Root -ne 'C:\\') {{ Copy-Item ($d.Root + 'BudaOS') 'C:\\BudaOS' -Recurse -Force }}; if (Test-Path 'C:\\BudaOS\\modules\\01-Debloat-Offline.ps1') {{ &amp; 'C:\\BudaOS\\modules\\01-Debloat-Offline.ps1' -Online }}; if (Test-Path 'C:\\BudaOS\\modules\\04-PostInstall-Finalizer.ps1') {{ &amp; 'C:\\BudaOS\\modules\\04-PostInstall-Finalizer.ps1' -EditionProfile {effective_profile} }}"</CommandLine>
          <RequiresUserInput>false</RequiresUserInput>
        </SynchronousCommand>
      </FirstLogonCommands>
    </component>
  </settings>
</unattend>
"""
    return xml.replace("\n", "\r\n").encode("utf-8")


def build_inplace_cmd(ed: dict) -> bytes:
    profile = ed["profile"]
    if profile == "Master":
        choice_block = """echo Escolha a Edicao BudaOS para instalar agora:
echo   [1] Nano         (~510 MB RAM - Competitivo Extremo)
echo   [2] Lite         (~580 MB RAM - Notebooks e PCs Fracos)
echo   [3] Nirvana      (~680 MB RAM - Padrao Principal Ultimate)
echo   [4] FortressMax  (Blindagem Militar + USB Storage Lock)
set /p ED_OPT="Opcao [Padrao=3]: "
set TARGET_ED=Nirvana
if "%ED_OPT%"=="1" set TARGET_ED=Nano
if "%ED_OPT%"=="2" set TARGET_ED=Lite
if "%ED_OPT%"=="3" set TARGET_ED=Nirvana
if "%ED_OPT%"=="4" set TARGET_ED=FortressMax"""
    else:
        choice_block = f"set TARGET_ED={profile}"

    cmd = f"""@echo off
chcp 65001 >nul
title {ed['title']} — Instalador Real BudaOS
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
cls
echo ============================================================================
echo   {ed['title'].upper()}
echo   Instalando 5 Wallpapers Oficiais + Motor Nirvana + Fortaleza BudaShield
echo ============================================================================
echo.
{choice_block}
echo.
echo [*] Copiando arquivos do BudaOS para C:\\BudaOS...
xcopy "%~dp0BudaOS\\*" "C:\\BudaOS\\" /E /I /Y >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\\BudaOS\\modules\\01-Debloat-Offline.ps1" -Online -KeepStoreAndXbox {ed['keep_store']}
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "C:\\BudaOS\\modules\\04-PostInstall-Finalizer.ps1" -EditionProfile %TARGET_ED%
echo.
echo [SUCESSO] BudaOS 10 (%TARGET_ED%) e os 5 Wallpapers foram instalados! Reinicie o PC.
pause
"""
    return cmd.replace("\n", "\r\n").encode("utf-8")


def build_slipstream_cmd(ed: dict) -> bytes:
    eff = "Nirvana" if ed["profile"] == "Master" else ed["profile"]
    cmd = f"""@echo off
chcp 65001 >nul
title {ed['title']} — Gerador de ISO Bootavel Unica (Rufus / Ventoy)
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
cls
echo ============================================================================
echo   CRIAR ISO BOOTAVEL COMPLETA DO WINDOWS 10 ({eff.upper()})
echo   Funde esta ISO do BudaOS (com os 5 Wallpapers) a uma ISO oficial da Microsoft
echo ============================================================================
echo.
set /p MS_ISO="Informe o caminho da sua ISO oficial do Windows 10 22H2 ou LTSC (.iso): "
set /p OUT_ISO="Onde salvar a ISO Bootavel final [Padrao=%USERPROFILE%\\Desktop\\BudaOS_10_{eff}_Bootable_x64.iso]: "
if "%OUT_ISO%"=="" set OUT_ISO=%USERPROFILE%\\Desktop\\BudaOS_10_{eff}_Bootable_x64.iso

xcopy "%~dp0BudaOS\\*" "%TEMP%\\BudaOS_Builder\\" /E /I /Y >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%TEMP%\\BudaOS_Builder\\Build-BudaOS-ISO.ps1" -SourceIso "%MS_ISO%" -ImageIndex 1 -EditionProfile {eff} -KeepStoreAndXbox {ed['keep_store']} -OutputIso "%OUT_ISO%"
echo.
pause
"""
    return cmd.replace("\n", "\r\n").encode("utf-8")


def build_readme_txt(ed: dict) -> bytes:
    txt = f"""================================================================================
  {ed['title']}
  Inclui a Colecao Oficial de 5 Planos de Fundo BudaOS + Fortaleza BudaShield
================================================================================

COMO INSTALAR DE VERDADE (3 FORMAS SUPORTADAS POR ESTA ISO):

1. FORMATACAO LIMPA EM MAQUINA VIRTUAL OU PENDRIVE DUPLO (ZERO-TOUCH):
   - No VirtualBox, VMware, Hyper-V, Proxmox ou PC com 2 unidades USB:
   - Coloque a ISO oficial limpa do Windows 10 (22H2 ou IoT LTSC) no Drive 1
     e anexe ESTA ISO ({ed['filename']}) no Drive 2.
   - Ligue a maquina! O instalador oficial da Microsoft detecta automaticamente
     o arquivo autounattend.xml e a pasta sources\\$OEM$ desta ISO e instala o
     BudaOS ja com os 5 Wallpapers e as 12 camadas Zero-Trust de fabrica!

2. GERAR ISO UNICA BOOTAVEL PARA RUFUS / VENTOY (~2.0 GB ESD):
   - De dois cliques nesta ISO no Windows para monta-la.
   - Execute "CRIAR-ISO-BOOTAVEL-UNICA.cmd" e aponte para uma ISO oficial do
     Windows 10. Ele gera a ISO bootavel UEFI+BIOS completa na sua Area de Trabalho!

3. CONVERTER SEU WINDOWS 10 ATUAL SEM FORMATAR (1 CLIQUE):
   - Execute "INSTALAR-AGORA-NESTE-PC.cmd" dentro desta ISO montada.
   - Aplica os 5 Wallpapers BudaOS imediatamente, compila os 3 binarios C# nativos
     (Timer 0.5ms, MemCleaner e LatencyProbe) e ativa o BudaShield Zero-Trust!
================================================================================
"""
    return txt.replace("\n", "\r\n").encode("utf-8")


class IsoHelper:
    def __init__(self, vol_id: str):
        self.iso = pycdlib.PyCdlib()
        self.iso.new(
            interchange_level=3,
            joliet=3,
            vol_ident=vol_id[:32],
            sys_ident="WIN32",
            pub_ident_str="BUDAOS_ZERO_TRUST_PROJECT",
            app_ident_str="BUDAOS_ISO_ENGINE_V2",
        )
        self.created_dirs = {"/"}
        self.used_iso_paths = set()

    def ensure_dir(self, rel_dir: str):
        rel_dir = rel_dir.strip("/")
        if not rel_dir:
            return
        parts = rel_dir.split("/")
        cur_joliet = ""
        cur_iso = ""
        for idx, p in enumerate(parts):
            cur_joliet += "/" + p
            if cur_joliet in self.created_dirs:
                # Lookup existing iso path
                cur_iso = self._dir_map[cur_joliet]
                continue
            cand = "".join(c if c.isalnum() else "_" for c in p.upper())[:12] or "DIR"
            iso_candidate = f"{cur_iso}/{cand}"
            n = 1
            while iso_candidate in self.used_iso_paths:
                iso_candidate = f"{cur_iso}/{cand[:9]}_{n}"
                n += 1
            self.used_iso_paths.add(iso_candidate)
            if not hasattr(self, "_dir_map"):
                self._dir_map = {"/": ""}
            self._dir_map[cur_joliet] = iso_candidate
            self.iso.add_directory(iso_path=iso_candidate, joliet_path=cur_joliet)
            self.created_dirs.add(cur_joliet)
            cur_iso = iso_candidate

    def add_bytes(self, rel_path: str, data: bytes):
        rel_path = rel_path.strip("/")
        if "/" in rel_path:
            parent, fname = rel_path.rsplit("/", 1)
            self.ensure_dir(parent)
            parent_iso = self._dir_map["/" + parent]
        else:
            fname = rel_path
            parent_iso = ""

        if "." in fname:
            st, ex = fname.rsplit(".", 1)
            st_c = "".join(c if c.isalnum() else "_" for c in st.upper())[:12] or "F"
            ex_c = "".join(c if c.isalnum() else "_" for c in ex.upper())[:3] or "BIN"
            base_iso = f"{parent_iso}/{st_c}.{ex_c};1"
        else:
            st_c = "".join(c if c.isalnum() else "_" for c in fname.upper())[:14] or "F"
            base_iso = f"{parent_iso}/{st_c};1"

        n = 1
        iso_p = base_iso
        while iso_p in self.used_iso_paths:
            if "." in fname:
                st, ex = fname.rsplit(".", 1)
                st_c = "".join(c if c.isalnum() else "_" for c in st.upper())[:9] or "F"
                ex_c = "".join(c if c.isalnum() else "_" for c in ex.upper())[:3] or "BIN"
                iso_p = f"{parent_iso}/{st_c}_{n}.{ex_c};1"
            else:
                iso_p = f"{parent_iso}/F_{n};1"
            n += 1

        self.used_iso_paths.add(iso_p)
        joliet_p = "/" + rel_path
        self.iso.add_fp(io.BytesIO(data), len(data), iso_path=iso_p, joliet_path=joliet_p)

    def add_tree(self, src_dir: Path, dest_prefix: str):
        for root, _, files in os.walk(src_dir):
            for f in sorted(files):
                full = Path(root) / f
                rel = full.relative_to(src_dir).as_posix()
                target = f"{dest_prefix.strip('/')}/{rel}"
                self.add_bytes(target, full.read_bytes())

    def write(self, out_file: Path):
        self.iso.write(str(out_file))
        self.iso.close()


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    manifest = []

    for ed in EDITIONS:
        builder = IsoHelper(ed["vol_id"])

        # 1. Root installers & Dual-Drive autounattend.xml
        builder.add_bytes("autounattend.xml", build_autounattend_xml(ed["profile"]))
        builder.add_bytes("INSTALAR-AGORA-NESTE-PC.cmd", build_inplace_cmd(ed))
        builder.add_bytes("CRIAR-ISO-BOOTAVEL-UNICA.cmd", build_slipstream_cmd(ed))
        builder.add_bytes("LEIA-ME-INSTALACAO.txt", build_readme_txt(ed))
        autorun = f"[autorun]\r\nlabel={ed['title']}\r\nopen=INSTALAR-AGORA-NESTE-PC.cmd\r\n".encode("utf-8")
        builder.add_bytes("Autorun.inf", autorun)

        # 2. Root Wallpapers Showcase folder (all 5 BudaOS photos easily accessible)
        builder.add_tree(ISO_BUILDER_DIR / "wallpapers", "Wallpapers")

        # 3. Complete BudaOS Engine at /BudaOS
        builder.add_tree(ISO_BUILDER_DIR, "BudaOS")
        if DOCS_DIR.exists():
            builder.add_tree(DOCS_DIR, "BudaOS/docs")

        # 4. Official Windows Setup $OEM$ structure so setup.exe auto-injects into C:\Windows\Web\Wallpaper\BudaOS & C:\BudaOS!
        builder.add_tree(ISO_BUILDER_DIR / "wallpapers", "sources/$OEM$/$$/Web/Wallpaper/BudaOS")
        builder.add_tree(ISO_BUILDER_DIR / "modules", "sources/$OEM$/$1/BudaOS/modules")
        builder.add_tree(ISO_BUILDER_DIR / "native", "sources/$OEM$/$1/BudaOS/native")
        builder.add_tree(ISO_BUILDER_DIR / "security", "sources/$OEM$/$1/BudaOS/security")
        builder.add_tree(ISO_BUILDER_DIR / "config", "sources/$OEM$/$1/BudaOS/config")
        builder.add_tree(ISO_BUILDER_DIR / "profiles", "sources/$OEM$/$1/BudaOS/profiles")
        builder.add_tree(ISO_BUILDER_DIR / "reverts", "sources/$OEM$/$1/BudaOS/reverts")
        builder.add_tree(ISO_BUILDER_DIR / "wallpapers", "sources/$OEM$/$1/BudaOS/wallpapers")

        out_iso = OUT_DIR / ed["filename"]
        builder.write(out_iso)

        sha256 = hashlib.sha256(out_iso.read_bytes()).hexdigest()
        size_kb = round(out_iso.stat().st_size / 1024, 1)
        size_mb = f"{out_iso.stat().st_size / (1024 * 1024):.2f} MB"
        manifest.append(
            {
                "profile": ed["profile"],
                "filename": ed["filename"],
                "title": ed["title"],
                "defaultWallpaper": ed["wallpaper"],
                "sizeBytes": out_iso.stat().st_size,
                "sizeFormatted": size_mb,
                "sha256": sha256,
            }
        )
        print(f"[ISO CRIADA] {ed['filename']} ({size_mb} | {size_kb} KB) SHA256={sha256[:16]}...")

    (OUT_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False), encoding="utf-8")
    sums_lines = [f"{m['sha256']}  {m['filename']}" for m in manifest]
    (OUT_DIR / "SHA256SUMS.txt").write_text("\n".join(sums_lines) + "\n", encoding="utf-8")
    print("[OK] Todas as 5 imagens .ISO reais e SHA256SUMS.txt gerados com sucesso!")


if __name__ == "__main__":
    main()
