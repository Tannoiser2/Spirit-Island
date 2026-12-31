#!/usr/bin/env python3
"""Nature Incarnate: Poteri Maggiori e carte Paura -> dati/ni.json (gli Spiriti li aggiunge tools/ni/genera_spiriti_ni.py)."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(R, "dati", "ni.json")
d = json.load(open(p)) if os.path.exists(p) else {}
def sp(id, **k): x = {"op": "speciale", "id": id}; x.update(k); return x
def op(o, **k): x = {"op": o}; x.update(k); return x
INV = ["esploratore", "villaggio", "citta"]
POTERI = []
IT = {}
def mag(id, nome, costo, vel, el, g, bers, eff, soglie=None, da="presenza", it="", **extra):
    c = {"id": id, "nome_en": nome, "tipo": "maggiore", "costo": costo, "velocita": vel, "elementi": el, "gittata": g,
         "da": da, "bersaglio": bers, "effetti": eff, "soglie": soglie or [], "immagine": "res://assets/carte/ni/%s.jpg" % id}
    c.update(extra)
    POTERI.append(c); IT[id] = {"titolo": it}

mag("bargain_of_coursing_paths", "Bargain of Coursing Paths", 2, "veloce", ["luna", "aria", "acqua", "terra"], 0, "dahan_2",
    [sp("patto_sentieri")], [{"el": {"aria": 3, "acqua": 2, "terra": 2}, "prima": True, "eff": [sp("patto_dalle_tracce")]}], it="Patto dei Sentieri che Scorrono")
mag("bombard_with_boulders_and_stinging_seeds", "Bombard with Boulders and Stinging Seeds", 2, "lenta", ["aria", "terra", "pianta"], 2, "qualsiasi",
    [op("paura", n=1), op("danno", n=2), op("aggiungi", pezzo="terre_aride", n=1)],
    [{"el": {"aria": 2, "terra": 2, "pianta": 3}, "eff": [op("paura", n=1), op("danno", n=2), op("aggiungi", pezzo="vitalita", n=1)]}],
    da="presenza_montagna_giungla", it="Bombardare con Massi e Semi Pungenti")
mag("exaltation_of_the_incandescent_sky", "Exaltation of the Incandescent Sky", 7, "veloce", ["sole", "fuoco", "aria", "acqua"], None, "altro_spirito",
    [sp("cielo_incandescente")], [{"el": {"sole": 3, "fuoco": 3, "aria": 4, "acqua": 2}, "eff": [sp("salta_quattro_terre"), op("paura", n=5)]}],
    it="Esaltazione del Cielo Incandescente")
mag("flocking_red_talons", "Flocking Red-Talons", 3, "veloce", ["aria", "pianta", "animale"], 3, "qualsiasi",
    [op("aggiungi", pezzo="bestia", n=1), op("raduna", pezzi=["bestia"], n=2, fino=True), sp("artigli_rossi")],
    [{"el": {"aria": 2, "pianta": 2, "animale": 3}, "eff": [op("ripeti_adiacente")]}], da="presenza_palude", it="Stormo di Artigli Rossi")
mag("fragments_of_yesteryear", "Fragments of Yesteryear", 7, "lenta", ["sole", "luna"], 0, "qualsiasi",
    [sp("frammenti_passato")], [{"el": {"sole": 3}, "veloce": True, "eff": []}, {"el": {"luna": 3}, "prima": True, "eff": [sp("frammenti_risparmia")]}],
    it="Frammenti di un Tempo Passato")
mag("inspire_the_release_of_stolen_lands", "Inspire the Release of Stolen Lands", 4, "lenta", ["sole", "acqua", "pianta", "animale"], 2, "senza_flagello",
    [op("raduna", pezzi=["dahan"], n=3, fino=True), sp("liberare_terre")],
    [{"el": {"sole": 3, "acqua": 3, "animale": 2}, "eff": [sp("liberare_terre_extra")]}], it="Ispirare la Liberazione delle Terre Rubate")
mag("plague_ships_sail_to_distant_ports", "Plague Ships Sail to Distant Ports", 4, "veloce", ["fuoco", "aria", "acqua", "animale"], 1, "costiera_citta",
    [op("paura", n=1), sp("navi_della_peste")], [{"el": {"fuoco": 2, "acqua": 2, "animale": 2}, "invece": True, "eff": [op("paura", n=1), op("danno", n=3), op("aggiungi", pezzo="malattia", n=1)]}],
    it="Le Navi della Peste Salpano verso Porti Lontani")
mag("ravaged_undergrowth_slithers_back_to_life", "Ravaged Undergrowth Slithers Back to Life", 3, "lenta", ["acqua", "pianta", "animale"], 1, "flagello",
    [op("sostituisci", da=["flagello"], a="vitalita"), op("paura", n=1), op("danno", n=3), op("spingi", pezzi=["vitalita"], n=1)],
    [{"el": {"acqua": 3, "pianta": 2}, "eff": [op("aggiungi", pezzo="vitalita", n=1), sp("sottobosco_respinge")]}], da="luogo_sacro",
    it="Il Sottobosco Devastato Torna Strisciando alla Vita")
mag("rumbling_earthquakes", "Rumbling Earthquakes", 6, "lenta", ["fuoco", "terra"], 1, "qualsiasi",
    [op("paura", n=3), op("danno", n=6, pezzi=["villaggio", "citta"]), sp("danno_adiacenti_edifici", n=6)],
    [{"el": {"terra": 4}, "eff": [sp("danno_adiacenti_edifici", n=6, anche_qui=True)]}], da="luogo_sacro", it="Terremoti Rombanti")
mag("solidify_echoes_of_majesty_past", "Solidify Echoes of Majesty Past", 4, "veloce", ["sole", "luna", "aria"], None, "spirito",
    [sp("echi_di_maesta")], [{"el": {"sole": 2, "luna": 2, "terra": 2}, "eff": [sp("echi_recupera")]}], it="Solidificare gli Echi di una Maestà Passata")
mag("transformative_sacrifice", "Transformative Sacrifice", 3, "veloce", ["luna", "fuoco", "acqua", "pianta"], None, "spirito",
    [sp("sacrificio_trasformante")], [{"el": {"luna": 2, "fuoco": 3, "pianta": 2}, "prima": True, "eff": [sp("sacrificio_dalla_traccia")]}], it="Sacrificio Trasformante")
mag("unearth_a_beast_of_wrathful_stone", "Unearth a Beast of Wrathful Stone", 5, "veloce", ["luna", "fuoco", "terra", "animale"], 1, "invasori",
    [sp("bestia_di_pietra")], [{"el": {"luna": 2, "terra": 3, "animale": 3}, "prima": True, "eff": [sp("bestia_di_pietra_marcata")]}], da="luogo_sacro",
    it="Dissotterrare una Bestia di Pietra Furiosa")

PAURA = []
def paura(id, nome, l1, l2, l3, it):
    PAURA.append({"id": id, "nome_en": nome, "livelli": [l1, l2, l3], "immagine": "res://assets/carte/ni/%s.jpg" % id}); IT[id] = {"titolo": it}
paura("civil_unrest", "Civil Unrest", [op("ni_paura", carta="civil_unrest", l=1)], [op("ni_paura", carta="civil_unrest", l=2)], [op("ni_paura", carta="civil_unrest", l=3)], "Disordini Civili")
paura("dahan_gain_the_edge", "Dahan Gain the Edge",
      [op("per_giocatore", filtro="con_dahan", eff=[op("difesa", n=2)])],
      [op("per_giocatore", filtro="con_dahan", eff=[op("danno", n=1), op("difesa", n=3)])],
      [op("per_giocatore", filtro="con_dahan", eff=[op("danno", n=2), op("difesa", n=4)])], "I Dahan Prendono il Sopravvento")
for i, (a, b) in enumerate([("daunted_by_the_dahan", "Daunted by the Dahan"), ("distracted_by_local_troubles", "Distracted by Local Troubles"),
                            ("restlessness", "Restlessness"), ("seek_company", "Seek Company"), ("struggles_over_farmland", "Struggles over Farmland"),
                            ("supply_chains_abandoned", "Supply Chains Abandoned"), ("unsettled", "Unsettled")]):
    pass
NOMI = {"daunted_by_the_dahan": ("Daunted by the Dahan", "Intimoriti dai Dahan"), "distracted_by_local_troubles": ("Distracted by Local Troubles", "Distratti dai Problemi Locali"),
        "restlessness": ("Restlessness", "Irrequietezza"), "seek_company": ("Seek Company", "Cercare Compagnia"),
        "struggles_over_farmland": ("Struggles over Farmland", "Lotte per i Campi"), "supply_chains_abandoned": ("Supply Chains Abandoned", "Rifornimenti Abbandonati"),
        "unsettled": ("Unsettled", "Inquieti")}
for k, (en, it) in NOMI.items():
    paura(k, en, [op("ni_paura", carta=k, l=1)], [op("ni_paura", carta=k, l=2)], [op("ni_paura", carta=k, l=3)], it)

d["nota"] = "Nature Incarnate: Poteri Maggiori, carte Paura, Spiriti (tools/ni)"
d["poteri"] = [x for x in d.get("poteri", []) if x.get("tipo") == "unica"] + POTERI
d["paura"] = PAURA
d.setdefault("italiano", {}).update(IT)
d.setdefault("spiriti", {})
d.setdefault("regole_speciali", {})
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(POTERI), "Maggiori,", len(PAURA), "Paura")
