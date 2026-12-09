# -*- coding: utf-8 -*-
"""Desk 404 · catalogue des âmes dessinées en style V3 : une entrée par personnage.
Lu par l'export (un PNG par âme) et, à travers lui, par le jeu.

CATALOGUE : liste de dicts
    id       : identifiant ASCII, = nom de la fonction sans « g_ » ("cuisinier", "chauve_souris", "d104")
    func     : fonction de dessin, f(S, yeux="base" | "alt") -> dict (name, emo, svg, body, top, float)
    emotion  : 0 joie, 1 regret, 2 fierté, 3 espoir
    genre    : "animal" | "humain" | "dossier"
    sexe     : "m" | "f", genre grammatical du libellé (pour accorder les textes)
    libelle  : nom affiché ("Cuisinier", "Souris") ; pour un dossier, son métier ("Horloger")
    alt      : ce que fait yeux="alt" : "clos" (l'âme cligne) ou "ouvert" (elle ouvre des yeux qu'elle garde clos)
    dossier  : 100..114 pour une âme de dossier, sinon None

Les modules fantomes_b (24 nouvelles) et speciaux (15 dossiers) sont pris en compte dès qu'ils existent.
`python3 catalogue_ames.py` vérifie le catalogue et l'affiche."""
import fantomes


def _mod(name):
    try:
        return __import__(name)
    except ImportError:
        return None


JOIE, REGRET, FIERTE, ESPOIR = 0, 1, 2, 3
EMOTIONS = ["joie", "regret", "fierté", "espoir"]

# (id, émotion, genre, sexe, libellé, alt)
_PREMIER_JET = [
    ("chat", JOIE, "animal", "m", "Chat", "ouvert"),
    ("chien", REGRET, "animal", "m", "Chien", "clos"),
    ("souris", ESPOIR, "animal", "f", "Souris", "clos"),
    ("lapin", JOIE, "animal", "m", "Lapin", "ouvert"),
    ("hibou", REGRET, "animal", "m", "Hibou", "clos"),
    ("renard", FIERTE, "animal", "m", "Renard", "ouvert"),
    ("ours", ESPOIR, "animal", "m", "Ours", "clos"),
    ("grenouille", JOIE, "animal", "f", "Grenouille", "clos"),
    ("pingouin", FIERTE, "animal", "m", "Pingouin", "ouvert"),
    ("poisson", ESPOIR, "animal", "m", "Poisson", "clos"),
    ("herisson", REGRET, "animal", "m", "Hérisson", "clos"),
    ("tortue", FIERTE, "animal", "f", "Tortue", "ouvert"),
    ("canard", JOIE, "animal", "m", "Canard", "ouvert"),
    ("cochon", ESPOIR, "animal", "m", "Cochon", "clos"),
    ("mouton", ESPOIR, "animal", "m", "Mouton", "clos"),
    ("elephant", REGRET, "animal", "m", "Éléphant", "clos"),
    ("raton", FIERTE, "animal", "m", "Raton laveur", "ouvert"),
    ("chauve_souris", JOIE, "animal", "f", "Chauve-souris", "clos"),
    ("stagiaire", ESPOIR, "humain", "m", "Stagiaire", "clos"),
    ("vieille_dame", FIERTE, "humain", "f", "Vieille dame", "ouvert"),
    ("enfant", JOIE, "humain", "m", "Enfant", "clos"),
    ("cuisinier", FIERTE, "humain", "m", "Cuisinier", "ouvert"),
    ("pompier", ESPOIR, "humain", "m", "Pompier", "clos"),
    ("marin", REGRET, "humain", "m", "Marin", "clos"),
    ("clown", JOIE, "humain", "m", "Clown", "ouvert"),
    ("grand_pere", REGRET, "humain", "m", "Grand-père", "clos"),
    ("danseuse", ESPOIR, "humain", "f", "Danseuse", "clos"),
    ("magicien", FIERTE, "humain", "m", "Magicien", "ouvert"),
    ("pirate", JOIE, "humain", "m", "Pirate", "ouvert"),
    ("facteur", ESPOIR, "humain", "m", "Facteur", "clos"),
    ("jardinier", JOIE, "humain", "m", "Jardinier", "ouvert"),
    ("musicienne", JOIE, "humain", "f", "Musicienne", "ouvert"),
    ("bibliothecaire", REGRET, "humain", "f", "Bibliothécaire", "clos"),
    ("chevalier", FIERTE, "humain", "m", "Chevalier", "ouvert"),
    ("astronaute", ESPOIR, "humain", "f", "Astronaute", "clos"),
    ("peintre", FIERTE, "humain", "m", "Peintre", "ouvert"),
]

_NOUVELLES = [
    ("ecureuil", JOIE, "animal", "m", "Écureuil", "clos"),
    ("perroquet", JOIE, "animal", "m", "Perroquet", "clos"),
    ("loutre", JOIE, "animal", "f", "Loutre", "ouvert"),
    ("nageuse", JOIE, "humain", "f", "Nageuse", "clos"),
    ("boulanger", JOIE, "humain", "m", "Boulanger", "ouvert"),
    ("koala", REGRET, "animal", "m", "Koala", "clos"),
    ("escargot", REGRET, "animal", "m", "Escargot", "clos"),
    ("ane", REGRET, "animal", "m", "Âne", "clos"),
    ("paresseux", REGRET, "animal", "m", "Paresseux", "ouvert"),
    ("detective", REGRET, "humain", "m", "Détective", "clos"),
    ("pecheur", REGRET, "humain", "m", "Pêcheur", "clos"),
    ("rockeur", REGRET, "humain", "m", "Rockeur", "clos"),
    ("dormeuse", REGRET, "humain", "f", "Dormeuse", "clos"),
    ("coq", FIERTE, "animal", "m", "Coq", "ouvert"),
    ("lion", FIERTE, "animal", "m", "Lion", "ouvert"),
    ("lama", FIERTE, "animal", "m", "Lama", "ouvert"),
    ("diva", FIERTE, "humain", "f", "Diva", "ouvert"),
    ("catcheur", FIERTE, "humain", "m", "Catcheur", "clos"),
    ("maire", FIERTE, "humain", "f", "Maire", "ouvert"),
    ("girafe", ESPOIR, "animal", "f", "Girafe", "clos"),
    ("hamster", ESPOIR, "animal", "m", "Hamster", "clos"),
    ("savante", ESPOIR, "humain", "f", "Savante", "clos"),
    ("exploratrice", ESPOIR, "humain", "f", "Exploratrice", "clos"),
    ("voyante", ESPOIR, "humain", "f", "Voyante", "clos"),
]

# (id, émotion, sexe, libellé = métier, alt, numéro de l'objet de dossier)
_DOSSIERS = [
    ("d100", REGRET, "m", "Horloger", "clos", 100),
    ("d101", REGRET, "f", "Pianiste", "ouvert", 101),
    ("d102", ESPOIR, "m", "Chien de quartier", "clos", 102),
    ("d103", FIERTE, "m", "Marin", "ouvert", 103),
    ("d104", JOIE, "m", "Vieux monsieur", "clos", 104),
    ("d105", REGRET, "f", "Poétesse", "clos", 105),
    ("d106", ESPOIR, "m", "Astronome amateur", "clos", 106),
    ("d107", JOIE, "f", "Jardinière", "ouvert", 107),
    ("d108", FIERTE, "f", "Boxeuse", "clos", 108),
    ("d109", FIERTE, "f", "Couturière", "ouvert", 109),
    ("d110", JOIE, "m", "Clown d'hôpital", "ouvert", 110),
    ("d111", REGRET, "f", "Photographe", "clos", 111),
    ("d112", JOIE, "m", "Musicien de rue", "ouvert", 112),
    ("d113", ESPOIR, "m", "Jeune marié", "clos", 113),
    ("d114", ESPOIR, "m", "Veilleur de nuit", "clos", 114),
]


def _build():
    out = []
    def add(mod, ident, emotion, genre, sexe, libelle, alt, dossier=None):
        func = getattr(mod, "g_" + ident, None) if mod else None
        if func is None:
            return                      # pas encore dessinée
        out.append({"id": ident, "func": func, "emotion": emotion, "genre": genre, "sexe": sexe,
                    "libelle": libelle, "alt": alt, "dossier": dossier})
    for row in _PREMIER_JET:
        add(fantomes, *row)
    fb = _mod("fantomes_b")
    for row in _NOUVELLES:
        add(fb, *row)
    sp = _mod("speciaux")
    for ident, emotion, sexe, libelle, alt, dossier in _DOSSIERS:
        add(sp, ident, emotion, "dossier", sexe, libelle, alt, dossier)
    return out


CATALOGUE = _build()
PAR_ID = {c["id"]: c for c in CATALOGUE}


def verifie():
    """Lève une erreur si une entrée est incohérente avec son dessin. Renvoie le nombre d'âmes par émotion (hors dossiers)."""
    import inspect
    from kit import Svg
    S = Svg(10, 10)
    assert len(PAR_ID) == len(CATALOGUE), "identifiants en double"
    compte = [0, 0, 0, 0]
    for c in CATALOGUE:
        assert "yeux" in inspect.signature(c["func"]).parameters, c["id"] + " : pas de paramètre yeux"
        a = c["func"](S)
        c["func"](S, yeux="alt")
        assert a["emo"] == EMOTIONS[c["emotion"]], "%s : émotion %s dans le dessin, %s au catalogue" % (c["id"], a["emo"], EMOTIONS[c["emotion"]])
        assert c["alt"] in ("clos", "ouvert") and c["sexe"] in ("m", "f")
        if c["genre"] != "dossier":
            compte[c["emotion"]] += 1
    return compte


if __name__ == "__main__":
    compte = verifie()
    for c in CATALOGUE:
        print("%-16s %-7s %-8s %s  %-20s alt=%-7s %s" % (c["id"], EMOTIONS[c["emotion"]], c["genre"], c["sexe"], c["libelle"], c["alt"],
                                                       c["dossier"] or ""))
    print("%d âmes ; par émotion hors dossiers : %s" % (len(CATALOGUE), ", ".join("%s %d" % (EMOTIONS[i], n) for i, n in enumerate(compte))))
