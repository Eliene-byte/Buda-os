#!/usr/bin/env python3
"""Empacota o Playbook AME do BudaOS em um .apbx (7z AES, senha 'malte').

Uso:
    .venv/bin/python tools/build_ame_playbook.py

Gera: ame-playbook/BudaOS-10-Nirvana-AME.apbx
O AME Wizard exige o arquivo 7z criptografado com a senha padrao 'malte'
e com playbook.conf na raiz do arquivo.
"""
import hashlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "ame-playbook"
OUT = SRC / "BudaOS-10-Nirvana-AME.apbx"

EXCLUDE_NAMES = {"README.md", "SHA256SUMS.txt", "logo-buda-source.png", OUT.name}
EXCLUDE_DIRS = {"__pycache__"}


def collect() -> list[Path]:
    files = []
    for path in sorted(SRC.rglob("*")):
        if path.is_dir():
            continue
        if path.name in EXCLUDE_NAMES:
            continue
        if any(part in EXCLUDE_DIRS for part in path.parts):
            continue
        files.append(path)
    return files


def main() -> int:
    try:
        import py7zr
    except ImportError:
        print("py7zr nao instalado. Rode: .venv/bin/pip install py7zr", file=sys.stderr)
        return 1

    required = [
        SRC / "playbook.conf",
        SRC / "playbook.png",
        SRC / "Configuration" / "main.yml",
        SRC / "Executables" / "BudaOS" / "Deploy-BudaOS.ps1",
    ]
    for req in required:
        if not req.exists():
            print(f"Arquivo obrigatorio ausente: {req}", file=sys.stderr)
            return 1

    files = collect()
    if OUT.exists():
        OUT.unlink()

    with py7zr.SevenZipFile(OUT, "w", password="malte", header_encryption=True) as archive:
        for path in files:
            archive.write(path, arcname=str(path.relative_to(SRC)))

    digest = hashlib.sha256(OUT.read_bytes()).hexdigest()
    size_kb = OUT.stat().st_size / 1024
    print(f"[OK] {OUT} ({size_kb:.0f} KB, {len(files)} arquivos)")
    print(f"SHA-256: {digest}")
    (SRC / "SHA256SUMS.txt").write_text(f"{digest}  {OUT.name}\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
