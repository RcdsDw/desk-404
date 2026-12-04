#!/usr/bin/env bash
# Exporte Desk 404 : ./tools/build.sh [windows|linux|all]   (par défaut : all)
#   ./tools/build.sh --install-templates   télécharge les modèles d'export Godot 4.7.2 (≈ 1 Go, une seule fois)
# Variables : GODOT=/chemin/vers/godot (défaut : ~/Téléchargements/Godot_v4.7.2-stable_linux.x86_64)
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-$HOME/Téléchargements/Godot_v4.7.2-stable_linux.x86_64}"
VERSION="4.7.2.stable"
TEMPLATES="$HOME/.local/share/godot/export_templates/$VERSION"
TPZ_URL="https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz"

if [[ "${1:-}" == "--install-templates" ]]; then
	tmp="$(mktemp -d)"
	echo "Téléchargement des modèles d'export (≈ 1 Go)…"
	curl -L --fail -o "$tmp/templates.tpz" "$TPZ_URL"
	mkdir -p "$TEMPLATES"
	unzip -q -o "$tmp/templates.tpz" -d "$tmp"
	cp -r "$tmp"/templates/* "$TEMPLATES"/
	rm -rf "$tmp"
	echo "Modèles installés dans $TEMPLATES"
	exit 0
fi

if [[ ! -d "$TEMPLATES" ]]; then
	echo "Les modèles d'export Godot $VERSION ne sont pas installés ($TEMPLATES)."
	echo "Deux solutions :"
	echo "  1) ./tools/build.sh --install-templates"
	echo "  2) Dans l'éditeur Godot : Éditeur > Gérer les modèles d'exportation > Télécharger et installer."
	exit 1
fi

target="${1:-all}"
mkdir -p build/windows build/linux
# On régénère le cache des ressources avant l'export.
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

if [[ "$target" == "windows" || "$target" == "all" ]]; then
	"$GODOT" --headless --path . --export-release "Windows Desktop" build/windows/Desk404.exe
	echo "→ build/windows/Desk404.exe"
fi
if [[ "$target" == "linux" || "$target" == "all" ]]; then
	"$GODOT" --headless --path . --export-release "Linux" build/linux/Desk404.x86_64
	echo "→ build/linux/Desk404.x86_64"
fi
