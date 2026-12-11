# Desk 404 — contrat d'architecture (partagé entre tous les contributeurs)

Jeu idle chill, Godot 4.7 / GDScript typé, 1280×720, style **« V3 » peint façon gouache** (validé par l'utilisateur le
7 déc. 2026), bureau des objets trouvés de l'au-delà. Âmes, objets, stagiaires squelettes, décor du sous-sol et écrans
d'accueil et de pause sont des **images** (`art/`, produites par les sources Python de `dev/styles/v3_src/`) ; l'interface
est dessinée par code (`Sketch`) avec la palette V3.
Langue de tous les textes joueur : **français**, tutoiement, phrases courtes, humour et une touche de chaleur (charte au §7
de `CLAUDE.md`).

## Direction artistique (règles dures)
- Palette : constantes de `scripts/art/sketch.gd` (INK, INK_SOFT, PAPER, PAPER_DARK, CREAM, WOOD*, GOLD, STONE, SAGE,
  DUST_BLUE, ACCENT, STAMP), couleurs à peine pastel. Les auras d'émotion sont dans `ItemsData.EMOTIONS`. `ACCENT`
  (violet) = sélection/boutons actifs/tampons ; `STAMP` (rouge passé) = alertes et tampon uniquement, avec parcimonie.
  Couleurs de texte : `Access.ink_col`, `soft_col`, `alert_col`, `accent_col` (elles suivent le contraste élevé).
- Polices : `Ui.title` (Special Elite, machine à écrire : titres, tampons, étiquettes) ; `Ui.body`
  (Patrick Hand : texte, nombres) ; `Ui.hand` (Caveat : annotations). Texte dessiné via `Sketch.text(...)`,
  `Sketch.title(...)`, `Sketch.stamp(...)` ; jamais `ThemeDB.fallback_font`.
- Dessin de l'interface : `Sketch.shape/rrect/circle/line`, trait propre, ombre violette douce. Pour un petit rayon (<8) ou
  une forme minuscule, éviter les polygones qui s'auto-intersectent (échec de triangulation). Jamais de doublons de
  points consécutifs dans un polygone rempli.
- Jamais de plaque claire derrière un texte posé sur le décor : un léger liseré crème autour des lettres. Aucun nom de
  touche ni phrase d'aide dans l'interface (les touches sont listées dans Réglages → Touches).

## Fichiers et propriétaires
Chaque contributeur n'écrit QUE dans ses fichiers. Besoin d'un changement ailleurs → le dire dans le rapport final.

| Fichier(s) | Propriétaire |
|---|---|
| `scripts/autoload/game.gd`, `save_manager.gd`, `scripts/ui/counter.gd`, `floor_row.gd`, `main.gd`, `overlay.gd`, `scripts/data/floors_data.gd`, `project.godot` | intégrateur (lead) |
| `scripts/autoload/audio.gd`, `tools/make_audio.py`, `audio/*` | audio |
| `scripts/data/dossiers_data.gd`, `scripts/ui/dossiers_view.gd` | narration |
| `scripts/ui/workshop_view.gd` | atelier |
| `scripts/data/skills_data.gd`, `scripts/ui/skill_tree_view.gd` | compétences |
| `scripts/ui/item_view.gd`, `spirit_view.gd`, `background.gd`, `scripts/data/items_data.gd` (couleurs seulement) | direction artistique |
| `scripts/ui/trailer.gd`, `scenes/trailer.tscn`, `art/bande_annonce/*`, `dev/trailer_test.gd` | bande-annonce |

## Vues plein écran
`DossiersView`, `SkillTreeView`, `WorkshopView` sont des `Control` (`class_name`) de taille `Ui.VIEW_RECT.size`
(832×612), ajoutés par le lead dans un `Overlay` à la position `Ui.VIEW_RECT.position`. Elles dessinent leur propre
fond (formulaire/feuille crème avec `Sketch.rrect`), gèrent leur propre souris, et se rafraîchissent via
`_process` + `queue_redraw()` (les états viennent de `Game`). Le titre de l'écran et le bouton « Fermer » sont
fournis par l'`Overlay`, pas par les vues.

## API de `Game` (autoload) disponible pour tous
```
# Ressources (BigNum = scripts/core/big_num.gd : add, sub, mul_f, gte, format(), is_zero(), to_float())
Game.ee: BigNum            # Éclats d'Éther
Game.pn: BigNum            # Poussière de Nostalgie (monnaie de l'arbre de compétences + réparations)
Game.tk: int               # Tampons Karmiques (prestige)

# Stats (agrégées depuis compétences + dossiers)
Game.stat(key: String) -> float

# Compétences
Game.skill_level(id: String) -> int
Game.skill_cost(id: String) -> BigNum        # coût PN du prochain niveau
Game.skill_available(id: String) -> bool     # branche débloquée ET prérequis remplis
Game.can_buy_skill(id: String) -> bool       # available + niveau < max + PN suffisants
Game.buy_skill(id: String) -> bool
Game.branch_unlocked(branch: int) -> bool    # branches 0..2 toujours ; branche 3 (cachée) après 5 dossiers

# Dossiers
Game.dossier_done(id: int) -> bool
Game.dossiers_done: Array[int]               # ids restaurés

# Salle d'attente (étage Rêves) : 2 âmes + waiting_slots ; sans choix, la première passe ; un dossier passe toujours devant
Game.waiting_capacity() -> int               # 0 sans l'étage Rêves
Game.waiting_souls() -> Array[Dictionary]    # copies : emotion, dossier (-1 si âme ordinaire), perso, seed, uid, chosen
Counter.call_waiting(i: int) -> bool         # le joueur choisit l'âme i (elle passe à la prochaine arrivée)
# signal Game.waiting_changed

# Capsules de remerciement (étage Tubes) : Game décide (2 à 4 min, ÷ capsule_rate), CapsuleTray (enfant de Counter) montre et ouvre
Game.capsules_waiting: int                   # capsules posées sur le guichet (0 à CAPSULE_WAITING_MAX = 3, sauvegardé) : elles attendent
Game.open_capsule() -> Dictionary            # {ee, pn: BigNum, word: int, new: bool} ; {} si aucune capsule
Game.thanks_words: Array[int]                # mots de merci collés au carnet (ThanksData, sauvegardé, gardé à la réincarnation)
Game.thanks_complete() -> bool               # carnet complet : capsule_value + THANKS_BONUS (0,5), note `thanks_complete`
# signaux Game.capsule_dropped, Game.capsule_opened(ee, pn). Rien ne tombe pendant un récit (story_reading), quand un
# écran couvre le guichet (capsule_hold), en pause, hors ligne, ni tant que trois capsules attendent.

# Signes des mini-jeux (Archives : « fiche », Direction : « formulaires ») : au guichet (MinigameSigns, ajouté par Main)
Game.minigame_signs: Array[String]           # signes en attente, dans l'ordre d'arrivée (SIGN_MAX = 3 de chaque, sauvegardé)
Game.signs_of(kind: String) -> int
Game.take_sign(kind: String) -> bool         # le plus ancien de cette sorte s'en va (clic sur la pile : le mini-jeu s'ouvre)
# un signe toutes les SIGN_EVERY = 15 âmes servies (sign_toward, sauvegardé), les deux sortes en alternance ;
# signal Game.minigame_signs_changed

# Divers (refonte des boosts)
Game.is_night() -> bool                      # moment « nuit » du décor (Background.moment_at)
Game.returned_items: Array[int]              # objets différents déjà rendus (sauvegardé ; Registre des Objets Rendus)
Game.archives_bonus() -> float               # +4 % par dossier restauré (+0,04 point par niveau d'Archives au-delà du 1er)
Game.job_slip() -> void                      # l'Atelier signale un fragment lâché loin de sa place (Mains Douces perdues)

# Atelier (un seul travail à la fois)
Game.current_job: Dictionary                 # {} si aucun. Clés : item_id:int, fragments:int (3..5), emotion:int,
                                             #   dossier:int (-1 si objet ordinaire), placed:int, assembled:bool, progress:float 0..1
Game.has_job() -> bool
Game.job_piece_placed() -> void              # la vue appelle ceci à chaque fragment correctement posé
Game.repair_pn_cost(job: Dictionary) -> BigNum   # PN consommés au total pour la réparation
Game.repair_duration(job: Dictionary) -> float   # secondes pour 100 % (déjà divisé par stagiaires et compétences)
Game.intern_count() -> int                   # niveau de l'Atelier = nombre de stagiaires squelettes
# Réparation : dès que assembled == true, Game fait avancer progress en consommant les PN (le lead gère ça).
# Signaux : Game.job_started(job), Game.repair_finished(job, summary: Dictionary{pn: BigNum, dossier: int})
```

## Stats (SEULES clés autorisées dans `skills_data.gd` et `dossiers_data.gd`)
Un effet = `{"stat": clé, "mode": "add"|"mul", "per_level": float}` (compétence) ou `{"stat", "mode", "value"}` (dossier).
`add` : stat += valeur×niveau. `mul` : stat *= valeur^niveau. Valeurs par défaut entre parenthèses.

| clé | défaut | rôle |
|---|---|---|
| `prod_mult` | 1 | multiplicateur de production passive (EE/s) |
| `reward_mult` | 1 | multiplicateur de la récompense des âmes servies à la main |
| `spawn_delay_mult` | 1 | multiplicateur du délai entre deux âmes (<1 = plus rapide) |
| `reveal_chance` | 0 | chance (0..1) que l'objet de l'âme soit révélé d'office (Scanner d'Aura) |
| `repair_cost_mult` | 1 | multiplicateur du coût en PN des réparations |
| `repair_speed_mult` | 1 | multiplicateur de vitesse de réparation |
| `auto_assemble` | 0 | niveau du stagiaire assembleur (équipement) : pose seul un fragment toutes les 12 / 7 / 3,5 s si les PN couvrent la réparation, et seulement l'Atelier fermé (`Game.assemble_hold`, posé par WorkshopView) |
| `combo_max` | 1 | plafond du combo « Rythme du Tampon » (1 = pas de combo ; max prévu 5) |
| `rare_soul_chance` | 0.06 | chance qu'une âme soit un Dossier Prioritaire (dès que l'Atelier est acheté) |
| `grind_unclaimed` | 0 | >0 : Flux Tendu, une âme non servie après 10 s est broyée en PN |
| `all_floors_bonus` | 0 | bonus de production de chaque étage par AUTRE étage débloqué (0.25 = +25 %) |
| `catharsis` | 0 | >0 : chaque objet restauré déclenche ×3 de production pendant 30 s |
| `pn_gain_mult` | 1 | multiplicateur des PN gagnés |
| `tk_gain_mult` | 1 | multiplicateur des TK gagnés au prestige |
| `waiting_slots` | 0 | âmes de plus en salle d'attente (étage Rêves : 2 + ce nombre) |
| `capsule_rate` | 1 | fréquence des capsules de remerciement (étage Tubes ; délai 2 à 4 min ÷ ce nombre) |
| `capsule_value` | 1 | valeur d'une capsule, en minutes de production |
| `capsule_pn` | 0 | part des capsules qui contiennent aussi de la Poussière (0.25 = une sur quatre ; `Game.CAPSULE_PN` × gain de PN) |
| `recycle_pn` | 0 | PN laissés par chaque intrus que le Tri Magnétique retire du tapis |
| `night_prod` | 0 | bonus de production la nuit (moment « nuit » du décor) |
| `night_reward` | 0 | bonus de récompense la nuit, pour les âmes servies à la main (pas par le bras) |
| `returned_item_bonus` | 0 | bonus de production par objet différent déjà rendu (`Game.returned_items`) |
| `clean_repair_bonus` | 0 | bonus de PN d'une réparation dont tous les fragments ont été posés à la main sans faux pas |
| `chain_step` | 0.5 | ce que chaque cran d'Affinité ajoute à la récompense |
| `chain_extra` | 0 | crans d'Affinité en plus du plafond de l'étage Amours |
| `market_top` | 1.5 | plus haut cours de la Bourse |
| `market_floor` | 0.5 | plus bas cours de la Bourse (plafonné à 1 : Clé Perdue, jamais sous ×1) |
| `buff_time_mult` | 1 | durée du bonus « Restauré » |
| `magnet_extra` | 0 | intrus de plus retirés par le Tri Magnétique |
| `combo_window` | 15 | secondes pendant lesquelles le Rythme tient sans nouvelle âme servie |
| `skip_vague` | 0 | >0 : l'âme donne tout de suite l'indice précis |
| `combo_guard` | 0 | >0 : une erreur ne fait plus tomber le Rythme |
| `forgive_first` | 0 | >0 : la première erreur de chaque âme est classée sans suite (Formulaire de réclamation) |
| `plant_pn` | 0 | bonus de PN de la Plante grasse (× `plant_mult`) |
| `plant_mult` | 1 | multiplicateur de `plant_pn` |

Retirées le 8 déc. 2026 (refonte des boosts) : `patience_grace`, `auto_pick_level`, `double_stamp_chance`, `compound_rate`,
`insist_mult`, `mistake_penalty` ; une clé inconnue est ignorée par `Game.stat`.

Compétence liée à un étage : champ facultatif `"floor": Game.F_*` dans `skills_data.gd`. Elle reste verrouillée
(`Game.skill_floor_missing(id) >= 0`) tant que l'étage n'est pas acheté ; l'arbre affiche « Requiert : … ».

## Objets (ItemView / ItemsData)
- Ids 0..7 : objets ordinaires (existants). Ids **100..114** : objets des 15 Dossiers Prioritaires :
  100 montre à gousset arrêtée à 14h12 · 101 partition déchirée · 102 balle de tennis mâchouillée · 103 boussole
  fêlée · 104 cerf-volant · 105 carnet de poèmes · 106 lunette d'astronome · 107 arrosoir · 108 gant de boxe ·
  109 dé à coudre · 110 nez de clown · 111 appareil photo à soufflet · 112 harmonica · 113 bague · 114 lampe de poche.
- `ItemView` : nœud 120×130, icône centrée en (60, 58). Chaque objet est une image V3 (`art/objets/NNN.png` posé sur son
  ombre, `NNN_b.png` brisé en deux, `grand/NNN.png` seul et centré pour l'Atelier ; produites par
  `dev/styles/v3_src/export_objets.py`) ; une image absente est une erreur d'export, signalée une fois. Propriétés :
  `item_id`, `dim`, `show_label`, `label_on_hover`, `broken` (image brisée), `special` (médaillon doré : objet de dossier,
  jamais sur le tapis), `large` (Atelier), `flash` (mauvais objet, 0..1). Pour un id ≥ 100 le libellé vient de
  `DossiersData`, sinon de `ItemsData.ITEMS`.
- `SpiritView` (Control 260 × 340, style V3) : un personnage dessiné du répertoire `SpiritRoster` (`scripts/art/spirit_roster.gd`,
  généré avec les images `art/fantomes/<id>.png` et `<id>_alt.png` par `dev/styles/v3_src/export_fantomes.py` ; 60 âmes
  ordinaires, 15 par émotion, et une par dossier 100..114). `setup_soul(emo: int, dossier := -1, graine := 0, perso := "")` :
  le personnage `perso` s'il existe (âme qui revient chercher son objet réparé), sinon celui du dossier, sinon un personnage de
  l'émotion tiré avec `graine` hors des six derniers montrés (`static pick(emo, graine) -> String`, `static forget_recent()`).
  Lecture : `character_id` ("" avant la première âme), `emotion`, `dossier_id`, `soul_seed`. État : `patience` (0..1 : jauge,
  trépignement vers la fin), `happy` (saut de joie, jauge retirée), `story_mark` (« ? » rouge au-dessus de la tête : dossier qui
  a une histoire à raconter), `pulse()` (rebond d'une syllabe), `show_gauge` et `gauge_pos`, `show_aura` (false : ni aura ni
  signes de l'émotion, pour l'écran titre). Images chargées à l'installation, en arrière-plan (direct en headless) :
  `ensure_loaded()` les attend, `is_ready_to_show()`, `has_image()`, `static request(id)` pour précharger. Repères :
  `FEET` (130, 275) = milieu du bas de l'ourlet, `BOX`, `click_rect()` ; signal `pressed`. Plus de `special` ni de
  `dossier_look` : un dossier se reconnaît à son personnage et à son « ? ».

## Audio (`Audio`, autoload)
`Audio.sfx(name)` avec name ∈ `stamp` (clac sec du tampon), `pneu` (shhh-plop), `ting` (cristallin, restauration),
`paper` (bruissement), `click` (UI), `buy` (achat), `error` (mauvais objet), `fusion`, `reveal` (bulle de pensée),
`piece` (fragment posé), `type` (frappe de machine à écrire, variante aléatoire), `type_space`, `type_return` (retour de chariot + clochette), `whoosh` (ouverture d'écran), `hover` ; sons d'interface (11 déc. 2026) : `onglet` (onglet de carton qu'on tourne), `stylo` (lot d'achat entouré), `cran` (curseur de volume), `craie` (âme appelée au tableau de la Bourse), `papillon` (ailes), `confettis` (curiosité trouvée), `registre_replie` et `registre_ouvre` (la colonne de droite qui glisse hors de l'écran et revient). `Audio.cran(v)` (le cran d'un curseur réglé à v ∈ 0..1, plus aigu vers le haut), `Audio.voice_sample()` (une syllabe de fantôme au niveau des voix), `Audio.sfx_count` / `Audio.sfx_last` (lectures relevées, pour les tests). `Audio.start_music()` (3 morceaux en boucle aléatoire + ambiance), `Audio.duck(on: bool)` (baisse la musique d'environ 4 dB quand un écran plein est ouvert), `Audio.set_volume(bus: String, v: float)` avec bus ∈ `master`,
`sfx`, `music` (v ∈ 0..1), `Audio.get_volume(bus) -> float`. Les réglages sont persistés par `Audio` lui-même
(`user://settings.cfg`).
Mixage : bus `SFX` (compresseur doux), `Music`, `Ambience` (envoyé vers `Music`, donc suit le curseur Musique et le ducking), limiteur dur sur `Master` (plafond -1 dB). `Audio` filtre les rafales : délai minimal par son (`MIN_GAP_BY`) et voix max par son (`MAX_VOICES_BY`) ; il joue aussi tout seul un `fusion` après `Game.dossier_restored`. Les .wav sont calés sur un RMS commun (`make_audio.py`, `RMS_STD`).

## Titres « machine à écrire »
`Typewriter` (`scripts/ui/typewriter.gd`) écrit un texte lettre par lettre avec les sons `type`, `type_space`, `type_return`. Les titres importants en `Ui.title` (titres d'écrans, introduction, notes de service) l'utilisent ; le texte courant (Patrick Hand) s'affiche normalement.

## Narration — contrats de données (v2)
Référence créative : `docs/NARRATION.md` (la bible : ton, personnages, arc, révélation, fins). Tout texte joueur est en français.

### Fiches d'âme ordinaires — `scripts/data/souls_lore.gd` (`class_name SoulsLore`)
`static func generate(emotion: int, item_id: int, sd: int, perso: String = "") -> Dictionary` — déterministe pour une même graine `sd`.
`perso` : identifiant du dessin de l'âme (`SpiritView.character_id`) ; connu de `SoulsPersonas`, la fiche est celle de son personnage,
sinon (vide ou inconnu) la fiche générique. Clés renvoyées :
`name` (prénom + nom, ou petit nom), `age` (int), `job` (métier ou condition), `death` (cause du décès, 1 ou 2 phrases légères ≤ 110 car. ;
pour une âme animale, sa plus belle bêtise), `death_label` (libellé de la ligne de cause : « Décès », ou « Plus belle bêtise » pour une
âme animale), `last_words` (dernière parole, ≤ 70 car. ; pour un animal, ce qu'il dit au guichet), `item_line` (lien avec l'objet perdu
`item_id` 0..59, ≤ 110 car.), `broken_line` (remarque si l'objet est brisé, ≤ 90 car.), `serve_line` (remarque du guichetier une fois
l'âme servie, ≤ 90 car., sans un mot sur la mort).
Sur la fiche, à 14 px : cause et libellé deux lignes, `item_line` deux, `broken_line` une, `serve_line` deux lignes manuscrites.
Les phrases s'accordent au sexe de l'âme ; les objets 8 à 59 ne sont jamais accordés. Grands pools pour éviter les répétitions.
La fiche s'affiche dès le premier indice : ni `item_line` ni `death` ne nomment l'objet (`names_item(s, item_id)` le détecte ; une
cause qui le nommerait est retirée au tirage).
`static func dossier_label(d: Dictionary) -> String` et `dossier_death(d: Dictionary) -> String` : libellé et cause d'une fiche de
Dossier Prioritaire (clé facultative `death_label` du dossier, « Plus belle bêtise » pour Barnabé ; l'écran des Dossiers s'en sert
aussi). `dossier_item_line(d: Dictionary) -> String` : sa ligne d'objet, sans le nom de l'objet.

### Âmes dessinées — `scripts/data/souls_personas.gd` (`class_name SoulsPersonas`)
`const PERSONAS := {id: {"emotion", "animal", "fem", "age": [min, max], "names"?, "jobs", "deaths", "words", "general"?}}` : les
60 âmes de `SpiritRoster` (ids de `SpiritView.character_id`). 2 à 4 métiers (≤ 40 car.), 4 à 6 causes ou bêtises, 2 ou 3 paroles
(≤ 70 car.). Une âme humaine prend une cause générale une fois sur trois (`"general": false` l'en empêche) ; une âme animale, jamais.
`label_of(p)` donne « Décès » ou « Plus belle bêtise ». Vérifié par `dev/personas_test`.

### Notes de service — `scripts/data/memos_data.gd` (`class_name MemosData`)
`const MEMOS := [{"id": "unique", "trigger": clé, "from": "expéditeur", "text": "…"}]` (≤ 170 car. par note).
Plusieurs notes peuvent partager un `trigger` (on affiche d'abord les non vues). Clés de déclencheur (SEULES autorisées) :
`start`, `idle_return` (retour après plus d'1 h d'absence), `souls_10`, `souls_50`, `souls_100`, `souls_250`, `souls_500`, `souls_1000`,
`souls_2500`, `first_impatient`, `first_wrong`, `floor_0` … `floor_7` (premier achat de l'étage), `first_job` (premier objet brisé envoyé à
l'Atelier), `repairs_10`, `repairs_50`, `dossier_1` … `dossier_15` (n-ième dossier restauré), `hidden_branch`, `first_skill`, `combo`,
`chain`, `market`, `prestige_1`, `prestige_3`, `prestige_10`, `vault_ready` (les 15 dossiers sont restaurés), `ending_door`,
`ending_director`, `cosmic_1`, `cosmic_3`, `random` (notes d'ambiance tirées de temps en temps ; en prévoir beaucoup),
`equip_<id>` (premier achat d'une amélioration), `first_capsule` (première capsule de remerciement ouverte), `thanks_complete`
(carnet des mots de merci complet), `boosts_refund`
(une vieille sauvegarde a été remboursée des boosts retirés, quelques secondes après le chargement).
Étages : 0 Guichet, 1 Tri Magnétique, 2 Atelier, 3 Tubes Pneumatiques, 4 Archives, 5 Rêves Oubliés, 6 Amours Manquées, 7 Direction.

### Dossiers Prioritaires — `scripts/data/dossiers_data.gd`
Format existant conservé (id, number, name, job, emotion, item_name, story[3 fragments], bonus, bonus_text ; ne pas changer id/emotion/bonus).
Champs ajoutés : `age` (int), `death` (cause du décès, humour noir ≤ 110 car.), `epitaph` (≤ 80 car.), `serve_line` (note sèche du
guichetier quand l'âme est servie ≤ 90 car.), `restored_line` (pensée de Numéro 404 quand l'objet est restauré : le moment poignant, ≤ 150 car.), `post_reveal` (une phrase, ≤ 140 car., affichée dans le classeur UNIQUEMENT après la révélation du coffre : elle relit ce dossier à la lumière de la vérité ; pour le dossier n°404 elle prolonge la révélation).

### Fin du jeu — `scripts/data/ending_data.gd` (`class_name EndingData`)
```
const SCENES := [{"title": "…", "lines": ["…", "…"]}]        # la révélation du coffre ; 7 à 10 scènes de 2 à 6 lignes (≤ 140 car.)
const CHOICE := {"prompt": "…", "door": {"label": "Traverser la porte", "hint": "…"}, "director": {"label": "Devenir le Directeur", "hint": "…"}}
const EPILOGUE_DOOR := ["…"]       const EPILOGUE_DIRECTOR := ["…"]
const CREDITS := [{"role": "…", "name": "…"}]                 # générique, en clin d'œil à l'administration de l'au-delà
const AUTHOR_LINE := "…"                                       # dernière ligne du générique
```

## Boucle de jeu v2 : le fantôme parle (indices), le tapis défile
- L'âme ne montre plus son objet : elle le DÉCRIT dans une bulle (texte tapé). Un clic sur l'âme donne l'indice 1 (vague, drôle) ; un second clic donne l'indice 2 (précis, drôle) au prix d'un peu de patience. Le joueur choisit l'objet sur un tapis roulant qui défile (6 à 12 objets selon l'avancée). Mauvais objet : l'âme réagit par une réplique, la patience monte et la récompense baisse.
- Objets ordinaires : ids 0..27 (`ItemsData.ITEMS`, 7 par émotion) ; objets de dossier : 100..114.
- `ClueData` (`scripts/data/clues_data.gd`) : `static func clue(item_id: int, level: int, sd: int) -> String` (niveau 1 : vague ≤ 120 car. ; niveau 2 : précis ≤ 130 car. ; JAMAIS le nom de l'objet ni un synonyme direct ; humour noir ; ces lignes sont le principal vecteur comique du jeu), `wrong_line(sd)`, `impatient_line(sd)`, `waiting_line(sd)` (l'âme patiente pendant la réparation), `thanks_line(sd)` (ses derniers mots en partant) : ≤ 90 car. chacune, ≥ 60 variantes par pool. Déterministe pour une même graine.
- `ItemView` : les noms d'objet ne s'affichent qu'au survol ; aucune marque ne doit distinguer l'objet attendu sur le tapis (ni fissures, ni liseré).

## Objets v3 (60) et stats d'équipement
- Objets ordinaires : ids 0..59 (15 par émotion, voir `ItemsData.ITEMS`) ; objets de dossier 100..114. Les ids 28..59 sont nouveaux : ils ont besoin d'une icône (ItemView) et de leurs indices (ClueData : 6 de niveau 1 + 5 de niveau 2 chacun).
- Nouvelles stats (équipement du guichet, achetées en EE) : `belt_speed_mult` (1, vitesse du tapis tenu), `belt_accel` (0, le tapis démarre et s'arrête plus vite), `belt_auto` (0, fraction de la vitesse maximale appliquée sans rien tenir), `ear_level` (0, l'âme est écoutée automatiquement), `arm_level` (0, un bras attrape l'objet attendu quand il passe devant lui).
- Le tapis n'avance QUE quand on maintient le bouton rond (ou Espace) ; le moteur auto le fait avancer lentement tout seul.
  Aucun mot n'est écrit sur ce bouton ni dessous (une flèche suffit) ; la bulle de la toute première âme explique le guichet.

## v4 : humour partout, améliorations visibles, « satisfaisant »
Mot d'ordre du jeu : **satisfaisant** (visuel, sonore, humoristique), chill mais jamais cérémonieux : on rit souvent, petit.

### `BanterData` (`scripts/data/banter_data.gd`) : le fantôme bavarde
`static func arrival_line(sd) -> String` (salut en arrivant, drôle, ≤ 80 car.), `mutter_line(sd)` (marmonne en attendant : digressions, plaintes, souvenirs, ≤ 90), `fast_line(sd)` (réagit quand le tapis défile très vite, ≤ 80), `grab_line(sd)` (le bras mécanique attrape son objet sur le tapis et le lui tend, ≤ 80), `tickle_line(sd)` (on le chatouille ; sert aussi dans la file de l'écran d'accueil, ≤ 70), `praise_line(sd)` (le bon objet est trouvé vite, ≤ 80), puis des pools SUPPLÉMENTAIRES `wrong_line`, `impatient_line`, `waiting_line`, `thanks_line` (≤ 90) qui complètent ceux de `ClueData`. ≥ 100 variantes par fonction. Déterministe pour une graine. Ces pools servent à toutes les âmes : rien sur le corps, le métier, la famille ou la mort de celle qui parle, aucun accord de genre (ni pour l'âme ni pour le joueur), aucun mot qui ressemble à un indice d'objet avant l'indice, aucun chiffre sauf « 4h04 ». `line(kind, dossier_id, sd)` : pool générique si `dossier_id < 0`, sinon `dossier_line` (`DOSSIER_SPECIAL[id][kind]` s'il existe, sinon le pool commun `DOSSIER_POOLS[kind]`). `hello_for(perso, sd)` : salut personnel de l'âme dessinée `perso` (`PERSO_HELLO`, trois par personnage de `SoulsPersonas`, ≤ 90, accordé à son genre), `""` si inconnu ; le guichet le tire une arrivée sur deux. `no_clue_line(dossier_id, sd)` : réplique propre d'un fantôme de dossier qu'on fouille avant de l'écouter (Barnabé seulement), `""` sinon. `welcome_line()` : accueil du tout premier fantôme, ≤ 150, aucune touche nommée. Temps de lecture d'une bulle : `Counter.read_secs(texte)` (0,6 s + 18 car. par seconde), plancher des répliques passagères ; au départ, l'âme ne dit qu'une réplique (celle sur le bras s'il l'a servie, sinon `praise` ou `thanks`), sa bulle reste ouverte jusque-là pendant qu'elle s'en va et se ferme au plus tard à l'entrée de la suivante : le rythme des âmes ne change pas. Elle a fini de la dire avant que la suivante n'entre (`Counter.parting`, `HURRY` : 60 car./s, plus vite s'il le faut, `_say(texte, vitesse, hurried)` ; la suivante entre d'autant plus vite).

### `FlavorData` (`scripts/data/flavor_data.gd`) : le ton de l'interface
`UPGRADES` (dict id → {"name", "desc" ≤ 110 car. qui garde l'effet chiffré, "flavor" ≤ 90 car. : blague de bas de fiche}) pour les 15 améliorations de `EquipmentData` (ids : moteur_vitesse, roulements, moteur_auto, etiqueteuse, oreille, bras, chaise, fiches, assurance, tampon_double, encrier, cafetiere, plante, mug, chat), `FLOORS` (8 entrées {"name","desc"} drôles qui gardent l'effet chiffré), `NAV` (infobulles drôles par bouton), `BUY_LINES` (≥ 70, ≤ 70 car.), `HUD_CAPTIONS` (≥ 40, ≤ 40 car., sous-titres du compteur d'Éclats d'Éther), `EGGS` (dict id → tableau d'au moins 5 répliques qui s'enchaînent quand on reclique ; ids : clock, window, lamp, plant_wall, cabinet_left, cabinet_right, poster, sign, stamp, ee_counter, building_title, gear, pet_cat, desk_plant, desk_mug, belt_button, konami, word_chat).

### Sons « satisfaisants »
Croquants, doux, squishy, ronds : jamais secs ni stridents. API `Audio` inchangée + `Audio.belt_loop(active: bool, speed01: float)` (ronronnement du tapis quand on le tient) et `Audio.sfx_pitch(name, semitones)` (même son, plus aigu, pour les séries d'achats).

### ItemView statique
Les objets ne bougent jamais d'eux-mêmes (pas de flottement, pas de survol qui les soulève) : seul le tapis les porte. Le survol éclaircit légèrement et affiche le nom.

### Décor : emplacements exposés
`DecorData.HOTSPOTS: Dictionary` (id → Rect2 en coordonnées écran ; `scripts/art/decor_data.gd`, généré avec les images de
`art/decor/` par `dev/styles/v3_src/export_decor.py`) pour les zones du décor, et `DecorData.DESK_HOTSPOTS` (id → [achat,
Rect2]) pour les objets posés sur le guichet, actifs seulement une fois achetés. Chaque clé de `FlavorData.EGGS` a sa zone
(ou son déclencheur) et chaque zone a ses répliques (`dev/a11y_test`). Ces rectangles doivent correspondre EXACTEMENT à ce
qui est dessiné.
