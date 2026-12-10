#!/usr/bin/env sh
# Abre o Tommy Laucher (Linux). Uso: ./JOGAR.sh [--port /caminho/do/port]
cd "$(dirname "$0")" || exit 1
if ! command -v python3 >/dev/null 2>&1; then
  echo "Python 3 nao encontrado. Instale python3 e python3-tk." >&2
  exit 1
fi
if ! python3 -c "import tkinter" >/dev/null 2>&1; then
  echo "Tkinter nao encontrado. Instale: Debian/Ubuntu 'sudo apt install python3-tk', Fedora 'sudo dnf install python3-tkinter', Arch 'sudo pacman -S tk'." >&2
  exit 1
fi
exec python3 tommy-laucher.py "$@"
