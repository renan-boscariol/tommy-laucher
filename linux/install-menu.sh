#!/usr/bin/env sh
# Cria a entrada "Tommy Laucher" no menu de aplicativos (so para o seu usuario).
dir="$(cd "$(dirname "$0")" && pwd)"
icon="$dir/assets/tommy-laucher.ico"; [ -f "$icon" ] || icon="$dir/../assets/tommy-laucher.ico"
dest="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
mkdir -p "$dest"
cat > "$dest/tommy-laucher.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Tommy Laucher
Comment=Launcher grafico
Exec=$dir/JOGAR.sh
Path=$dir
Terminal=false
Categories=Game;
Icon=$icon
EOF
chmod +x "$dir/JOGAR.sh"
echo "Entrada criada em $dest/tommy-laucher.desktop"
