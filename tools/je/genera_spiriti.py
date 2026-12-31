#!/usr/bin/env python3
"""Spiriti di Jagged Earth -> dati/je.json (spiriti, carte uniche, regole speciali, titoli italiani).
Da eseguire dopo genera_poteri.py (che riscrive i Poteri Minori e Maggiori)."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
p = os.path.join(R, "dati", "je.json")
d = json.load(open(p))
UNICHE = []
SPIRITI = {}
REGOLE = {}
IT = {}
def sp(id, **k): x = {"op": "speciale", "id": id}; x.update(k); return x
def op(o, **k): x = {"op": o}; x.update(k); return x
def scelta(*o): return {"op": "scelta", "opzioni": list(o)}
def unica(id, nome, costo, vel, el, g, bers, eff, soglie=None, da="presenza", it=""):
    UNICHE.append({"id": id, "nome_en": nome, "tipo": "unica", "costo": costo, "velocita": vel, "elementi": el, "gittata": g,
                   "da": da, "bersaglio": bers, "effetti": eff, "soglie": soglie or [], "immagine": "res://assets/carte/je/%s.jpg" % id})
    IT[id] = {"titolo": it}

# ---------------------------------------------------------------- Vulcano che Torreggia
unica("exaltation_of_molten_stone", "Exaltation of Molten Stone", 1, "veloce", ["luna", "fuoco", "terra"], None, "altro_spirito",
      [sp("esaltazione")], it="Esaltazione della Pietra Fusa")
unica("lava_flows", "Lava Flows", 1, "lenta", ["fuoco", "terra"], 1, "qualsiasi",
      [scelta([op("aggiungi", pezzo="terre_aride", n=1), op("aggiungi", pezzo="selvaggio", n=1)], [op("danno", n=1)])], it="Colate di Lava")
unica("pyroclastic_bombardment", "Pyroclastic Bombardment", 3, "veloce", ["fuoco", "aria", "terra"], 2, "qualsiasi",
      [op("danno_ciascuno", pezzi=["villaggio", "citta"], n=1), op("danno_dahan_ciascuno", n=1), op("danno", n=1), op("danno_dahan", n=1)],
      da="luogo_sacro", it="Bombardamento Piroclastico")
unica("rain_of_ash", "Rain of Ash", 2, "lenta", ["fuoco", "aria", "terra"], 1, "qualsiasi",
      [op("se_invasori", eff=[op("paura", n=2)]), sp("pioggia_cenere")], it="Pioggia di Cenere")
SPIRITI["volcano_looming_high"] = {
    "nome_en": "Volcano Looming High", "nome": "Vulcano che Torreggia", "nome_breve": "Vulcano", "colore": "#b8401c",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=3)],
                 [op("presenza", g=0), op("presenza", g=0)],
                 [op("carta_potere"), op("presenza", g=4), op("giocata_extra"), op("energia", n=2)]],
    "energia": [1, 2, "terra", 3, 4, 5], "giocate": [1, "fuoco", "terra", 2, "aria", 3, "fuoco", 4],
    "regole_speciali": ["casa_montana", "crollo_lava", "picchi_torreggianti"],
    "carte_uniche": ["exaltation_of_molten_stone", "lava_flows", "pyroclastic_bombardment", "rain_of_ash"],
    "preparazione": [{"terreno": "montagna", "presenze": 1}],
    "innati": [
        {"nome_en": "Explosive Eruption", "nome": "Eruzione Esplosiva", "velocita": "veloce", "gittata": 0, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"fuoco": 2, "terra": 2}, "eff": [sp("eruzione")]},
                     {"el": {"fuoco": 3, "terra": 3}, "eff": []},
                     {"el": {"fuoco": 4, "aria": 2, "terra": 4}, "eff": []},
                     {"el": {"fuoco": 5, "aria": 3, "terra": 5}, "eff": []}]},
        {"nome_en": "Powered by the Furnace of the Earth", "nome": "Alimentato dalla Fornace della Terra", "velocita": "lenta", "gittata": 0,
         "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"terra": 3}, "eff": [sp("presenza_distrutta_qui")]},
                     {"el": {"fuoco": 3}, "eff": [op("carta_potere")]},
                     {"el": {"fuoco": 4, "terra": 4}, "eff": [sp("raccogli_presenze", n=2)]},
                     {"el": {"fuoco": 5}, "eff": [sp("presenze_alle_tracce", n=2)]}]},
    ],
    "plancia": "res://assets/spiriti/volcano_looming_high/plancia.webp",
}
REGOLE["casa_montana"] = "La tua Presenza può essere aggiunta o spostata solo nelle Montagne."
REGOLE["crollo_lava"] = "Quando la tua Presenza viene Distrutta, in quella terra infliggi 1 Danno per ogni Presenza Distrutta sia agli Invasori sia ai Dahan."
REGOLE["picchi_torreggianti"] = "Le tue carte Potere hanno +1 Gittata se nella terra d'origine hai 3 o più Presenze."

# ---------------------------------------------------------------- Pietra dalla Sfida Incrollabile
unica("jagged_shards_push_from_the_earth", "Jagged Shards Push from the Earth", 0, "lenta", ["fuoco", "terra"], 1, "qualsiasi",
      [op("aggiungi", pezzo="terre_aride", n=1), op("spingi", pezzi=["dahan"], n=2, fino=True)], it="Schegge Aguzze Spuntano dalla Terra")
unica("plows_shatter_on_rocky_ground", "Plows Shatter on Rocky Ground", 2, "lenta", ["terra"], 1, "qualsiasi",
      [scelta([op("danno_ciascuno", pezzi=["villaggio", "citta"], n=1), op("spingi", pezzi=["villaggio"], n=1, fino=True)], [op("distruggi", pezzi=["villaggio"], n=1)])],
      it="Gli Aratri si Spezzano sul Terreno Roccioso")
unica("scarred_and_stony_land", "Scarred and Stony Land", 2, "lenta", ["luna", "terra"], 1, "flagello",
      [op("danno", n=2), op("aggiungi", pezzo="terre_aride", n=1), sp("flagello_in_scatola")], da="luogo_sacro", it="Terra Sfregiata e Sassosa")
unica("stubborn_solidity", "Stubborn Solidity", 1, "veloce", ["sole", "terra", "animale"], 1, "qualsiasi",
      [op("difesa", per="dahan", n=1), sp("dahan_immutabili")], it="Solidità Ostinata")
SPIRITI["stone_s_unyielding_defiance"] = {
    "nome_en": "Stone's Unyielding Defiance", "nome": "Pietra dalla Sfida Incrollabile", "nome_breve": "Pietra", "colore": "#8d8a82",
    "crescita": [[op("recupera_carte"), op("elementi", el={"terra": 2}), op("presenza", g=3, terreni="montagna_o_presenza")],
                 [op("presenza", g=2), op("energia", n=3)],
                 [op("carta_potere"), op("presenza", g=1)]],
    "energia": [2, 3, "giocata", 4, "giocata", 6, "giocata"], "giocate": [1, "terra", "terra", "terra+recupera_una", "terra+qualsiasi", "2+terra"],
    "regole_speciali": ["resistenza_roccia", "strati_profondi"],
    "carte_uniche": ["jagged_shards_push_from_the_earth", "plows_shatter_on_rocky_ground", "scarred_and_stony_land", "stubborn_solidity"],
    "preparazione": [{"terreno": "montagna", "scelta": "piu_bassa_senza_dahan"}, {"scelta": "vicina_flagello_o_deserto"}],
    "innati": [
        {"nome_en": "Hold the Island Fast with a Bulwark of Will", "nome": "Tenere Salda l'Isola con un Baluardo di Volontà", "velocita": "veloce",
         "gittata": None, "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"terra": 2}, "eff": [sp("baluardo", costo=2)]},
                     {"el": {"terra": 4}, "invece": True, "eff": [sp("baluardo", costo=1)]},
                     {"el": {"terra": 6, "pianta": 1}, "eff": [sp("baluardo_presenze")]}]},
        {"nome_en": "Let Them Break Themselves Against the Stone", "nome": "Che si Spezzino da Soli contro la Pietra", "velocita": "veloce",
         "gittata": 0, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"terra": 3}, "eff": [sp("spezzarsi", livello=1)]},
                     {"el": {"terra": 5}, "invece": True, "eff": [sp("spezzarsi", livello=2)]},
                     {"el": {"sole": 2, "terra": 7}, "eff": [sp("spezzarsi_altrove")]}]},
    ],
    "plancia": "res://assets/spiriti/stone_s_unyielding_defiance/plancia.webp",
}
REGOLE["resistenza_roccia"] = "Quando viene aggiunto Flagello in una delle tue terre, a meno che il Flagello superi poi la tua Presenza, non si propaga e non Distrugge Presenze (tue o di altri)."
REGOLE["strati_profondi"] = "La prima volta che scopri ciascuna casella «+1 carta giocabile» della tua traccia, guadagni un Potere Minore."

# ---------------------------------------------------------------- Richiamo delle Terre Selvagge Profonde
unica("gift_of_the_untamed_wild", "Gift of the Untamed Wild", 0, "lenta", ["luna", "fuoco", "aria", "pianta"], None, "spirito",
      [scelta([sp("selvaggio_dest")], [sp("presenza_in_malattia")])], it="Dono della Natura Indomita")
unica("perils_of_the_deepest_island", "Perils of the Deepest Island", 1, "lenta", ["luna", "pianta", "animale"], 0, "interna",
      [op("paura", n=1), op("aggiungi", pezzo="terre_aride", n=1), op("aggiungi", pezzo="bestia", n=1), op("spingi", pezzi=["dahan"], n=2, fino=True)],
      it="Pericoli dell'Isola più Profonda")
unica("softly_beckon_ever_inward", "Softly Beckon Ever Inward", 2, "lenta", ["luna", "aria"], 0, "interna",
      [op("raduna", pezzi=[t], n=2, fino=True) for t in ["esploratore", "villaggio", "bestia", "dahan"]], it="Richiamare Piano Sempre più all'Interno")
unica("swallowed_by_the_wilderness", "Swallowed by the Wilderness", 1, "veloce", ["fuoco", "aria", "pianta", "animale"], 0, "interna",
      [op("paura", n=2), sp("inghiottiti")], it="Inghiottiti dalle Terre Selvagge")
SPIRITI["lure_of_the_deep_wilderness"] = {
    "nome_en": "Lure of the Deep Wilderness", "nome": "Richiamo delle Terre Selvagge Profonde", "nome_breve": "Richiamo Selvaggio", "colore": "#7a9a2e",
    # «Scegline una» fra due gruppi: qui tutte le combinazioni
    "crescita": [a + b for a in [[op("recupera_carte"), op("energia", n=1)], [op("presenza", g=4, terreni="interna")]]
                 for b in [[op("elementi_uno", el=["luna", "aria", "pianta"])], [op("energia", n=2)], [op("carta_potere")]]],
    "energia": [1, 2, "luna", "3+pianta", "4+aria", "5+recupera_una"], "giocate": [1, 2, "animale", 3, 4, "5r"],
    "regole_speciali": ["casa_cuore_isola", "incanta_esploratori"],
    "carte_uniche": ["gift_of_the_untamed_wild", "perils_of_the_deepest_island", "softly_beckon_ever_inward", "swallowed_by_the_wilderness"],
    "preparazione": [{"numero": 8, "presenze": 2, "segnalino": "bestia"}, {"numero": 7}],
    "innati": [
        {"nome_en": "Forsake Society to Chase After Dreams", "nome": "Abbandonare la Società per Inseguire Sogni", "velocita": "lenta",
         "gittata": 1, "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"luna": 2}, "eff": [sp("abbandona_societa", tipo="esploratore", n=1)]},
                     {"el": {"luna": 2, "aria": 1}, "invece": True, "eff": [sp("abbandona_societa", tipo="villaggio", n=2)]},
                     {"el": {"luna": 3, "aria": 2, "animale": 1}, "invece": True, "eff": [sp("abbandona_societa", tipo="citta", n=3)]},
                     {"el": {"aria": 4}, "eff": [op("ripeti")]}]},
        {"nome_en": "Never Heard From Again", "nome": "Mai più Ritrovati", "velocita": "lenta", "gittata": 0, "da": "presenza", "bersaglio": "interna",
         "livelli": [{"el": {"fuoco": 1, "pianta": 3}, "eff": [op("aggiungi", pezzo="terre_aride", n=1)]},
                     {"el": {"pianta": 2}, "eff": [sp("mai_piu_ritrovati")]},
                     {"el": {"pianta": 4, "animale": 1}, "eff": [op("danno", n=2), sp("paura_esploratori_distrutti")]},
                     {"el": {"pianta": 6}, "eff": [op("ripeti")]}]},
    ],
    "plancia": "res://assets/spiriti/lure_of_the_deep_wilderness/plancia.webp",
}
REGOLE["casa_cuore_isola"] = "La tua Presenza può essere aggiunta o spostata solo nelle terre Interne."
REGOLE["incanta_esploratori"] = "Per ogni tua Presenza in una terra, fino a 2 Esploratori non partecipano alla Devastazione."

# ---------------------------------------------------------------- Briccone Ghignante che Semina Guai
unica("impersonate_authority", "Impersonate Authority", 0, "lenta", ["sole", "aria", "animale"], 1, "qualsiasi",
      [op("discordia", n=1)], it="Spacciarsi per un'Autorità")
unica("incite_the_mob", "Incite the Mob", 1, "lenta", ["luna", "fuoco", "aria", "animale"], 1, "invasori",
      [sp("aizza_folla")], it="Aizzare la Folla")
unica("overenthusiastic_arson", "Overenthusiastic Arson", 1, "veloce", ["fuoco", "aria", "animale"], 1, "qualsiasi",
      [op("distruggi", pezzi=["villaggio"], n=1), sp("incendio_entusiasta")], it="Incendio Troppo Entusiasta")
unica("unexpected_tigers", "Unexpected Tigers", 0, "lenta", ["luna", "fuoco", "animale"], 1, "qualsiasi",
      [op("se_invasori", eff=[op("paura", n=1)]), sp("tigri_inattese")], it="Tigri Inattese")
SPIRITI["grinning_trickster_stirs_up_trouble"] = {
    "nome_en": "Grinning Trickster Stirs Up Trouble", "nome": "Briccone Ghignante che Semina Guai", "nome_breve": "Briccone", "colore": "#b08a4a",
    "crescita_scelte": 2,
    "crescita": [[op("costo", n=1), op("recupera_carte"), op("muovi_presenza", g=1)], [op("presenza", g=2)], [op("carta_potere")], [op("energia_pari_giocate")]],
    "energia": [1, "luna", 2, "qualsiasi", "fuoco", 3], "giocate": [2, "spingi_dahan", 3, 3, 4, "aria", 5],
    "regole_speciali": ["talento_per_la_discordia", "pulire_i_pasticci"],
    "carte_uniche": ["impersonate_authority", "incite_the_mob", "overenthusiastic_arson", "unexpected_tigers"],
    "preparazione": [{"scelta": "piu_alta_con_dahan"}, {"numero": 4}],
    "innati": [
        {"nome_en": "Let's See What Happens", "nome": "Vediamo Cosa Succede", "velocita": "veloce", "gittata": 1, "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"luna": 1, "fuoco": 1, "aria": 2}, "eff": [sp("vediamo")]},
                     {"el": {"luna": 2, "fuoco": 1, "aria": 2}, "eff": [sp("vediamo_tieni")]}]},
        {"nome_en": "Why Don't You and Them Fight", "nome": "Perché Non Fate a Botte?", "velocita": "veloce", "gittata": 0, "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"luna": 3}, "eff": []},
                     {"el": {"aria": 3}, "eff": [op("discordia", n=1)]},
                     {"el": {"fuoco": 3}, "eff": [sp("botte")]},
                     {"el": {"animale": 3}, "eff": [op("se_presente", pezzo="bestia", eff=[op("danno", n=2)], altrimenti=[op("raduna", pezzi=["bestia"], n=1, fino=True)])]}]},
    ],
    "plancia": "res://assets/spiriti/grinning_trickster_stirs_up_trouble/plancia.webp",
}
REGOLE["talento_per_la_discordia"] = "Dopo che un tuo Potere aggiunge Discordia in una terra, puoi pagare 1 Energia per aggiungere 1 Discordia entro Gittata 1 da quella terra."
REGOLE["pulire_i_pasticci"] = "Dopo che un tuo Potere Rimuove Flagello, Distruggi 1 tua Presenza. Non vale per Vediamo Cosa Succede."

# ---------------------------------------------------------------- Coltre di Nebbia Silenziosa
unica("dissolving_vapors", "Dissolving Vapors", 2, "lenta", ["aria", "acqua"], 0, "qualsiasi",
      [op("paura", n=1), op("danno_ciascuno", pezzi=["citta", "villaggio", "esploratore"], n=1), op("danno_dahan_ciascuno", n=1)], it="Vapori Dissolventi")
unica("flowing_and_silent_forms_dart_by", "Flowing and Silent Forms Dart By", 0, "veloce", ["luna", "aria", "acqua"], 0, "qualsiasi",
      [op("se_invasori", eff=[op("paura", n=2)]), sp("presenza_sfuggente"), sp("raccogli_altra_presenza")], it="Forme Fluide e Silenziose Guizzano Via")
unica("the_fog_closes_in", "The Fog Closes In", 1, "lenta", ["luna", "aria", "acqua"], 0, "qualsiasi",
      [sp("danno_distinti_vicini"), op("spingi", pezzi=["dahan"], n=2)], it="La Nebbia si Chiude")
unica("unnerving_pall", "Unnerving Pall", 1, "veloce", ["luna", "aria", "animale"], 0, "invasori",
      [scelta([op("paura", n=1), sp("danneggiati_inerti", n=3)], [op("paura", n=1), op("difesa", per="presenza", n=1)])], it="Un Velo Inquietante")
SPIRITI["shroud_of_silent_mist"] = {
    "nome_en": "Shroud of Silent Mist", "nome": "Coltre di Nebbia Silenziosa", "nome_breve": "Coltre di Nebbia", "colore": "#9fc6c8",
    "crescita": [[op("recupera_carte"), op("carta_potere")], [op("presenza", g=0), op("presenza", g=0)],
                 [op("carta_potere"), op("presenza", g=3, terreni=["montagna", "palude"])]],
    "energia": [0, 1, "acqua", 2, "aria"], "giocate": [1, 2, "muovi_presenza", "luna", 3, 4, "recupera_una", 5],
    "regole_speciali": ["forza_freddo_buio", "nebbie_mobili", "morte_lenta_silenziosa"],
    "carte_uniche": ["dissolving_vapors", "flowing_and_silent_forms_dart_by", "the_fog_closes_in", "unnerving_pall"],
    "preparazione": [{"terreno": "palude"}, {"terreno": "montagna"}],
    "innati": [
        {"nome_en": "Suffocating Shroud", "nome": "Coltre Soffocante", "velocita": "lenta", "gittata": 0, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"luna": 1, "aria": 2, "acqua": 1}, "eff": [op("danno", n=1)]},
                     {"el": {"luna": 2, "aria": 3, "acqua": 2}, "eff": [sp("danno_distinti_vicini")]},
                     {"el": {"luna": 4, "aria": 4, "acqua": 3}, "eff": [op("danno", n=1)]},
                     {"el": {"luna": 5, "aria": 6, "acqua": 4}, "eff": [op("danno_ciascuno", pezzi=["citta", "villaggio", "esploratore"], n=1)]}]},
        {"nome_en": "Lost in the Swirling Haze", "nome": "Perduti nella Foschia Vorticosa", "velocita": "lenta", "gittata": 0, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"aria": 1, "acqua": 2}, "eff": [op("spingi", pezzi=["dahan"], n=1, fino=True)]},
                     {"el": {"aria": 2, "acqua": 3}, "invece": True, "eff": [op("spingi", pezzi=["esploratore", "dahan"], n=2, fino=True)]},
                     {"el": {"aria": 3, "acqua": 4}, "eff": [op("spingi", pezzi=["esploratore", "dahan"], n=2, fino=True)]}]},
    ],
    "plancia": "res://assets/spiriti/shroud_of_silent_mist/plancia.webp",
}
REGOLE["forza_freddo_buio"] = "Una volta per turno, quando guadagni una carta Potere senza Fuoco, guadagni 1 Energia."
REGOLE["nebbie_mobili"] = "Quando bersagli una terra con un Potere puoi Radunare 1 tua Presenza nella terra bersaglio o in una adiacente: può servire per Gittata e bersaglio. (Qui: +1 Gittata a tutti i Poteri.)"
REGOLE["morte_lenta_silenziosa"] = "Invasori e Dahan nelle tue terre non guariscono i Danni. Quando il tempo passa: 1 Paura (max 5) per ogni tua terra con Invasori danneggiati, e 1 Energia ogni 3 di queste terre."

# ---------------------------------------------------------------- Vendetta come una Peste Ardente
unica("fetid_breath_spreads_infection", "Fetid Breath Spreads Infection", 2, "lenta", ["aria", "acqua", "animale"], 1, "invasori",
      [op("paura", n=1), op("aggiungi", pezzo="malattia", n=1)], it="L'Alito Fetido Diffonde il Contagio")
unica("fiery_vengeance", "Fiery Vengeance", 0, "veloce", ["sole", "fuoco"], None, "spirito",
      [sp("vendetta_ardente")], it="Vendetta Ardente")
unica("plaguebearers", "Plaguebearers", 1, "lenta", ["fuoco", "acqua", "animale"], 2, "malattia",
      [op("se_invasori", eff=[op("paura", n=1)]), sp("portatori_peste")], it="Portatori di Peste")
unica("strike_low_with_sudden_fevers", "Strike Low with Sudden Fevers", 2, "veloce", ["fuoco", "aria", "terra", "animale"], 1, "malattia",
      [op("paura", n=1), op("salta_azione", azione="devasta")], it="Abbattere con Febbri Improvvise")
SPIRITI["vengeance_as_a_burning_plague"] = {
    "nome_en": "Vengeance as a Burning Plague", "nome": "Vendetta come una Peste Ardente", "nome_breve": "Vendetta", "colore": "#d0402a",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=1)],
                 [op("presenza", g=2, terreni="edifici_o_flagello"), op("presenza", g=2, terreni="edifici_o_flagello")],
                 [op("carta_potere"), op("presenza_o_malattia", g=1), op("energia", n=1)]],
    "energia": [1, 2, "animale", 3, 4], "giocate": [1, 2, "fuoco", 2, 3, 3, 4],
    "regole_speciali": ["terrore_della_peste", "pestilenza_persistente", "vendetta_per_la_corruzione"],
    "carte_uniche": ["fetid_breath_spreads_infection", "fiery_vengeance", "plaguebearers", "strike_low_with_sudden_fevers"],
    "preparazione": [{"scelta": "con_flagello"}, {"terreno": "palude", "scelta": "senza_dahan"}],
    "presenze_distrutte_iniziali": 1,
    "innati": [
        {"nome_en": "Epidemics Run Rampant", "nome": "Le Epidemie Dilagano", "velocita": "veloce", "gittata": 1, "da": "presenza", "bersaglio": "malattia",
         "livelli": [{"el": {"fuoco": 1, "animale": 3}, "eff": [sp("epidemia")]},
                     {"el": {"fuoco": 2, "acqua": 1, "animale": 4}, "eff": []},
                     {"el": {"fuoco": 3, "acqua": 3, "animale": 5}, "eff": []}]},
        {"nome_en": "Savage Revenge", "nome": "Vendetta Selvaggia", "velocita": "lenta", "gittata": 0, "da": "presenza", "bersaglio": "edifici",
         "livelli": [{"el": {"aria": 3}, "eff": [op("gittata", n=1)]},
                     {"el": {"fuoco": 3, "animale": 1}, "eff": [sp("vendetta_selvaggia")]},
                     {"el": {"fuoco": 4, "animale": 2}, "eff": []},
                     {"el": {"fuoco": 5, "aria": 2, "animale": 2}, "eff": []}]},
    ],
    "plancia": "res://assets/spiriti/vengeance_as_a_burning_plague/plancia.webp",
}
REGOLE["terrore_della_peste"] = "Quando la Malattia impedirebbe una Costruzione su una plancia con la tua Presenza, puoi lasciare che la Costruzione avvenga (senza togliere la Malattia) e fare 1 Paura. (Qui: la Malattia ferma sempre la Costruzione.)"
REGOLE["pestilenza_persistente"] = "Dopo che la tua Presenza viene Distrutta da qualcosa che non è un'azione di uno Spirito, aggiungi 1 Malattia dove era ogni Presenza Distrutta."
REGOLE["vendetta_per_la_corruzione"] = "Per le tue azioni il Flagello sull'isola conta anche come Terre Aride."

# ---------------------------------------------------------------- Molte Menti si Muovono come Una
unica("a_dreadful_tide_of_scurrying_flesh", "A Dreadful Tide of Scurrying Flesh", 0, "veloce", ["luna", "aria", "acqua", "animale"], 1, "bestie",
      [sp("marea_orrenda")], da="luogo_sacro", it="Una Marea Orrenda di Carne Brulicante")
unica("boon_of_swarming_bedevilment", "Boon of Swarming Bedevilment", 0, "veloce", ["fuoco", "aria", "acqua", "animale"], None, "altro_spirito",
      [sp("difesa_presenze_dest")], it="Dono del Tormento Sciamante")
unica("ever_multiplying_swarm", "Ever-Multiplying Swarm", 1, "lenta", ["fuoco", "aria", "terra", "animale"], 0, "qualsiasi",
      [op("aggiungi", pezzo="bestia", n=2)], it="Sciame che si Moltiplica Senza Fine")
unica("guide_the_way_on_feathered_wings", "Guide the Way on Feathered Wings", 0, "veloce", ["sole", "aria", "animale"], 1, "qualsiasi",
      [sp("guida_ali")], it="Guidare il Cammino su Ali Piumate")
unica("pursue_with_scratches_pecks_and_stings", "Pursue with Scratches, Pecks, and Stings", 0, "veloce", ["sole", "fuoco", "aria", "animale"], 2, "bestie",
      [op("paura", n=1), sp("inseguimento")], it="Inseguire con Graffi, Beccate e Punture")
SPIRITI["many_minds_move_as_one"] = {
    "nome_en": "Many Minds Move as One", "nome": "Molte Menti si Muovono come Una", "nome_breve": "Molte Menti", "colore": "#5b5b6b",
    "crescita": [[op("recupera_carte"), op("carta_potere")], [op("presenza", g=1), op("presenza", g=0)],
                 [op("presenza_con_bestia", g=3), op("energia", n=1), op("raduna_bestia_crescita", g=2)]],
    "energia": [0, 1, "aria", 2, "animale", 3, 4], "giocate": [1, 2, "carta_pagando", 3, 3, 4, 5],
    "regole_speciali": ["veloci_come_il_pensiero", "unione_di_sciami"],
    "carte_uniche": ["a_dreadful_tide_of_scurrying_flesh", "boon_of_swarming_bedevilment", "ever_multiplying_swarm", "guide_the_way_on_feathered_wings",
                     "pursue_with_scratches_pecks_and_stings"],
    "preparazione": [{"scelta": "con_bestie", "segnalino": "bestia"}],
    "innati": [
        {"nome_en": "The Teeming Host Arrives", "nome": "Arriva l'Orda Brulicante", "velocita": "veloce", "gittata": 2, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"aria": 2, "animale": 1}, "eff": [op("raduna", pezzi=["bestia"], n=1, fino=True)]},
                     {"el": {"aria": 3, "acqua": 1, "animale": 2}, "invece": True, "eff": [op("raduna", pezzi=["bestia"], n=1, per_elemento="aria", fino=True)]},
                     {"el": {"fuoco": 1, "aria": 4, "animale": 2}, "eff": [op("spingi", pezzi=["bestia"], n=3, fino=True)]}]},
        {"nome_en": "Beset and Confound the Invaders", "nome": "Assalire e Confondere gli Invasori", "velocita": "veloce", "gittata": 2, "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"aria": 1, "animale": 2}, "eff": [sp("assalire_confondere")]},
                     {"el": {"aria": 2, "animale": 3}, "eff": []},
                     {"el": {"aria": 3, "animale": 4}, "eff": []},
                     {"el": {"aria": 4, "terra": 1, "animale": 5}, "eff": []}]},
    ],
    "plancia": "res://assets/spiriti/many_minds_move_as_one/plancia.webp",
}
REGOLE["veloci_come_il_pensiero"] = "Quando Raduni o Spingi Bestie, possono arrivare da (o andare in) terre fino a 2 di distanza. (Qui vale per la Crescita e per l'Orda Brulicante.)"
REGOLE["unione_di_sciami"] = "I tuoi Luoghi Sacri possono contare anche come Bestie (mai più di 1 per terra)."

# ---------------------------------------------------------------- Giorni Spezzati Squarciano il Cielo
unica("absolute_stasis", "Absolute Stasis", 1, "veloce", ["sole", "aria", "terra"], 2, "qualsiasi",
      [sp("paga_tempo", n=1, eff=[sp("stasi_assoluta")])], da="luogo_sacro", it="Stasi Assoluta")
unica("blur_the_arc_of_years", "Blur the Arc of Years", 1, "veloce", ["sole", "luna", "aria"], 1, "qualsiasi",
      [sp("arco_degli_anni"), sp("paga_tempo", n=1, facoltativo=True, eff=[sp("arco_degli_anni")])], it="Confondere l'Arco degli Anni")
unica("pour_time_sideways", "Pour Time Sideways", 1, "veloce", ["luna", "aria", "acqua"], None, "io",
      [sp("paga_tempo", n=3, eff=[sp("tempo_di_lato")])], it="Versare il Tempo di Lato")
unica("the_past_returns_again", "The Past Returns Again", 0, "veloce", ["sole", "luna"], None, "io",
      [sp("passato_ritorna")], it="Il Passato Ritorna Ancora")
SPIRITI["fractured_days_split_the_sky"] = {
    "nome_en": "Fractured Days Split the Sky", "nome": "Giorni Spezzati Squarciano il Cielo", "nome_breve": "Giorni Spezzati", "colore": "#3f6fc4",
    "crescita": [[op("elementi", el={"aria": 1}), op("recupera_carte"), op("tempo", n=2)],
                 [op("elementi", el={"luna": 1}), op("carta_potere"), op("presenza", g=2), op("tempo_o_giocate", n=2)],
                 [op("elementi", el={"sole": 1}), op("muovi_presenza", g=4), op("carta_giorni"), op("tempo_o_energia", n=3)]],
    "energia": [1, 1, 2, 2, 2, 3], "giocate": [1, 1, 1, 2, 2, 3],
    "regole_speciali": ["frammenti_di_tempo", "giorni_mai_esistiti"],
    "carte_uniche": ["absolute_stasis", "blur_the_arc_of_years", "pour_time_sideways", "the_past_returns_again"],
    "preparazione": [{"scelta": "piu_bassa_con_dahan"}, {"scelta": "senza_dahan", "presenze": 2}],
    "innati": [
        {"nome_en": "Slip the Flow of Time", "nome": "Scivolare nel Flusso del Tempo", "velocita": "veloce", "gittata": None, "da": "presenza", "bersaglio": "spirito",
         "livelli": [{"el": {"luna": 3, "aria": 1}, "eff": [sp("lente_come_veloci", n=1)]},
                     {"el": {"sole": 2, "luna": 2}, "eff": [op("recupera_invece_di_scartare", n=1)]},
                     {"el": {"sole": 3, "aria": 2}, "eff": [sp("giocata_extra_dest")]}]},
        {"nome_en": "Visions of a Shifting Future", "nome": "Visioni di un Futuro Mutevole", "velocita": "lenta", "gittata": None, "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"sole": 1, "luna": 2, "aria": 2}, "eff": [sp("visioni_futuro")]},
                     {"el": {"sole": 2, "luna": 3, "aria": 2}, "invece": True, "eff": [sp("visioni_futuro", fondo=True)]}]},
    ],
    "plancia": "res://assets/spiriti/fractured_days_split_the_sky/plancia.webp",
}
REGOLE["frammenti_di_tempo"] = "Ogni Presenza su questa abilità vale 1 Tempo; molti tuoi Poteri costano Tempo, da spendere quando li risolvi. Quando guadagni 1 Tempo prendi una Presenza dalla tua traccia (scoprendo la casella); quando spendi 1 Tempo la rimetti su una traccia, o la Distruggi se non ci sono caselle libere."
REGOLE["giorni_mai_esistiti"] = "La tua terza opzione di Crescita ti fa guadagnare una carta Potere a scelta da un mazzetto speciale creato nella preparazione. Quando guadagni una carta Potere in altro modo, puoi aggiungere al mazzetto una carta non scelta."

# ---------------------------------------------------------------- Memoria Mutevole delle Ere
unica("boon_of_ancient_memories", "Boon of Ancient Memories", 1, "lenta", ["luna", "acqua", "terra", "pianta"], None, "spirito",
      [op("se_me_stesso", eff=[op("carta_potere", tipo="minore")], altrimenti=[op("carta_potere", tipo="")])], it="Dono di Ricordi Antichi")
unica("elemental_teachings", "Elemental Teachings", 0, "veloce", ["luna", "aria", "terra"], None, "spirito",
      [sp("prepara_elemento", n=1), sp("insegnamenti_elementali")], it="Insegnamenti Elementali")
unica("share_secrets_of_survival", "Share Secrets of Survival", 0, "veloce", ["sole", "aria", "terra"], 1, "qualsiasi",
      [scelta([sp("dahan_salute_piu2")], [op("raduna", pezzi=["dahan"], n=2, fino=True)])],
      [{"el": {"aria": 3}, "invece": True, "eff": [sp("dahan_salute_piu2"), op("raduna", pezzi=["dahan"], n=2, fino=True)]}], da="luogo_sacro",
      it="Condividere i Segreti della Sopravvivenza")
unica("study_the_invaders_fears", "Study the Invaders' Fears", 0, "veloce", ["luna", "aria", "animale"], 0, "edifici",
      [op("paura", n=2), sp("rivela_paura")], it="Studiare le Paure degli Invasori")
SPIRITI["shifting_memory_of_ages"] = {
    "nome_en": "Shifting Memory of Ages", "nome": "Memoria Mutevole delle Ere", "nome_breve": "Memoria delle Ere", "colore": "#a07850",
    "crescita": [[op("recupera_carte"), op("presenza", g=0)], [op("carta_potere"), op("presenza", g=2)],
                 [op("presenza", g=1), op("energia", n=2)], [op("energia", n=9)]],
    "energia": [0, 1, 2, "3+prepara", 4, "recupera_una", 5, "6+prepara"], "giocate": [1, 2, 2, "scarta_due", 3],
    "regole_speciali": ["lunghe_ere", "intuizioni_del_mondo"],
    "carte_uniche": ["boon_of_ancient_memories", "elemental_teachings", "share_secrets_of_survival", "study_the_invaders_fears"],
    "preparazione": [{"terreno": "deserto_o_montagna", "presenze": 2}],
    "preparati_iniziali": {"luna": 1, "aria": 1, "terra": 1},
    "innati": [
        {"nome_en": "Learn the Invaders' Tactics", "nome": "Imparare le Tattiche degli Invasori", "velocita": "veloce", "gittata": 1, "da": "presenza", "bersaglio": "invasori",
         "livelli": [{"el": {"terra": 2}, "eff": [op("difesa", n=2)]},
                     {"el": {"aria": 1, "terra": 2}, "invece": True, "eff": [op("difesa", n=3)]},
                     {"el": {"luna": 2, "aria": 3, "terra": 4}, "invece": True, "eff": [sp("difesa_scarti_invasori")]}]},
        {"nome_en": "Observe the Ever-Changing World", "nome": "Osservare il Mondo che Sempre Cambia", "velocita": "veloce", "gittata": 1, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"luna": 1}, "eff": [sp("prepara_elemento", n=1)]},
                     {"el": {"luna": 2, "aria": 1}, "invece": True, "eff": [sp("prepara_elemento", n=2)]}]},
    ],
    "plancia": "res://assets/spiriti/shifting_memory_of_ages/plancia.webp",
}
REGOLE["lunghe_ere"] = "Quando dovresti Dimenticare una carta Potere dalla mano, puoi invece scartarla (al massimo una volta per azione)."
REGOLE["intuizioni_del_mondo"] = "Alcune tue azioni ti fanno Preparare segnalini Elemento, tenuti qui finché non li usi; scegli liberamente gli Elementi. Ogni segnalino speso ti dà 1 di quell'Elemento per una sola azione."

# ---------------------------------------------------------------- La Luce delle Stelle Cerca la sua Forma
unica("boon_of_reimagining", "Boon of Reimagining", 1, "lenta", ["luna"], None, "spirito",
      [sp("reimmaginare")], it="Dono di Reimmaginazione")
unica("gather_the_scattered_light_of_stars", "Gather the Scattered Light of Stars", 0, "lenta", ["luna"], None, "io",
      [sp("luce_stelle")], it="Raccogliere la Luce Sparsa delle Stelle")
unica("peace_of_the_nighttime_sky", "Peace of the Nighttime Sky", 1, "veloce", ["luna"], 1, "qualsiasi",
      [sp("pace_notte")], da="luogo_sacro", it="Pace del Cielo Notturno")
unica("shape_the_self_anew", "Shape the Self Anew", 0, "lenta", ["luna"], None, "io",
      [op("carta_potere", tipo="minore")], [{"el": {"luna": 4}, "invece": True, "eff": [op("carta_potere", tipo="maggiore")]}],
      it="Plasmare di Nuovo Se Stesso")
SPIRITI["starlight_seeks_its_form"] = {
    "nome_en": "Starlight Seeks Its Form", "nome": "La Luce delle Stelle Cerca la sua Forma", "nome_breve": "Luce delle Stelle", "colore": "#8a6fd6",
    "crescita": [[op("recupera_una")], [op("presenza", g=0)], [op("energia", n=1)], [op("muovi_presenza", g=3)]],
    "crescita_scelte": 3,
    "tracce_crescita": [
        {"caselle": [""], "opzioni": [[op("recupera_meta")], [op("carta_potere"), op("muovi_presenza", g=1)]]},
        {"caselle": [""], "opzioni": [[op("energia", n=3)], [op("giocata_extra"), op("muovi_presenza", g=2)]]},
        {"caselle": ["+1", "elemento+1"], "opzioni": [[op("recupera_carte")], [op("carta_potere"), op("energia", n=1)]]},
        {"caselle": ["+1", "+1"], "opzioni": [[op("danno_crescita", n=2)], [op("giocata_extra"), op("lente_come_veloci")]]},
    ],
    "energia": [1, 2, "elemento", 4], "giocate": [2, "elemento", "elemento", 3],
    "regole_speciali": ["crescita_genera_crescita", "natura_che_si_addensa"],
    "carte_uniche": ["boon_of_reimagining", "gather_the_scattered_light_of_stars", "peace_of_the_nighttime_sky", "shape_the_self_anew"],
    "preparazione": [{"scelta": "piu_alta_con_dahan", "presenze": 1}],
    "innati": [
        {"nome_en": "Air Moves, Earth Endures", "nome": "L'Aria Muove, la Terra Resiste", "velocita": "veloce", "gittata": 1, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"aria": 3}, "eff": [scelta([op("spingi", pezzi=["esploratore"], n=2, fino=True)], [op("spingi", pezzi=["villaggio"], n=1, fino=True)])]},
                     {"el": {"terra": 3}, "eff": [op("difesa", n=5)]}]},
        {"nome_en": "Fire Burns, Water Soothes", "nome": "Il Fuoco Brucia, l'Acqua Lenisce", "velocita": "lenta", "gittata": 1, "da": "luogo_sacro", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"fuoco": 3}, "eff": [op("paura", n=1), op("danno", n=2)]},
                     {"el": {"acqua": 3}, "eff": [op("rimuovi", pezzi=["flagello"], n=1)]}]},
        {"nome_en": "Wood Seeks Growth, Humans Seek Freedom", "nome": "Il Legno Cerca la Crescita, gli Uomini la Libertà", "velocita": "lenta", "gittata": 2, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"pianta": 3}, "eff": [sp("carta_spirito_presente")]},
                     {"el": {"animale": 3}, "eff": [scelta([op("per_pezzo", pezzo="dahan", eff=[op("danno", n=1)])], [op("spingi", pezzi=["dahan"], n=3, fino=True)])]}]},
        {"nome_en": "Sidereal Guidance", "nome": "Guida Siderale", "velocita": "lenta", "gittata": 1, "da": "presenza", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"luna": 2}, "eff": [op("raduna", pezzi=["esploratore", "dahan"], n=1, fino=True)]},
                     {"el": {"luna": 3}, "invece": True, "eff": [op("raduna", pezzi=["esploratore"], n=3, fino=True)]}]},
        {"nome_en": "Stars Blaze in the Daytime Sky", "nome": "Le Stelle Ardono nel Cielo di Giorno", "velocita": "lenta", "gittata": None, "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"sole": 4}, "eff": [op("paura", n=3), op("energia", n=1), sp("recupera_una_carta")]}]},
    ],
    "plancia": "res://assets/spiriti/starlight_seeks_its_form/plancia.webp",
}
REGOLE["crescita_genera_crescita"] = "Hai 6 tracce Presenza. 4 sono accanto a righe di scelte di Crescita, che all'inizio non sono disponibili: quando svuoti una di queste tracce scegli una delle sue due opzioni, che diventa subito disponibile (l'altra resta indisponibile per tutta la partita). Quando aggiungi una Presenza da una casella con +1, guadagni 1 Energia."
REGOLE["natura_che_si_addensa"] = "Quando scopri una casella Elemento, mettici un segnalino Elemento a tua scelta: quell'Elemento è permanente e sempre disponibile, come se fosse stampato sulla traccia."

# ---------------------------------------------------------------- scrittura
ids = {u["id"] for u in UNICHE}
d["poteri"] = [x for x in d["poteri"] if x["id"] not in ids] + UNICHE
d.setdefault("spiriti", {}).update(SPIRITI)
d.setdefault("regole_speciali", {}).update(REGOLE)
d.setdefault("italiano", {}).update(IT)
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(UNICHE), "carte uniche,", len(SPIRITI), "Spiriti")
