#!/usr/bin/env python3
"""Spiriti di Horizons of Spirit Island -> dati/hz.json (spiriti, carte uniche, regole speciali, titoli italiani).
Horizons usa i Poteri Minori e Maggiori del gioco base: qui ci sono solo i 5 Spiriti e le loro carte uniche."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(R, "dati", "hz.json")
UNICHE = []
SPIRITI = {}
REGOLE = {}
IT = {}
def sp(id, **k): x = {"op": "speciale", "id": id}; x.update(k); return x
def op(o, **k): x = {"op": o}; x.update(k); return x
def scelta(*o): return {"op": "scelta", "opzioni": list(o)}
def unica(id, nome, costo, vel, el, g, bers, eff, soglie=None, da="presenza", it=""):
    UNICHE.append({"id": id, "nome_en": nome, "tipo": "unica", "costo": costo, "velocita": vel, "elementi": el, "gittata": g,
                   "da": da, "bersaglio": bers, "effetti": eff, "soglie": soglie or [], "immagine": "res://assets/carte/hz/%s.jpg" % id})
    IT[id] = {"titolo": it}
INV = ["esploratore", "villaggio", "citta"]

# ---------------------------------------------------------------- Denti Divoratori in Agguato
unica("ferocious_rampage", "Ferocious Rampage", 2, "lenta", ["fuoco", "animale"], 0, "qualsiasi",
      [op("paura", n=1), op("danno", n=3, pezzi=["villaggio", "citta"])], it="Furia Devastatrice")
unica("gift_of_furious_might", "Gift of Furious Might", 1, "veloce", ["luna", "fuoco", "animale"], None, "altro_spirito",
      [sp("forza_furiosa")], it="Dono della Forza Furiosa")
unica("herd_towards_the_lurking_maw", "Herd Towards the Lurking Maw", 1, "lenta", ["acqua", "terra", "animale"], 0, "qualsiasi",
      [op("paura", n=1), op("raduna", pezzi=["villaggio", "citta"], n=1, fino=True)], it="Spinti verso le Fauci in Agguato")
unica("mark_territory_with_scars_and_teeth", "Mark Territory with Scars and Teeth", 2, "veloce", ["sole", "terra", "animale"], 0, "qualsiasi",
      [op("difesa", n=9), op("se_invasori", eff=[op("paura", n=2)]), op("spingi", pezzi=["dahan"], n=2)], it="Segnare il Territorio con Cicatrici e Denti")
SPIRITI["devouring_teeth_lurk_underfoot"] = {
    "nome_en": "Devouring Teeth Lurk Underfoot", "nome": "Denti Divoratori in Agguato", "nome_breve": "Denti Divoratori", "colore": "#c89a3c",
    "crescita": [[op("recupera_carte"), op("presenza", g=0)], [op("carta_potere"), op("presenza", g=1)], [op("presenza", g=2), op("energia", n=3)]],
    "energia": [2, "fuoco", 3, 4, "animale", 6, 7], "giocate": [1, 2, "animale", "fuoco", 3, "terra", 4],
    "regole_speciali": ["aggressivita_territoriale"],
    "carte_uniche": ["ferocious_rampage", "gift_of_furious_might", "herd_towards_the_lurking_maw", "mark_territory_with_scars_and_teeth"],
    "preparazione": [{"numero": 5, "presenze": 1}],
    "innati": [
        {"nome_en": "Death Approaches from Beneath the Surface", "nome": "La Morte Arriva da Sotto la Superficie", "velocita": "lenta", "gittata": 1,
         "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"fuoco": 1, "animale": 1}, "eff": [sp("raduna_mia_presenza_se_assente")]},
                     {"el": {"fuoco": 2, "terra": 1, "animale": 2}, "eff": [op("danno", n=1)]},
                     {"el": {"fuoco": 3, "terra": 1, "animale": 3}, "eff": [op("danno", n=2)]},
                     {"el": {"fuoco": 4, "terra": 2, "animale": 5}, "eff": [op("paura", n=2), op("danno", n=4)]}]},
    ],
    "plancia": "res://assets/spiriti/devouring_teeth_lurk_underfoot/plancia.webp",
}
REGOLE["aggressivita_territoriale"] = "I tuoi Poteri che infliggono Danni fanno +1 Danno (in tutto per il Potere, anche se danneggia più Invasori)."

# ---------------------------------------------------------------- Occhi che Guardano dagli Alberi
unica("boon_of_watchful_guarding", "Boon of Watchful Guarding", 0, "veloce", ["terra", "pianta", "animale"], None, "spirito",
      [sp("guardia_vigile")], it="Dono della Guardia Vigile")
unica("eerie_noises_and_moving_trees", "Eerie Noises and Moving Trees", 2, "lenta", ["luna", "aria", "pianta"], 1, "qualsiasi",
      [op("paura", n=2), op("spingi", pezzi=["esploratore", "villaggio"], n=2, fino=True)], it="Rumori Inquietanti e Alberi che si Muovono")
unica("mysterious_abductions", "Mysterious Abductions", 1, "veloce", ["luna", "fuoco", "pianta"], 0, "qualsiasi",
      [op("paura", n=1), op("danno", n=1)], it="Rapimenti Misteriosi")
unica("whispered_guidance_through_the_night", "Whispered Guidance Through the Night", 0, "lenta", ["luna", "aria", "pianta"], 1, "qualsiasi",
      [op("raduna", pezzi=["dahan"], n=3, fino=True), op("se_invasori", eff=[op("se_presente", pezzo="dahan", eff=[op("paura", n=1)])])],
      it="Guida Sussurrata nella Notte")
SPIRITI["eyes_watch_from_the_trees"] = {
    "nome_en": "Eyes Watch From the Trees", "nome": "Occhi che Guardano dagli Alberi", "nome_breve": "Occhi negli Alberi", "colore": "#4f7a3a",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=1)], [op("presenza", g=2), op("presenza", g=0)],
                 [op("carta_potere"), op("presenza", g=3), op("energia", n=1)]],
    "energia": [1, 1, 2, "pianta", 3, "luna", 4], "giocate": [1, 2, "aria", 3, "pianta", 4],
    "regole_speciali": ["i_dahan_si_fidano"],
    "carte_uniche": ["boon_of_watchful_guarding", "eerie_noises_and_moving_trees", "mysterious_abductions", "whispered_guidance_through_the_night"],
    "preparazione": [{"terreno": "giungla", "presenze": 2}],
    "innati": [
        {"nome_en": "Mischief and Sabotage", "nome": "Dispetti e Sabotaggi", "velocita": "veloce", "gittata": 1, "da": "luogo_sacro", "bersaglio": "invasori",
         "livelli": [{"el": {"luna": 1, "pianta": 2}, "eff": [op("paura", n=1), op("difesa", n=2)]},
                     {"el": {"luna": 2, "pianta": 3}, "invece": True, "eff": [op("paura", n=1), op("difesa", n=4)]},
                     {"el": {"luna": 2, "aria": 2, "pianta": 4}, "invece": True, "eff": [op("paura", n=3), op("difesa", n=6)]},
                     {"el": {"luna": 3, "aria": 3, "pianta": 5}, "invece": True, "eff": [op("paura", n=5), op("difesa", n=12)]}]},
    ],
    "plancia": "res://assets/spiriti/eyes_watch_from_the_trees/plancia.webp",
}
REGOLE["i_dahan_si_fidano"] = "Dopo che un tuo Potere aggiunge Difesa a una sola terra, Raduna fino a 1 Dahan in quella terra."

# ---------------------------------------------------------------- Fango Senza Fondo della Palude
unica("exaltation_of_tangled_growth", "Exaltation of Tangled Growth", 0, "lenta", ["acqua", "terra", "pianta"], None, "altro_spirito",
      [sp("crescita_intrecciata")], it="Esaltazione della Crescita Intricata")
unica("foul_vapors_and_fetid_muck", "Foul Vapors and Fetid Muck", 0, "lenta", ["fuoco", "aria", "acqua", "terra"], 2, "invasori",
      [op("paura", n=1), op("spingi", pezzi=["esploratore"], n=2, fino=True)], da="luogo_sacro", it="Vapori Mefitici e Fango Fetido")
unica("intractable_thickets_and_thorns", "Intractable Thickets and Thorns", 2, "veloce", ["luna", "acqua", "terra", "pianta"], 1, "qualsiasi",
      [op("paura", n=1), op("difesa", n=5)], it="Boscaglie e Spine Impenetrabili")
unica("open_shifting_waterways", "Open Shifting Waterways", 1, "lenta", ["luna", "acqua", "animale"], 1, "qualsiasi",
      [op("raduna", pezzi=["dahan"], n=2, fino=True), op("se_invasori", eff=[op("se_presente", pezzo="dahan", eff=[op("paura", n=1), op("danno", n=1)])])],
      it="Aprire Vie d'Acqua Mutevoli")
SPIRITI["fathomless_mud_of_the_swamp"] = {
    "nome_en": "Fathomless Mud of the Swamp", "nome": "Fango Senza Fondo della Palude", "nome_breve": "Fango della Palude", "colore": "#6b5236",
    "crescita": [[op("recupera_carte"), op("presenza", g=0)], [op("presenza", g=1), op("presenza", g=1)],
                 [op("carta_potere"), op("presenza", g=2), op("energia", n=2)]],
    "energia": [1, "pianta", 2, 3, "acqua", 4, 5], "giocate": [1, 2, "terra", 3, "luna", 4],
    "regole_speciali": ["nessuna_fondamenta_solida"],
    "carte_uniche": ["exaltation_of_tangled_growth", "foul_vapors_and_fetid_muck", "intractable_thickets_and_thorns", "open_shifting_waterways"],
    "preparazione": [{"terreno": "palude", "scelta": "piu_bassa", "presenze": 2}],
    "innati": [
        {"nome_en": "Spreading and Dreadful Mire", "nome": "Palude che si Espande Terribile", "velocita": "lenta", "gittata": 1, "da": "luogo_sacro", "bersaglio": "invasori",
         "livelli": [{"el": {"acqua": 1}, "eff": [sp("sposta_presenza_dal_luogo_sacro")]},
                     {"el": {"luna": 1, "acqua": 2, "terra": 1}, "eff": [op("paura", n=1), op("danno", n=1), op("spingi", pezzi=["dahan"], n=1)]},
                     {"el": {"luna": 2, "acqua": 3, "terra": 2}, "eff": [op("paura", n=1), op("danno", n=1), op("spingi", pezzi=["dahan"], n=1)]},
                     {"el": {"luna": 3, "acqua": 4, "terra": 3, "pianta": 2}, "eff": [op("danno", n=2)]}]},
    ],
    "plancia": "res://assets/spiriti/fathomless_mud_of_the_swamp/plancia.webp",
}
REGOLE["nessuna_fondamenta_solida"] = "Nei tuoi Luoghi Sacri le Costruzioni aggiungono un Esploratore invece di un Villaggio o di una Città."

# ---------------------------------------------------------------- Calore Crescente di Pietra e Sabbia
unica("call_on_herders_for_aid", "Call on Herders for Aid", 1, "lenta", ["sole", "fuoco", "terra", "animale"], 2, "qualsiasi",
      [op("raduna", pezzi=["dahan"], n=2, fino=True), sp("pastori")], it="Chiamare i Pastori in Aiuto")
unica("gift_of_searing_heat", "Gift of Searing Heat", 0, "veloce", ["sole", "fuoco", "aria"], None, "altro_spirito",
      [sp("calore_rovente")], it="Dono del Calore Rovente")
unica("stinging_sandstorm", "Stinging Sandstorm", 1, "lenta", ["fuoco", "aria", "terra"], 1, "qualsiasi",
      [sp("raduna_mia_presenza"), op("paura", n=1), op("danno", n=1)], it="Tempesta di Sabbia Pungente")
unica("sweltering_exhaustion", "Sweltering Exhaustion", 2, "veloce", ["sole", "fuoco", "aria"], 2, "qualsiasi",
      [op("paura", n=1), sp("salta_devasta_o_costruisci")], da="luogo_sacro", it="Spossatezza Soffocante")
SPIRITI["rising_heat_of_stone_and_sand"] = {
    "nome_en": "Rising Heat of Stone and Sand", "nome": "Calore Crescente di Pietra e Sabbia", "nome_breve": "Calore di Pietra", "colore": "#d0602a",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=1)],
                 [op("presenza", g=3, terreni=["deserto", "montagna"]), op("presenza", g=3, terreni=["deserto", "montagna"])],
                 [op("carta_potere"), op("presenza", g=1), op("energia", n=2)]],
    "energia": [1, "terra", 2, 3, "fuoco", 4, 5], "giocate": [1, 2, 2, 3, 4, "5+fuoco"],
    "regole_speciali": ["calore_bruciante"],
    "carte_uniche": ["call_on_herders_for_aid", "gift_of_searing_heat", "stinging_sandstorm", "sweltering_exhaustion"],
    "preparazione": [{"terreno": "deserto", "presenze": 2}],
    "innati": [
        {"nome_en": "Scorch with Waves of Heat", "nome": "Bruciare con Ondate di Calore", "velocita": "lenta", "gittata": 1, "da": "luogo_sacro", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"fuoco": 2, "aria": 2}, "eff": [op("danno", n=2, pezzi=["esploratore"])]},
                     {"el": {"fuoco": 3, "terra": 2}, "eff": [op("danno", n=2)]},
                     {"el": {"fuoco": 4, "aria": 1, "terra": 3}, "eff": [op("danno", n=2)]},
                     {"el": {"fuoco": 5, "aria": 2, "terra": 3}, "eff": [op("danno_ciascuno", pezzi=INV, n=1)]}]},
    ],
    "plancia": "res://assets/spiriti/rising_heat_of_stone_and_sand/plancia.webp",
}
REGOLE["calore_bruciante"] = "Nei tuoi Luoghi Sacri gli Invasori hanno -1 Salute (minimo 1)."

# ---------------------------------------------------------------- Turbine Splendente come il Sole
unica("gift_of_the_sunlit_air", "Gift of the Sunlit Air", 0, "veloce", ["sole", "fuoco", "aria"], None, "spirito",
      [op("gittata_extra", n=1), op("se_altro_spirito", eff=[op("energia", n=1)])], it="Dono dell'Aria Soleggiata")
unica("gift_of_wind_sped_steps", "Gift of Wind-Sped Steps", 1, "veloce", ["sole", "aria", "animale"], None, "spirito",
      [sp("passi_di_vento"), op("se_altro_spirito", eff=[op("energia", n=1)])], it="Dono dei Passi Spinti dal Vento")
unica("scatter_to_the_winds", "Scatter to the Winds", 1, "lenta", ["fuoco", "aria", "acqua"], 2, "qualsiasi",
      [op("spingi", pezzi=["esploratore", "villaggio", "dahan"], n=5, fino=True)], it="Disperdere ai Quattro Venti")
unica("tempest_of_leaves_and_branches", "Tempest of Leaves and Branches", 2, "veloce", ["sole", "aria", "pianta"], 1, "qualsiasi",
      [op("danno_invasori_distinti", n=5)], da="luogo_sacro", it="Tempesta di Foglie e Rami")
SPIRITI["sun_bright_whirlwind"] = {
    "nome_en": "Sun-Bright Whirlwind", "nome": "Turbine Splendente come il Sole", "nome_breve": "Turbine Solare", "colore": "#d8c24a",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=1)], [op("presenza", g=1), op("energia", n=4)],
                 [op("carta_potere"), op("presenza", g=4)]],
    "energia": [1, 2, "sole", 3, "4+aria", 6], "giocate": [1, 2, 3, "aria", 4, "5+sole"],
    "regole_speciali": ["vento_alle_spalle"],
    "carte_uniche": ["gift_of_the_sunlit_air", "gift_of_wind_sped_steps", "scatter_to_the_winds", "tempest_of_leaves_and_branches"],
    "preparazione": [{"terreno": "deserto", "presenze": 1}, {"terreno": "montagna", "scelta": "piu_bassa", "presenze": 2}],
    "innati": [
        {"nome_en": "Violent Windstorms", "nome": "Tempeste di Vento Violente", "velocita": "lenta", "gittata": 1, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"sole": 1, "aria": 2}, "eff": [op("spingi", pezzi=["esploratore"], n=1, fino=True)]},
                     {"el": {"sole": 2, "aria": 3}, "eff": [op("paura", n=1), op("spingi", pezzi=["esploratore", "villaggio"], n=2, fino=True)]},
                     {"el": {"sole": 2, "aria": 4}, "eff": [sp("danno_dove_spinti")]},
                     {"el": {"sole": 3, "aria": 5}, "eff": [op("danno", n=4)]}]},
    ],
    "plancia": "res://assets/spiriti/sun_bright_whirlwind/plancia.webp",
}
REGOLE["vento_alle_spalle"] = "Dopo che aggiungi una Presenza durante la Crescita, Spingi fino a 1 Esploratore o Dahan da quella terra."

d = {"nota": "Horizons of Spirit Island: 5 Spiriti con le loro carte uniche (tools/hz/genera_hz.py)",
     "poteri": UNICHE, "spiriti": SPIRITI, "regole_speciali": REGOLE, "italiano": IT}
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(UNICHE), "carte uniche,", len(SPIRITI), "Spiriti")
