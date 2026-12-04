#!/usr/bin/env bash
# Lance Desk 404 avec le meilleur pilote d'affichage disponible, et dit si la carte graphique est utilisée.
# Usage : ./run.sh [options godot...]      (GODOT=/chemin/vers/godot ./run.sh pour choisir le binaire)
#         ./run.sh --dry-run               (affiche seulement ce qui serait essayé)
# Ordre des essais : Wayland natif (si la session est Wayland), puis X11 / XWayland (comportement par défaut).
# Un essai est abandonné s'il retombe sur un rendu logiciel (llvmpipe / softpipe / swrast) ; si tous sont logiciels,
# le premier est relancé (le jeu s'adapte alors tout seul : qualité réduite, voir docs/PERF.md).
set -u
cd "$(dirname "$(readlink -f "$0")")" || exit 1

GODOT="${GODOT:-}"
if [ -z "$GODOT" ]; then
	for c in "$HOME/Téléchargements/Godot_v4.7.2-stable_linux.x86_64" "$HOME/Downloads/Godot_v4.7.2-stable_linux.x86_64" "$(command -v godot 2>/dev/null)"; do
		if [ -n "$c" ] && [ -x "$c" ]; then GODOT="$c"; break; fi
	done
fi
if [ -z "$GODOT" ]; then echo "Godot introuvable : GODOT=/chemin/vers/godot ./run.sh" >&2; exit 1; fi

DRY=0
ARGS=()
for a in "$@"; do
	if [ "$a" = "--dry-run" ]; then DRY=1; else ARGS+=("$a"); fi
done

LOGDIR="${TMPDIR:-/tmp}/desk404-run"
mkdir -p "$LOGDIR"

# Candidats : "nom|options godot"
CANDS=()
if [ "${XDG_SESSION_TYPE:-}" = "wayland" ] && [ -n "${WAYLAND_DISPLAY:-}" ]; then
	CANDS+=("wayland|--display-driver wayland")
fi
CANDS+=("défaut (X11/XWayland)|")

is_soft() { grep -qiE 'llvmpipe|softpipe|swrast|software rasterizer' <<<"$1"; }
renderer_line() { grep -m1 -E 'Using Device|OpenGL API|Vulkan [0-9]' "$1" 2>/dev/null; }

if [ "$DRY" = 1 ]; then
	echo "Godot : $GODOT"
	for c in "${CANDS[@]}"; do echo "essai : ${c%%|*}  (${c#*|})"; done
	exit 0
fi

run_one() {   # $1 = options ; $2 = fichier journal ; $3 = "probe" (surveille puis rend la main) ou "final"
	# shellcheck disable=SC2086
	"$GODOT" --path . $1 --log-file "$2" "${ARGS[@]}" >/dev/null 2>&1 &
	echo $!
}

chosen=""
chosen_name=""
for c in "${CANDS[@]}"; do
	name="${c%%|*}"; opts="${c#*|}"
	log="$LOGDIR/$(echo "$name" | tr -c 'a-zA-Z0-9' '_').log"
	rm -f "$log"
	echo "Essai : $name ..."
	pid=$(run_one "$opts" "$log")
	line=""
	for _ in $(seq 1 40); do   # jusqu'à 10 s pour que le moteur annonce son renderer
		sleep 0.25
		line=$(renderer_line "$log")
		[ -n "$line" ] && break
		kill -0 "$pid" 2>/dev/null || break
	done
	if [ -z "$line" ]; then
		if kill -0 "$pid" 2>/dev/null; then
			# Godot n'écrit pas toujours sa ligne de renderer dans le journal à temps : le processus vit, on le garde.
			echo "  -> démarré ($name) ; F3 dans le jeu indique la carte graphique utilisée."
			wait "$pid"
			exit $?
		fi
		echo "  -> échec au démarrage (voir $log)"
		continue
	fi
	echo "  -> $line"
	if is_soft "$line"; then
		echo "  -> rendu logiciel, on essaie autre chose"
		kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
		[ -z "$chosen" ] && { chosen="$opts"; chosen_name="$name"; }
		continue
	fi
	echo "Carte graphique utilisée : $line"
	echo "Le jeu tourne (fermer la fenêtre pour terminer). F3 dans le jeu : mesures de performance."
	wait "$pid"
	exit $?
done

# Tout est logiciel (ou tout a échoué) : on relance le premier essai qui démarrait, en entier.
if [ -z "$chosen_name" ]; then chosen_name="défaut"; chosen=""; fi
echo "Aucun pilote n'a donné accès à la carte graphique : lancement en rendu logiciel ($chosen_name)."
echo "Voir docs/PERF.md (paquets Mesa, --rendering-driver...). Le jeu a réduit sa qualité de dessin automatiquement."
log="$LOGDIR/final.log"
# shellcheck disable=SC2086
"$GODOT" --path . $chosen --log-file "$log" "${ARGS[@]}" -- --fps
rc=$?
echo "Renderer : $(renderer_line "$log")"
exit $rc
