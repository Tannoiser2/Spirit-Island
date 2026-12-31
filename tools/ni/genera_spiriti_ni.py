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

# ---------------------------------------------------------------- Radici Torreggianti della Giungla
unica("blooming_of_the_rocks_and_trees", "Blooming of the Rocks and Trees", 0, "lenta", ["sole", "aria", "terra", "pianta"], 1, "qualsiasi",
      [sp("fioritura")], [{"el": {"pianta": 3}, "eff": [sp("fioritura", entrambe=True)], "invece": True}], da="luogo_sacro",
      it="Fioritura delle Rocce e degli Alberi")
unica("boon_of_resilient_power", "Boon of Resilient Power", 1, "lenta", ["sole", "luna", "acqua", "pianta"], None, "spirito",
      [sp("dono_resiliente")], it="Dono del Potere Resiliente")
unica("entwine_the_fates_of_all", "Entwine the Fates of All", 1, "veloce", ["luna", "acqua", "terra", "pianta"], None, "spirito",
      [sp("intreccia_destini")], it="Intrecciare i Destini di Tutti")
unica("radiant_and_hallowed_grove", "Radiant and Hallowed Grove", 2, "veloce", ["sole", "luna", "fuoco", "pianta"], 99, "incarna",
      [sp("boschetto_radioso")], it="Boschetto Radioso e Consacrato")
SPIRITI["towering_roots_of_the_jungle"] = {
    "nome_en": "Towering Roots of the Jungle", "nome": "Radici Torreggianti della Giungla", "nome_breve": "Radici Torreggianti", "colore": "#6a4fa0",
    "crescita": [[op("recupera_carte"), op("presenza", g=0)],
                 [op("carta_potere"), op("presenza", g=1), op("vitalita_incarna")],
                 [op("carta_potere"), op("presenza", g=3), op("sostituisci_con_incarna"), op("energia", n=1)]],
    "energia": [1, 2, "terra", 4, "pianta", 6], "giocate": [1, 2, "sole", 3, "pianta", 4],
    "regole_speciali": ["vitalita_duratura", "albero_cuore"],
    "carte_uniche": ["blooming_of_the_rocks_and_trees", "boon_of_resilient_power", "entwine_the_fates_of_all", "radiant_and_hallowed_grove"],
    "preparazione": [{"terreno": "giungla", "scelta": "piu_alta_senza_flagello", "presenze": 1, "segnalino": "incarna"},
                     {"terreno": "montagna", "presenze": 1}, {"terreno": "palude", "presenze": 1}],
    "innati": [
        {"nome_en": "Shelter Under Towering Branches", "nome": "Riparo sotto i Rami Torreggianti", "velocita": "lenta", "gittata": 0,
         "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"sole": 1, "pianta": 1}, "eff": [op("raduna", pezzi=["dahan"], n=1, fino=True)]},
                     {"el": {"sole": 1, "terra": 1, "pianta": 2}, "eff": [op("raduna", pezzi=["esploratore"], n=1, fino=True)]},
                     {"el": {"sole": 2, "terra": 1, "pianta": 3}, "eff": [op("raduna", pezzi=["villaggio"], n=1, fino=True)]},
                     {"el": {"sole": 3, "terra": 2, "pianta": 4}, "eff": [op("raduna", pezzi=["citta"], n=1, fino=True)]}]},
        {"nome_en": "Revoke Sanctuary and Cast Out", "nome": "Revocare il Rifugio e Scacciare", "velocita": "lenta", "gittata": 0,
         "da": "presenza", "bersaglio": "incarna_invasori",
         "livelli": [{"el": {"sole": 1, "luna": 1, "pianta": 2}, "eff": [op("paura", n=1), op("rimuovi", pezzi=["esploratore", "villaggio"], n=1)]},
                     {"el": {"sole": 2, "luna": 1, "pianta": 3}, "eff": [op("paura", n=1), op("rimuovi", pezzi=["esploratore", "villaggio"], n=1)]},
                     {"el": {"sole": 2, "luna": 2, "pianta": 4}, "eff": [op("paura", n=1), op("rimuovi", pezzi=INV, n=1)]}]},
    ],
    "plancia": "res://assets/spiriti/towering_roots_of_the_jungle/plancia.webp",
}
REGOLE["vitalita_duratura"] = "Alcune tue Azioni aggiungono segnalini Vitalità: ognuno, in una terra senza Flagello, impedisce che vi si aggiunga 1 Flagello, poi si toglie."
REGOLE["albero_cuore"] = "Hai un'Incarna. I tuoi Poteri hanno +1 Gittata se l'Incarna è nella terra di origine. Invasori, Dahan e Bestie non subiscono Danni né vengono distrutti dove si trova. La prima volta che è in una terra con 3 o più Vitalità si potenzia: lì si salta ogni Costruzione."

# ----------------------------------------------------------------
uniche_ids = {c["id"] for c in UNICHE}
d["poteri"] = [c for c in d.get("poteri", []) if c.get("tipo") != "unica" or c["id"] not in uniche_ids] + UNICHE
d.setdefault("spiriti", {}).update(SPIRITI)
d.setdefault("regole_speciali", {}).update(REGOLE)
d.setdefault("italiano", {}).update(IT)
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(UNICHE), "carte uniche,", len(SPIRITI), "Spiriti")
