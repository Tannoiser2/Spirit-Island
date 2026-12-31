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

# ---------------------------------------------------------------- Il Colosso dagli Occhi di Brace (Ember-Eyed Behemoth)
unica("blazing_intimidation", "Blazing Intimidation", 2, "veloce", ["fuoco", "pianta", "animale"], 1, "qualsiasi",
      [op("paura", n=1), sp("intimidazione")], it="Intimidazione Ardente")
unica("exaltation_of_grasping_roots", "Exaltation of Grasping Roots", 0, "lenta", ["luna", "fuoco", "terra", "pianta"], None, "altro_spirito",
      [sp("radici_avvinghianti")], it="Esaltazione delle Radici Avvinghianti")
unica("surging_lahar", "Surging Lahar", 2, "lenta", ["fuoco", "acqua", "terra"], 1, "qualsiasi",
      [op("danno", n=2), sp("se_mia_presenza_aggiungi", pezzo="terre_aride")], da="luogo_sacro", it="Colata di Fango Impetuosa")
unica("terrifying_rampage", "Terrifying Rampage", 1, "veloce", ["luna", "fuoco", "terra"], 1, "qualsiasi",
      [op("paura", n=1), sp("fuori_devastazione", n=2), op("spingi", pezzi=["dahan"], n=3)], it="Furia Terrificante")
SPIRITI["ember_eyed_behemoth"] = {
    "nome_en": "Ember-Eyed Behemoth", "nome": "Il Colosso dagli Occhi di Brace", "nome_breve": "Colosso di Brace", "colore": "#d07a30",
    "crescita": [[op("recupera_carte"), op("carta_potere")],
                 [op("presenza", g=3, terreni="giungla_o_presenza"), op("presenza", g=0)],
                 [op("carta_potere"), op("presenza", g=1), op("energia", n=3), op("scarta_carta_fuoco")],
                 [op("una_volta"), op("recupera_fuoco"), op("potenzia_incarna"), op("muovi_incarna", g=1)]],
    "energia": [0, 1, "2+fuoco", 3, "terra", "4+pianta", "5+fuoco"], "giocate": [1, 2, 2, 3, "fuoco", 4],
    "regole_speciali": ["behemoth_sorge", "passi_implacabili"],
    "carte_uniche": ["blazing_intimidation", "exaltation_of_grasping_roots", "surging_lahar", "terrifying_rampage"],
    "preparazione": [{"terreno": "palude", "scelta": "piu_alta_vicino_giungla", "presenze": 2, "segnalino": "incarna"}],
    "innati": [
        {"nome_en": "Smash, Stomp, and Flatten", "nome": "Schiacciare, Calpestare e Spianare", "velocita": "lenta", "gittata": 99,
         "da": "presenza", "bersaglio": "incarna", "ripeti_se_potenziata": True,
         "livelli": [{"el": {"fuoco": 2, "terra": 1}, "eff": [op("danno", n=2)]},
                     {"el": {"fuoco": 3, "terra": 1, "pianta": 1}, "eff": [op("danno", n=1), op("spingi", pezzi=["dahan"], n=1)]},
                     {"el": {"fuoco": 4, "terra": 2, "pianta": 1}, "eff": [op("paura", n=1), op("danno", n=1)]},
                     {"el": {"fuoco": 5, "terra": 2, "pianta": 2}, "eff": [op("danno", n=2), op("danno_dahan", n=2)]}]},
    ],
    "plancia": "res://assets/spiriti/ember_eyed_behemoth/plancia.webp",
}
REGOLE["behemoth_sorge"] = "Hai un'Incarna. Una volta per turno, nella fase degli Spiriti o in quella dei Poteri Veloci o Lenti, puoi Spingere l'Incarna oppure aggiungerla o spostarla in un tuo Luogo Sacro."
REGOLE["passi_implacabili"] = "Nei turni in cui non usi Poteri Innati puoi usare Il Colosso si Alza una volta in più."

# ---------------------------------------------------------------- Lo Sguardo Implacabile del Sole
def scelta(*o): return {"op": "scelta", "opzioni": list(o)}
unica("blinding_glare", "Blinding Glare", 0, "veloce", ["sole", "aria"], 0, "invasori",
      [scelta([op("paura", n=2)], [sp("salta_devasta")])],
      [{"el": {"sole": 5}, "invece": True, "eff": [scelta([op("paura", n=3)], [op("salta_azioni_invasori")])]}],
      da="luogo_sacro", it="Bagliore Accecante")
unica("focus_the_sun_s_rays", "Focus the Sun's Rays", 0, "lenta", ["sole", "fuoco", "aria"], 2, "qualsiasi",
      [op("danno", n=1), op("danno_dahan", n=2), sp("raggi_concentrati")], da="luogo_sacro", it="Concentrare i Raggi del Sole")
unica("unbearable_gaze", "Unbearable Gaze", 1, "lenta", ["sole", "fuoco"], 1, "qualsiasi",
      [op("paura", n=1), op("spingi", pezzi=["esploratore", "villaggio"], n=2)], da="luogo_sacro", it="Sguardo Insopportabile")
unica("wither_bodies_scar_stones", "Wither Bodies, Scar Stones", 1, "lenta", ["sole", "fuoco", "terra"], 2, "qualsiasi",
      [scelta([op("danno", n=1)], [op("aggiungi", pezzo="terre_aride", n=1)])], da="luogo_sacro", it="Avvizzire i Corpi, Sfregiare le Pietre")
SPIRITI["relentless_gaze_of_the_sun"] = {
    "nome_en": "Relentless Gaze of the Sun", "nome": "Lo Sguardo Implacabile del Sole", "nome_breve": "Sguardo del Sole", "colore": "#f0b030",
    "crescita_sempre": [op("presenza", g=2)],
    "crescita": [[op("recupera_carte"), op("presenze_distrutte_insieme", g=1)], [op("carta_potere")],
                 [op("energia_di_nuovo")], [op("muovi_presenze_insieme", g=3)]],
    "energia": [1, "2+sole", "3+fuoco", "sole", "4+qualsiasi", 5], "giocate": [1, 1, 2, "sole", 3, "recupera_una", 4],
    "regole_speciali": ["punizione_implacabile"],
    "carte_uniche": ["blinding_glare", "focus_the_sun_s_rays", "unbearable_gaze", "wither_bodies_scar_stones"],
    "preparazione": [{"terreno": "deserto", "scelta": "piu_bassa", "presenze": 2, "segnalino": "terre_aride"}],
    "innati": [
        {"nome_en": "Scorching Convergence", "nome": "Convergenza Rovente", "velocita": "lenta", "gittata": 1,
         "da": "luogo_sacro", "bersaglio": "qualsiasi",
         "livelli": [{"el": {"sole": 2}, "eff": [sp("convergenza"), op("danno", n=1, pezzi=["villaggio", "citta"])]},
                     {"el": {"sole": 3, "fuoco": 1}, "eff": [op("danno", n=3), op("danno_dahan", n=3), sp("flagello_senza_cascata")]},
                     {"el": {"sole": 4, "fuoco": 2, "aria": 1}, "eff": [sp("paura_se_distrutti", n=3)]},
                     {"el": {"sole": 5, "fuoco": 3, "aria": 2}, "eff": [sp("danno_per_mia_presenza")]}]},
        {"nome_en": "Consider a Harmonious Nature", "nome": "Considerare una Natura Armoniosa", "velocita": "veloce", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"sole": 3, "luna": 1}, "eff": [sp("armonia", tipo="luna")]},
                     {"el": {"sole": 3, "acqua": 1}, "eff": [sp("armonia", tipo="acqua")]},
                     {"el": {"sole": 3, "pianta": 1}, "eff": [sp("armonia_presenza")]},
                     {"el": {"sole": 3, "acqua": 1, "pianta": 1}, "eff": [sp("armonia_energia")]}]},
    ],
    "plancia": "res://assets/spiriti/relentless_gaze_of_the_sun/plancia.webp",
}
REGOLE["punizione_implacabile"] = "Dopo aver usato una carta Potere, se nella terra di origine avevi almeno 3 Presenze, puoi Ripeterla sulla stessa terra bersaglio quante volte vuoi, pagando ogni volta il suo costo più 1 Energia per ogni uso precedente in questo turno."

# ---------------------------------------------------------------- La Voce Errante che Lamenta il Delirio
unica("exhale_confusion_and_delirium", "Exhale Confusion and Delirium", 0, "veloce", ["sole", "luna", "aria"], 1, "discordia",
      [op("paura", n=2), sp("discordia_fuori_devastazione")], it="Esalare Confusione e Delirio")
unica("frightful_keening", "Frightful Keening", 1, "lenta", ["sole", "fuoco", "aria"], 99, "incarna",
      [sp("spingi_incarna", paura=2)], it="Lamento Spaventoso")
unica("turmoil_s_touch", "Turmoil's Touch", 0, "lenta", ["sole", "luna", "aria", "pianta"], None, "altro_spirito",
      [sp("tocco_tumulto")], it="Il Tocco del Tumulto")
unica("twist_perceptions", "Twist Perceptions", 1, "lenta", ["luna", "aria", "animale"], 1, "invasori",
      [sp("torci_percezioni")], it="Distorcere le Percezioni")
SPIRITI["wandering_voice_keens_delirium"] = {
    "nome_en": "Wandering Voice Keens Delirium", "nome": "La Voce Errante che Lamenta il Delirio", "nome_breve": "Voce Errante", "colore": "#8a5ab8",
    "crescita": [[op("recupera_carte"), op("muovi_incarna_presenza"), op("energia", n=1)],
                 [op("presenza", g=3), op("presenza", g=1)],
                 [op("carta_potere"), op("presenza", g=2), op("energia", n=1), op("elementi", el={"aria": 1})]],
    "energia": [0, 1, "qualsiasi", 2, "aria", 4, "spingi_incarna"], "giocate": [1, 2, 2, 3, "recupera_una", 4],
    "regole_speciali": ["voce_squillante", "tumulto_delirio", "vagare_insensato"],
    "carte_uniche": ["exhale_confusion_and_delirium", "frightful_keening", "turmoil_s_touch", "twist_perceptions"],
    "preparazione": [{"numero": 6, "presenze": 1, "segnalino": "incarna"}, {"numero": 7, "presenze": 1}],
    "innati": [
        {"nome_en": "Inscrutable Journeying", "nome": "Viaggio Imperscrutabile", "velocita": "veloce", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"aria": 1}, "eff": [sp("spingi_incarna")]},
                     {"el": {"aria": 3}, "eff": [sp("spingi_incarna")]},
                     {"el": {"aria": 5}, "eff": [sp("spingi_incarna")]},
                     {"el": {"luna": 2, "fuoco": 1, "aria": 4, "pianta": 1}, "eff": [sp("potenzia_incarna")]}]},
        {"nome_en": "Mind-Shattering Song", "nome": "Canto che Frantuma la Mente", "velocita": "lenta", "gittata": 1,
         "da": "presenza", "bersaglio": "discordia",
         "livelli": [{"el": {"luna": 1, "aria": 2}, "eff": [sp("paura_per_elemento", el="luna")]},
                     {"el": {"sole": 1, "aria": 2}, "eff": [sp("danno_discordia_per_sole")]},
                     {"el": {"sole": 1, "luna": 1, "aria": 4}, "eff": [sp("distruggi_discordia_coppie")]}]},
    ],
    "plancia": "res://assets/spiriti/wandering_voice_keens_delirium/plancia.webp",
}
REGOLE["voce_squillante"] = "Hai un'Incarna. Se è potenziata, Isola la sua terra."
REGOLE["tumulto_delirio"] = "Quando le tue Azioni aggiungono o spostano l'Incarna in una terra con Invasori, aggiungi lì 1 Discordia. Nelle terre con l'Incarna o adiacenti, se c'è Discordia, i Dahan non partecipano alla Devastazione."
REGOLE["vagare_insensato"] = "Quando le tue Azioni aggiungono Discordia a un Esploratore o a un Villaggio, puoi Spingerlo."

# ---------------------------------------------------------------- Un Soffio di Tenebra lungo la Schiena
unica("emerge_from_the_dread_night_wind", "Emerge from the Dread Night Wind", 1, "lenta", ["luna", "aria"], 99, "qualsiasi",
      [sp("emergi_dal_vento")], it="Emergere dal Terribile Vento Notturno")
unica("reach_from_the_infinite_darkness", "Reach from the Infinite Darkness", 0, "veloce", ["luna", "aria", "animale"], None, "io",
      [op("gittata_extra", n=1)], it="Allungarsi dall'Oscurità Infinita")
unica("swallowed_by_the_endless_dark", "Swallowed by the Endless Dark", 1, "veloce", ["luna", "aria", "acqua", "animale"], 0, "invasori",
      [op("paura", n=2), sp("rapisci", pezzi=["esploratore"])], [{"el": {"luna": 3, "aria": 3}, "eff": [sp("rapisci", pezzi=["citta", "villaggio", "esploratore"])]}],
      it="Inghiottiti dall'Oscurità Senza Fine")
unica("terror_of_the_hunted", "Terror of the Hunted", 1, "lenta", ["luna", "fuoco", "animale"], 0, "invasori",
      [op("se_presente", pezzo="bestia", eff=[op("paura", n=1), op("discordia", n=1)]), sp("discordia_per_terrore")], it="Il Terrore delle Prede")
SPIRITI["breath_of_darkness_down_your_spine"] = {
    "nome_en": "Breath of Darkness Down Your Spine", "nome": "Un Soffio di Tenebra lungo la Schiena", "nome_breve": "Soffio di Tenebra", "colore": "#3a3550",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("muovi_incarna_ovunque"), op("fuggono", n=99)],
                 [op("carta_potere"), op("presenza", g=3), op("fuggono", n=2)],
                 [op("presenza", g=1), op("muovi_incarna_presenza"), op("fuggono", n=1), op("energia_per_giocate")]],
    "energia": [1, 2, "luna", 3, "potenzia_incarna", "4+animale", "5+aria"], "giocate": [2, "muovi_presenza", 3, "luna", "recupera_una", "4+aria"],
    "regole_speciali": ["terrore_terra", "regno_ombra"],
    "carte_uniche": ["emerge_from_the_dread_night_wind", "reach_from_the_infinite_darkness", "swallowed_by_the_endless_dark", "terror_of_the_hunted"],
    "preparazione": [{"terreno": "giungla", "scelta": "piu_bassa", "presenze": 1, "segnalino": "incarna"},
                     {"terreno": "giungla", "presenze": 1}],
    "innati": [
        {"nome_en": "Leave a Trail of Deathly Silence", "nome": "Lasciare una Scia di Silenzio Mortale", "velocita": "veloce", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"luna": 2, "animale": 1}, "eff": [sp("danno_incarna", n=1), sp("spingi_incarna")]},
                     {"el": {"luna": 3, "aria": 1, "animale": 1}, "eff": [sp("danno_incarna", n=1), sp("spingi_incarna")]},
                     {"el": {"luna": 4, "aria": 2, "animale": 2}, "eff": [sp("danno_incarna", n=1), sp("spingi_incarna")]},
                     {"el": {"luna": 5, "aria": 2, "animale": 3}, "eff": [sp("incarna_nel_buio")]}]},
        {"nome_en": "Lost in the Endless Dark", "nome": "Perduti nell'Oscurità Senza Fine", "velocita": "lenta", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"luna": 2, "aria": 1}, "eff": [sp("paura_buio"), sp("peggiora_buio", n=1)]},
                     {"el": {"luna": 4, "aria": 3}, "eff": [sp("paura_buio"), sp("peggiora_buio", n=99)]},
                     {"el": {"luna": 3, "animale": 2}, "eff": [sp("bestia_mia_terra")]}]},
    ],
    "plancia": "res://assets/spiriti/breath_of_darkness_down_your_spine/plancia.webp",
}
REGOLE["terrore_terra"] = "Hai un'Incarna, che si potenzia quando scopri la sua casella. A ogni fase dei Poteri Veloci puoi Rapire 1 Esploratore/Villaggio dove si trova l'Incarna potenziata. Rapire = Spostare nell'Oscurità Senza Fine; quando i pezzi Fuggono tornano nelle terre con la tua Presenza o Incarna (se non possono, perdete). Quando i tuoi Poteri danneggerebbero o distruggerebbero direttamente l'unico Invasore di una terra, invece lo Rapiscono."
REGOLE["regno_ombra"] = "I tuoi Poteri che bersagliano una terra possono bersagliare l'Oscurità Senza Fine come se fosse una terra, ignorando la Gittata."

# ---------------------------------------------------------------- Danza che Risveglia i Terremoti
def se_carte(n, eff): return sp("se_carte_in_gioco", n=n, eff=eff)
unica("exaltation_of_echoed_steps", "Exaltation of Echoed Steps", 1, "lenta", ["luna", "acqua", "terra"], None, "altro_spirito",
      [sp("passi_eco")], it="Esaltazione dei Passi che Riecheggiano")
unica("gift_of_seismic_energy", "Gift of Seismic Energy", 3, "veloce", ["sole", "fuoco", "terra", "pianta"], None, "spirito",
      [sp("energia_sismica")], it="Dono dell'Energia Sismica")
unica("inspire_a_winding_dance", "Inspire a Winding Dance", 0, "lenta", ["luna", "acqua", "terra", "animale"], 1, "invasori",
      [op("spingi", pezzi=["esploratore", "villaggio"], n=1, fino=True), op("raduna", pezzi=["dahan"], n=1, fino=True)], it="Ispirare una Danza Sinuosa")
unica("radiating_tremors", "Radiating Tremors", 2, "lenta", ["luna", "fuoco", "terra"], 0, "qualsiasi",
      [op("danno", n=2), sp("spargi_scosse")], it="Scosse che si Irradiano")
unica("resounding_footfalls_sow_dismay", "Resounding Footfalls Sow Dismay", 3, "veloce", ["fuoco", "aria", "terra"], 0, "qualsiasi",
      [op("paura", n=1), op("aggiungi", pezzo="scossa", n=1), sp("salta_devasta")], it="Passi Rimbombanti Seminano lo Sgomento")
unica("rumblings_portend_a_greater_quake", "Rumblings Portend a Greater Quake", 1, "veloce", ["sole", "luna", "aria", "terra"], 1, "qualsiasi",
      [sp("brontolii"), op("spingi", pezzi=["dahan"], n=3, fino=True)], it="Brontolii Annunciano un Terremoto più Grande")
SPIRITI["dances_up_earthquakes"] = {
    "nome_en": "Dances Up Earthquakes", "nome": "Danza che Risveglia i Terremoti", "nome_breve": "Danza dei Terremoti", "colore": "#a0405a",
    "crescita": [[op("recupera_carte"), op("presenza_o_maggiore", g=2)],
                 [op("carta_potere"), op("presenza", g=1)],
                 [op("presenza", g=3), op("energia_imminenti"), op("recupera_una")]],
    "energia": [1, "muovi_presenza", 2, "imminente_giocata", 3, "imminente_energia", "4+qualsiasi"],
    "giocate": [2, "raduna_dahan", "luna+fuoco", "imminente_giocata", "terra", 3, 4],
    "regole_speciali": ["danza_decenni", "crescendo_cataclismico"],
    "carte_uniche": ["exaltation_of_echoed_steps", "gift_of_seismic_energy", "inspire_a_winding_dance", "radiating_tremors",
                     "resounding_footfalls_sow_dismay", "rumblings_portend_a_greater_quake"],
    "preparazione": [{"scelta": "piu_alta_con_dahan", "presenze": 1}],
    "innati": [
        {"nome_en": "Land Creaks with Tension", "nome": "La Terra Scricchiola per la Tensione", "velocita": "veloce", "gittata": None,
         "da": "presenza", "bersaglio": "io",
         "livelli": [{"el": {"terra": 1}, "eff": [sp("scossa_se_imminenti", n=1)]},
                     {"el": {"luna": 1, "terra": 1}, "eff": [sp("difesa_imminenti")]},
                     {"el": {"luna": 1, "terra": 2}, "eff": [sp("scossa_se_imminenti", n=3)]},
                     {"el": {"luna": 2, "terra": 3}, "eff": [sp("difesa_imminenti")]}]},
        {"nome_en": "Earth Shudders, Buildings Fall", "nome": "La Terra Trema, gli Edifici Crollano", "velocita": "lenta", "gittata": 0,
         "da": "presenza", "bersaglio": "scossa",
         "livelli": [{"el": {"fuoco": 2, "terra": 3}, "eff": [se_carte(3, [sp("danno_per_scossa", n=2)])]},
                     {"el": {"fuoco": 3, "terra": 4}, "eff": [se_carte(5, [op("paura", n=1), sp("scosse_ovunque")])]},
                     {"el": {"fuoco": 4, "terra": 5}, "eff": [se_carte(7, [op("paura", n=2), sp("crollo_finale")])]}]},
    ],
    "plancia": "res://assets/spiriti/dances_up_earthquakes/plancia.webp",
}
REGOLE["danza_decenni"] = "Quando giocheresti una carta Potere puoi invece pagarci sopra quanta Energia vuoi: diventa imminente e si mette da parte per un turno futuro. (Non dà Elementi; resta tua e si può Dimenticare.)"
REGOLE["crescendo_cataclismico"] = "Quando guadagni Energia dalla traccia Presenza, ogni carta resa imminente in un turno precedente guadagna anche l'Energia indicata. Se una ha Energia almeno pari al suo costo, scarta l'Energia e gioca la carta (senza usare carte giocabili)."

# ---------------------------------------------------------------- Acque Ferite che Sanguinano
unica("blood_water_and_bloodlust", "Blood Water and Bloodlust", 1, "lenta", ["fuoco", "acqua", "animale"], 1, "qualsiasi",
      [op("aggiungi", pezzo="bestia", n=1), op("aggiungi", pezzo="malattia", n=1)], da="presenza_flagello", it="Acqua di Sangue e Sete di Sangue")
unica("boon_of_corrupted_blood", "Boon of Corrupted Blood", 1, "veloce", ["sole", "fuoco", "animale"], None, "spirito",
      [sp("sangue_corrotto")], it="Dono del Sangue Corrotto")
unica("draw_to_the_water_s_edge", "Draw to the Water's Edge", 1, "veloce", ["sole", "acqua", "pianta"], 0, "qualsiasi",
      [op("raduna", pezzi=["villaggio"], n=2, fino=True)], it="Attirare in Riva all'Acqua")
unica("wrack_with_pain_and_grief", "Wrack with Pain and Grief", 1, "lenta", ["acqua", "pianta", "animale"], 1, "invasori",
      [op("paura", n=2), op("spingi", pezzi=["esploratore"], n=1), op("spingi", pezzi=["villaggio"], n=1)], da="presenza_flagello",
      it="Straziare di Dolore e di Lutto")
SPIRITI["wounded_waters_bleeding"] = {
    "nome_en": "Wounded Waters Bleeding", "nome": "Acque Ferite che Sanguinano", "nome_breve": "Acque Ferite", "colore": "#3a9a9a",
    "crescita": [[op("recupera_carte"), op("carta_potere"), op("energia", n=1)],
                 [op("carta_potere"), op("presenza", g=2)],
                 [op("richiede_guarigione"), op("presenza", g=3), op("energia", n=3), op("presenza_distrutta_crescita", g=1)]],
    "energia": [0, "qualsiasi", "raduna_flagello", 1, 3, "4+qualsiasi", "5+qualsiasi"],
    "giocate": [1, 3, "recupera_una", 4],
    "vincoli_tracce": {"giocate": {"1": ["energia", 3]}},
    "giocate_da_energia": [3, 2],
    "energia_iniziale": 4,
    "regole_speciali": ["via_guarigione"],
    "carte_uniche": ["blood_water_and_bloodlust", "boon_of_corrupted_blood", "draw_to_the_water_s_edge", "wrack_with_pain_and_grief"],
    "preparazione": [{"scelta": "con_flagello", "presenze": 2},
                     {"scelta": "piu_alta_villaggio_stampato", "presenze": 2, "flagelli": 1}],
    "innati": [
        {"nome_en": "Swirl and Spill", "nome": "Turbinare e Riversarsi", "velocita": "lenta", "gittata": 1,
         "da": "presenza", "bersaglio": "qualsiasi", "rimosso_da": "waters_taste_of_ruin",
         "livelli": [{"el": {"acqua": 2}, "eff": [op("spingi", pezzi=["esploratore", "dahan", "flagello"], n=2, fino=True)]},
                     {"el": {"acqua": 3, "animale": 1}, "eff": [op("paura", n=1), op("spingi", pezzi=["villaggio", "bestia"], n=2, fino=True)]},
                     {"el": {"acqua": 5, "pianta": 2, "animale": 2}, "eff": [sp("peggiora_dove_spinti")]}]},
        {"nome_en": "Sanguinary Taint", "nome": "Contagio Sanguinario", "velocita": "lenta", "gittata": 1,
         "da": "presenza", "bersaglio": "qualsiasi", "rimosso_da": "waters_renew",
         "livelli": [{"el": {"animale": 2}, "eff": [op("paura", n=1), op("danno", n=1), op("spingi", pezzi=["dahan"], n=1)]},
                     {"el": {"acqua": 1, "animale": 3}, "eff": [op("danno", n=1), op("aggiungi", pezzo="bestia", n=1)]},
                     {"el": {"fuoco": 2, "acqua": 2, "animale": 5}, "eff": [op("paura", n=1), op("danno", n=4), op("aggiungi", pezzo="malattia", n=1)]}]},
        {"nome_en": "Call to a Fastness of Renewal", "nome": "Richiamo a un Rifugio di Rinnovamento", "velocita": "veloce", "gittata": 1,
         "da": "presenza", "bersaglio": "qualsiasi", "richiede": "waters_renew",
         "livelli": [{"el": {"acqua": 1}, "eff": [op("raduna", pezzi=["dahan"], n=2, fino=True)]},
                     {"el": {"acqua": 2, "pianta": 1}, "eff": [sp("difesa_o_peggiora")]},
                     {"el": {"acqua": 3, "pianta": 1}, "eff": [op("aggiungi", pezzo="bestia", n=1)]},
                     {"el": {"sole": 1, "acqua": 4, "pianta": 2}, "eff": [sp("invasore_in_dahan")]}]},
        {"nome_en": "Afflict with Bloodthirst", "nome": "Affliggere con la Sete di Sangue", "velocita": "veloce", "gittata": 1,
         "da": "presenza", "bersaglio": "qualsiasi", "richiede": "waters_taste_of_ruin",
         "livelli": [{"el": {"animale": 1}, "eff": [op("raduna", pezzi=["bestia"], n=1)]},
                     {"el": {"fuoco": 1, "animale": 3}, "eff": [op("se_invasori", eff=[op("paura", n=2)])]},
                     {"el": {"sole": 1, "fuoco": 2, "animale": 4}, "eff": [sp("sete_di_sangue")]},
                     {"el": {"fuoco": 1, "animale": 2}, "eff": [sp("bestie_spingono")]}]},
    ],
    "plancia": "res://assets/spiriti/wounded_waters_bleeding/plancia.webp",
}
REGOLE["via_guarigione"] = "Dopo aver giocato le carte, a ogni fase degli Spiriti: prendi un Segno di Guarigione dell'Elemento fra Acqua e Animale che hai di più; poi puoi prendere una carta Guarigione se ne soddisfi i requisiti (la prima dal turno 3); poi distruggi 1 Presenza o Dimentica una carta Potere (a meno che una carta Guarigione abbia tolto questa regola)."

# ----------------------------------------------------------------
uniche_ids = {c["id"] for c in UNICHE}
d["poteri"] = [c for c in d.get("poteri", []) if c.get("tipo") != "unica" or c["id"] not in uniche_ids] + UNICHE
d.setdefault("spiriti", {}).update(SPIRITI)
d.setdefault("regole_speciali", {}).update(REGOLE)
d.setdefault("italiano", {}).update(IT)
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(UNICHE), "carte uniche,", len(SPIRITI), "Spiriti")
