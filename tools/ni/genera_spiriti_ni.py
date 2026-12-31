#!/usr/bin/env python3
"""Spiriti di Nature Incarnate -> dati/ni.json (spiriti, carte uniche, regole speciali, titoli italiani).
I Poteri Maggiori e le carte Paura li scrive tools/ni/genera_ni.py: qui si toccano solo le carte «unica»."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(R, "dati", "ni.json")
d = json.load(open(p))
UNICHE = []
SPIRITI = {}
REGOLE = {}
IT = {}
def sp(id, **k): x = {"op": "speciale", "id": id}; x.update(k); return x
def op(o, **k): x = {"op": o}; x.update(k); return x
def unica(id, nome, costo, vel, el, g, bers, eff, soglie=None, da="presenza", it=""):
    UNICHE.append({"id": id, "nome_en": nome, "tipo": "unica", "costo": costo, "velocita": vel, "elementi": el, "gittata": g,
                   "da": da, "bersaglio": bers, "effetti": eff, "soglie": soglie or [], "immagine": "res://assets/carte/ni/%s.jpg" % id})
    IT[id] = {"titolo": it}
INV = ["esploratore", "villaggio", "citta"]

# ---------------------------------------------------------------- Veglia del Focolare (Hearth-Vigil)
unica("call_to_vigilance", "Call to Vigilance", 2, "lenta", ["sole", "aria", "animale"], 1, "qualsiasi",
      [op("se_invasori", eff=[op("paura", n=2)]), sp("vigilanza")], da="presenza_dahan", it="Chiamata alla Vigilanza")
unica("coordinated_raid", "Coordinated Raid", 1, "lenta", ["sole", "terra", "animale"], 1, "qualsiasi",
      [op("danno", n=1), op("se_presente", pezzo="dahan", eff=[op("danno", n=1)])], da="presenza_dahan", it="Incursione Coordinata")
unica("favors_of_story_and_season", "Favors of Story and Season", 1, "veloce", ["sole", "terra", "pianta", "animale"], None, "altro_spirito",
      [sp("favori_storie")], it="Favori di Storie e Stagioni")
unica("surrounded_by_the_dahan", "Surrounded by the Dahan", 0, "veloce", ["luna", "aria", "animale"], 0, "dahan",
      [op("se_invasori", eff=[op("paura", n=2)]), sp("dahan_superano_edifici_paura"), sp("isola")], it="Circondati dai Dahan")
SPIRITI["hearth_vigil"] = {
    "nome_en": "Hearth-Vigil", "nome": "La Veglia del Focolare", "nome_breve": "Veglia del Focolare", "colore": "#c070c8",
    "crescita": [[op("recupera_carte"), op("presenza", g=0)], [op("carta_potere"), op("presenza", g=3, terreni="dahan")],
                 [op("presenza", g=2), op("energia", n=3)]],
    "energia": [0, "1+sole", 2, "3+animale", 4, "5+sole"], "giocate": [1, 2, "aria", 3, "animale", 4],
    "bonus": [op("raduna_dahan_crescita")],
    "energia_iniziale": 1,
    "regole_speciali": ["radicata_nella_comunita", "fortificare_focolare", "guardiano_fedele"],
    "carte_uniche": ["call_to_vigilance", "coordinated_raid", "favors_of_story_and_season", "surrounded_by_the_dahan"],
    "preparazione": [{"scelta": "piu_alta_con_dahan", "presenze": 1, "segnalino": "dahan"},
                     {"scelta": "piu_bassa_due_dahan", "presenze": 2, "segnalino": "dahan"}],
    "innati": [
        {"nome_en": "Warn of Impending Conflict", "nome": "Avvertire del Conflitto Imminente", "velocita": "veloce", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"sole": 2, "terra": 1}, "eff": [sp("dahan_prima", n=1)]},
                     {"el": {"sole": 3, "terra": 1}, "eff": [sp("dahan_prima", n=1)]},
                     {"el": {"sole": 4, "terra": 2}, "eff": [sp("dahan_prima", n=99)]},
                     {"el": {"sole": 5, "terra": 3}, "eff": [sp("dahan_prima_ovunque")]}]},
        {"nome_en": "Keep Watch for New Incursions", "nome": "Vegliare sulle Nuove Incursioni", "velocita": "veloce", "gittata": 1,
         "da": "presenza_dahan", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"animale": 1}, "eff": [sp("raduna_dahan_dalle_mie", n=2)]},
                     {"el": {"sole": 1, "aria": 2, "animale": 3}, "eff": [sp("veglia_arrivi")]},
                     {"el": {"sole": 2, "aria": 3, "animale": 4}, "eff": [op("ripeti_adiacente")]}]},
    ],
    "plancia": "res://assets/spiriti/hearth_vigil/plancia.webp",
}
REGOLE["radicata_nella_comunita"] = "Il Flagello aggiunto nelle tue terre non distrugge la tua Presenza se ci sono Dahan."
REGOLE["fortificare_focolare"] = "Nelle tue terre i Dahan hanno +4 Salute ciascuno; le carte Evento e Flagello non danneggiano, distruggono né sostituiscono i Dahan delle tue terre."
REGOLE["guardiano_fedele"] = "Quando tutti i Dahan lasciano una tua terra, la tua Presenza può spostarsi con loro."

# ----------------------------------------------------------------
uniche_ids = {c["id"] for c in UNICHE}
d["poteri"] = [c for c in d.get("poteri", []) if c.get("tipo") != "unica" or c["id"] not in uniche_ids] + UNICHE
d.setdefault("spiriti", {}).update(SPIRITI)
d.setdefault("regole_speciali", {}).update(REGOLE)
d.setdefault("italiano", {}).update(IT)
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(UNICHE), "carte uniche,", len(SPIRITI), "Spiriti")
