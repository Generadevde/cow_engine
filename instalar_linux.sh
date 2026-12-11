#!/usr/bin/env bash
# Instala o Cow Studio no Linux (Linux Mint, Ubuntu e parecidos), só para o seu usuário (sem senha).
#
#   wget -qO- https://raw.githubusercontent.com/Generadevde/cow_engine/main/instalar_linux.sh | bash
#
# O que ele faz:
#   - baixa o Godot 4.7.2 (o motor por baixo) para ~/.local/share/cow-studio/godot
#   - baixa o Cow Studio para ~/.local/share/cow-studio/app
#   - cria o comando "cow-studio", o atalho no menu e na área de trabalho
# Rodar de novo reinstala o Studio (os seus projetos ficam em Documentos/Cow Studio e não são tocados).
# Para atualizar depois, use o botão "Atualizar" dentro do Studio.
set -e

REPO="Generadevde/cow_engine"
GODOT_VER="4.7.2"
BASE="$HOME/.local/share/cow-studio"
APP="$BASE/app"
GODOT_DIR="$BASE/godot"
GODOT_BIN="$GODOT_DIR/Godot_v${GODOT_VER}-stable_linux.x86_64"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VER}-stable/Godot_v${GODOT_VER}-stable_linux.x86_64.zip"
COW_URL="https://codeload.github.com/${REPO}/zip/refs/heads/main"

say() { printf '\n\033[1;33m%s\033[0m\n' "$1"; }

baixar() {
	if command -v curl >/dev/null 2>&1; then
		curl -fL --progress-bar -o "$2" "$1"
	elif command -v wget >/dev/null 2>&1; then
		wget -q --show-progress -O "$2" "$1"
	else
		echo "Preciso do curl ou do wget: sudo apt install curl"; exit 1
	fi
}

extrair() {
	if command -v unzip >/dev/null 2>&1; then
		unzip -q -o "$1" -d "$2"
	else
		python3 -m zipfile -e "$1" "$2"
	fi
}

if [ "$(uname -m)" != "x86_64" ]; then
	echo "Este instalador é para computadores x86_64 (Intel ou AMD de 64 bits)."; exit 1
fi

mkdir -p "$BASE" "$GODOT_DIR" "$HOME/.local/bin" "$HOME/.local/share/applications"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1. o Godot (só na primeira vez)
if [ ! -x "$GODOT_BIN" ]; then
	say "Baixando o Godot ${GODOT_VER} (uns 80 MB, uma vez só)…"
	baixar "$GODOT_URL" "$TMP/godot.zip"
	extrair "$TMP/godot.zip" "$GODOT_DIR"
	chmod +x "$GODOT_BIN"
fi

# 2. o Cow Studio
say "Baixando o Cow Studio…"
baixar "$COW_URL" "$TMP/cow.zip"
extrair "$TMP/cow.zip" "$TMP"
NOVO="$(find "$TMP" -maxdepth 1 -type d -name 'cow_engine-*' | head -n 1)"
if [ -z "$NOVO" ] || [ ! -f "$NOVO/project.godot" ]; then
	echo "O download do Cow Studio veio estranho. Tente de novo."; exit 1
fi
rm -rf "$APP.antigo"
if [ -d "$APP" ]; then mv "$APP" "$APP.antigo"; fi
mv "$NOVO" "$APP"
rm -rf "$APP.antigo"

# 3. preparar (o Godot lê os scripts e as imagens uma vez; leva alguns segundos)
say "Preparando…"
"$GODOT_BIN" --headless --path "$APP" --import >/dev/null 2>&1 || true

# 4. o comando, o menu e a área de trabalho
cat > "$HOME/.local/bin/cow-studio" <<EOF
#!/bin/sh
exec "$GODOT_BIN" --path "$APP" "\$@"
EOF
chmod +x "$HOME/.local/bin/cow-studio"

DESKTOP_FILE="$HOME/.local/share/applications/cow-studio.desktop"
cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=Cow Studio
Comment=Criar jogos em letras, sem código e sem internet
Exec="$HOME/.local/bin/cow-studio"
Icon=$APP/arte/icone.svg
Terminal=false
Categories=Development;Game;Graphics;
StartupNotify=true
EOF
chmod +x "$DESKTOP_FILE"
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$HOME/.local/share/applications" >/dev/null 2>&1 || true

AREA="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
if [ -d "$AREA" ]; then
	cp "$DESKTOP_FILE" "$AREA/cow-studio.desktop"
	chmod +x "$AREA/cow-studio.desktop"
	command -v gio >/dev/null 2>&1 && gio set "$AREA/cow-studio.desktop" metadata::trusted true >/dev/null 2>&1 || true
fi

VERSAO="$(grep -o 'config/version="[0-9.]*"' "$APP/project.godot" | grep -o '[0-9.]*' || true)"
say "Pronto: Cow Studio ${VERSAO} instalado."
echo "Abra pelo menu (Cow Studio), pelo atalho na área de trabalho, ou no terminal com: cow-studio"
echo "Seus projetos ficam em Documentos/Cow Studio. Para atualizar, use o botão \"Atualizar\" dentro do Studio."
