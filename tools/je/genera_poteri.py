#!/usr/bin/env python3
"""Poteri Minori e Maggiori, carte Paura di Jagged Earth -> dati/je.json (poteri, paura, italiano).
Gli effetti usano il linguaggio di scripts/core/effetti.gd; quelli particolari sono «speciale»."""
import json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
P = []
def c(id, nome, tipo, costo, vel, el, g, bers, eff, soglie=None, da="presenza", it=""):
    P.append({"id": id, "nome_en": nome, "tipo": tipo, "costo": costo, "velocita": vel, "elementi": el,
              "gittata": g, "da": da, "bersaglio": bers, "effetti": eff, "soglie": soglie or [],
              "immagine": "res://assets/carte/je/%s.jpg" % id, "_it": it})
def sp(id, **k): d = {"op": "speciale", "id": id}; d.update(k); return d
def op(o, **k): d = {"op": o}; d.update(k); return d
def scelta(*o): return {"op": "scelta", "opzioni": list(o)}
INV = ["citta", "villaggio", "esploratore"]
# ---------------------------------------------------------------- Minori
m = "minore"
c("bats_scout_for_raids_by_darkness", "Bats Scout for Raids by Darkness", m, 1, "lenta", ["luna", "aria", "animale"], 2, "qualsiasi",
  [scelta([op("danno", per="dahan", n=1, pezzi=["villaggio", "citta"])], [op("paura", n=1), op("raduna", pezzi=["dahan"], n=2, fino=True)])],
  it="I Pipistrelli Esplorano per le Razzie dell'Oscurità")
c("birds_cry_warning", "Birds Cry Warning", m, 1, "veloce", ["sole", "aria", "animale"], 3, "dahan",
  [scelta([sp("dahan_salute_piu2")], [op("spingi", pezzi=["dahan"], n=3, fino=True)])], it="Gli Uccelli Lanciano l'Allarme")
c("blood_draws_predators", "Blood Draws Predators", m, 1, "veloce", ["sole", "fuoco", "acqua", "animale"], 1, "qualsiasi",
  [sp("sangue_predatori")], it="Il Sangue Attira i Predatori")
c("call_to_guard", "Call to Guard", m, 0, "veloce", ["sole", "aria", "terra"], 1, "qualsiasi",
  [op("raduna", pezzi=["dahan"], n=1, fino=True), op("se_presente", pezzo="dahan", eff=[scelta([op("difesa", per="dahan", n=1)], [sp("guardia")])])],
  it="Chiamata alla Guardia")
c("carapaced_land", "Carapaced Land", m, 0, "veloce", ["terra", "pianta", "animale"], 0, "qualsiasi",
  [op("difesa", n=3)], [{"el": {"terra": 2}, "eff": [op("difesa", n=3)]}], it="Terra Corazzata")
c("desiccating_winds", "Desiccating Winds", m, 1, "lenta", ["fuoco", "aria", "terra"], 1, ["montagna", "deserto"],
  [op("se_presente", pezzo="terre_aride", eff=[op("danno", n=1)]), op("aggiungi", pezzo="terre_aride", n=1)], da="luogo_sacro", it="Venti Disseccanti")
c("dire_metamorphosis", "Dire Metamorphosis", m, 1, "lenta", ["luna", "aria", "terra", "animale"], 1, "qualsiasi",
  [op("paura", n=1), op("danno", n=1), op("danno_dahan", n=1), op("aggiungi", pezzo="terre_aride", n=1), op("aggiungi", pezzo="bestia", n=1),
   op("aggiungi", pezzo="malattia", n=1), op("discordia", n=1), op("aggiungi", pezzo="selvaggio", n=1), op("aggiungi", pezzo="flagello", n=1)],
  it="Metamorfosi Terribile")
c("domesticated_animals_go_berserk", "Domesticated Animals Go Berserk", m, 1, "veloce", ["luna", "fuoco", "animale"], 0, "edifici",
  [op("paura", n=1), op("difesa", n=5)], [{"el": {"luna": 3}, "eff": [op("aggiungi", pezzo="bestia", n=1)]}], it="Gli Animali Domestici Impazziscono")
c("dry_wood_explodes_in_smoldering_splinters", "Dry Wood Explodes in Smoldering Splinters", m, 1, "lenta", ["fuoco", "aria", "pianta"], 0,
  ["montagna", "giungla", "deserto"], [op("paura", n=2), op("danno", n=1)], it="Il Legno Secco Esplode in Schegge Ardenti")
c("entrap_the_forces_of_corruption", "Entrap the Forces of Corruption", m, 1, "veloce", ["terra", "pianta", "animale"], 1, "qualsiasi",
  [op("raduna", pezzi=["flagello"], n=1, fino=True), sp("isola"), sp("no_cascata")], it="Intrappolare le Forze della Corruzione")
c("favor_of_the_sun_and_star_lit_dark", "Favor of the Sun and Star-Lit Dark", m, 1, "veloce", ["sole", "luna", "pianta"], 1, "qualsiasi",
  [op("difesa", n=4), op("spingi", pezzi=["flagello"], n=1, fino=True)], [{"el": {"sole": 2}, "eff": [op("paura", n=1)]}], da="luogo_sacro",
  it="Favore del Sole e del Buio Stellato")
c("flow_downriver_blow_downwind", "Flow Downriver, Blow Downwind", m, 0, "lenta", ["aria", "acqua", "pianta"], 2, "qualsiasi",
  [op("spingi", pezzi=["flagello", "villaggio", "esploratore"], n=1, fino=True)], da="luogo_sacro", it="Scorri col Fiume, Soffia col Vento")
c("gift_of_nature_s_connection", "Gift of Nature's Connection", m, 0, "veloce", [], None, "spirito",
  [scelta([op("energia", n=2)], [op("elementi_scelti", n=2)]), op("se_altro_spirito", eff=[sp("elemento_io")])], it="Dono del Legame con la Natura")
c("gift_of_twinned_days", "Gift of Twinned Days", m, 1, "veloce", ["sole", "luna"], None, "altro_spirito",
  [sp("giorni_gemelli")], it="Dono dei Giorni Gemelli")
c("haunted_by_primal_memories", "Haunted by Primal Memories", m, 1, "veloce", ["luna", "aria", "terra"], 2, "invasori",
  [op("paura", n=1), op("difesa", n=3), op("se_presente", pezzo="bestia", eff=[op("paura", n=2)])], da="luogo_sacro",
  it="Perseguitati da Ricordi Primordiali")
c("hazards_spread_across_the_island", "Hazards Spread Across the Island", m, 0, "veloce", ["fuoco", "aria", "terra", "pianta"], 2, "qualsiasi",
  [sp("pericoli_diffusi")], da="luogo_sacro", it="I Pericoli si Diffondono sull'Isola")
c("like_calls_to_like", "Like Calls to Like", m, 1, "lenta", ["sole", "acqua", "pianta"], 1, "qualsiasi",
  [op("se_presente", pezzo=t, eff=[op("raduna", pezzi=[t], n=1, fino=True)]) for t in ["esploratore", "villaggio", "dahan", "flagello", "bestia"]],
  it="Il Simile Richiama il Simile")
c("mesmerized_tranquility", "Mesmerized Tranquility", m, 0, "veloce", ["acqua", "terra", "animale"], 0, "qualsiasi",
  [sp("isola"), sp("danno_meno_per_invasore")], it="Quiete Ipnotica")
c("renewing_boon", "Renewing Boon", m, 1, "lenta", ["sole", "terra", "pianta"], None, "altro_spirito",
  [sp("dono_rinnovamento")], it="Dono Rigenerante")
c("scream_disease_into_the_wind", "Scream Disease into the Wind", m, 1, "veloce", ["aria", "acqua", "animale"], None, "altro_spirito",
  [op("gittata_extra", n=1), sp("urlo_malattia")], it="Urlare la Malattia nel Vento")
c("sear_anger_into_the_wild_lands", "Sear Anger into the Wild Lands", m, 0, "lenta", ["sole", "fuoco", "pianta"], 1, "qualsiasi",
  [scelta([op("aggiungi", pezzo="terre_aride", n=1)], [op("se_presente", pezzo="selvaggio", eff=[op("se_invasori", eff=[op("paura", n=1), op("danno", n=1)])])])],
  it="Imprimere la Rabbia nelle Terre Selvagge")
c("set_them_on_an_ever_twisting_trail", "Set Them on an Ever-Twisting Trail", m, 1, "veloce", ["aria", "pianta", "animale"], 1, "qualsiasi",
  [scelta([op("raduna", pezzi=["esploratore"], n=1)], [op("spingi", pezzi=["esploratore"], n=1)]), sp("isola")], da="luogo_sacro",
  it="Su un Sentiero che Non Smette di Girare")
c("skies_herald_the_season_of_return", "Skies Herald the Season of Return", m, 1, "veloce", ["sole", "luna", "pianta", "animale"], 1, "qualsiasi",
  [sp("ritorno_presenza"), op("raduna", pezzi=["dahan"], n=2, fino=True), op("spingi", pezzi=["flagello"], n=1)], it="I Cieli Annunciano la Stagione del Ritorno")
c("strong_and_constant_currents", "Strong and Constant Currents", m, 0, "veloce", ["sole", "acqua", "terra"], 0, "costiera",
  [scelta([sp("correnti_spingi")], [sp("correnti_dahan")])], [{"el": {"acqua": 2}, "invece": True, "eff": [sp("correnti_spingi"), sp("correnti_dahan")]}],
  it="Correnti Forti e Costanti")
c("sucking_ooze", "Sucking Ooze", m, 0, "veloce", ["luna", "acqua", "terra"], 1, ["deserto", "palude"],
  [op("se_invasori", eff=[op("paura", n=2)]), sp("isola")], it="Fanghiglia che Risucchia")
c("sunset_s_fire_flows_across_the_land", "Sunset's Fire Flows Across the Land", m, 1, "lenta", ["sole", "luna", "fuoco", "acqua"], 1, "qualsiasi",
  [op("paura", n=1), op("danno", n=1), op("paga", n=1, eff=[sp("danno_adiacente", n=1)])], da="luogo_sacro", it="Il Fuoco del Tramonto Scorre sulla Terra")
c("territorial_strife", "Territorial Strife", m, 0, "lenta", ["sole", "fuoco", "animale"], 1, "citta",
  [scelta([op("danno", n=3, pezzi=["esploratore", "villaggio"])], [op("discordia", n=1)])], it="Contese Territoriali")
c("terror_turns_to_madness", "Terror Turns to Madness", m, 0, "lenta", ["luna", "aria", "acqua"], 2, "invasori",
  [sp("terrore_follia")], it="Il Terrore Diventa Follia")
c("the_shore_seethes_with_hatred", "The Shore Seethes with Hatred", m, 1, "lenta", ["fuoco", "acqua", "terra", "pianta"], 1, "costiera",
  [op("paura", n=1), op("aggiungi", pezzo="terre_aride", n=1), op("aggiungi", pezzo="selvaggio", n=1)], it="La Riva Ribolle d'Odio")
c("thriving_chokefungus", "Thriving Chokefungus", m, 1, "lenta", ["luna", "acqua", "pianta"], 1, ["giungla", "palude"],
  [op("aggiungi", pezzo="malattia", n=1), op("aggiungi", pezzo="terre_aride", n=1)], da="luogo_sacro", it="Fungo Soffocante Rigoglioso")
c("treacherous_waterways", "Treacherous Waterways", m, 0, "veloce", ["fuoco", "acqua", "terra"], 1, ["montagna", "palude"],
  [scelta([op("aggiungi", pezzo="selvaggio", n=1)], [op("spingi", pezzi=["esploratore"], n=1)])], it="Corsi d'Acqua Insidiosi")
c("unquenchable_flames", "Unquenchable Flames", m, 1, "lenta", ["luna", "fuoco", "terra"], 2, "qualsiasi",
  [op("paura", n=1), op("danno", n=1, pezzi=["villaggio", "citta"]), sp("non_guariscono")], [{"el": {"fuoco": 2}, "eff": [op("aggiungi", pezzo="terre_aride", n=1)]}],
  da="luogo_sacro", it="Fiamme Inestinguibili")
c("weep_for_what_is_lost", "Weep for What Is Lost", m, 0, "lenta", ["fuoco", "acqua", "animale"], 1, "flagello",
  [sp("piangi_perduto")], it="Piangere Ciò che è Perduto")
# ---------------------------------------------------------------- Maggiori
M = "maggiore"
c("angry_bears", "Angry Bears", M, 3, "lenta", ["sole", "fuoco", "animale"], 0, "qualsiasi",
  [op("paura", n=2), op("danno", n=2), op("se_presente", pezzo="bestia", eff=[op("danno", n=2), op("spingi", pezzi=["bestia"], n=1, fino=True)],
   altrimenti=[op("aggiungi", pezzo="bestia", n=1)])], [{"el": {"fuoco": 2, "animale": 3}, "eff": [op("paura", n=1), sp("orsi_adiacente")]}], it="Orsi Furiosi")
c("bargains_of_power_and_protection", "Bargains of Power and Protection", M, 2, "veloce", ["sole", "acqua", "terra"], 0, "dahan",
  [sp("patti_potere")], [{"el": {"sole": 3, "acqua": 2, "terra": 2}, "invece": True, "eff": [sp("patti_potere", traccia=True)]}], it="Patti di Potere e Protezione")
c("draw_towards_a_consuming_void", "Draw Towards a Consuming Void", M, 8, "lenta", [], 0, "qualsiasi",
  [sp("vuoto_divorante")], it="Attirare verso un Vuoto Divorante")
c("dream_of_the_untouched_land", "Dream of the Untouched Land", M, 6, "veloce", ["luna", "acqua", "terra", "pianta", "animale"], 1, "qualsiasi",
  [op("rimuovi", pezzi=["flagello"], n=3), sp("rimuovi_salute", n=3)], da="luogo_sacro", it="Sogno della Terra Incontaminata")
c("focus_the_land_s_anguish", "Focus the Land's Anguish", M, 5, "lenta", ["sole"], 1, "qualsiasi",
  [op("raduna", pezzi=["flagello"], n=5, fino=True), sp("angoscia")], [{"el": {"sole": 3}, "invece": True, "eff": [op("raduna", pezzi=["flagello"], n=5, fino=True), sp("angoscia", n=2)]}],
  it="Concentrare l'Angoscia della Terra")
c("forests_of_living_obsidian", "Forests of Living Obsidian", M, 4, "lenta", ["sole", "fuoco", "terra", "pianta"], 0, "qualsiasi",
  [sp("ossidiana")], [{"el": {"sole": 2, "fuoco": 3, "terra": 3}, "eff": [op("ripeti")]}], it="Foreste di Ossidiana Vivente")
c("infestation_of_venomous_spiders", "Infestation of Venomous Spiders", M, 4, "veloce", ["aria", "terra", "pianta", "animale"], 2, "invasori",
  [op("aggiungi", pezzo="bestia", n=1), op("raduna", pezzi=["bestia"], n=1, fino=True), sp("ragni")],
  [{"el": {"aria": 2, "terra": 2, "animale": 3}, "eff": [op("danno", n=4)]}], da="luogo_sacro", it="Infestazione di Ragni Velenosi")
c("irresistible_call", "Irresistible Call", M, 6, "veloce", ["sole", "aria", "pianta"], 2, "interna",
  [op("raduna", pezzi=["villaggio"], n=5, fino=True), op("raduna", pezzi=["dahan"], n=5, fino=True), op("raduna", pezzi=["bestia"], n=5, fino=True),
   op("raduna", pezzi=["esploratore"], n=15, fino=True)], [{"el": {"sole": 2, "aria": 3, "pianta": 2}, "eff": [op("salta_azioni_invasori"), sp("isola")]}],
  da="luogo_sacro", it="Richiamo Irresistibile")
c("melt_earth_into_quicksand", "Melt Earth into Quicksand", M, 4, "veloce", ["luna", "acqua", "terra"], 1, ["deserto", "palude"],
  [op("paura", n=1), op("danno", n=2), sp("isola"), sp("sabbie_mobili")],
  [{"el": {"luna": 2, "acqua": 4, "terra": 2}, "eff": [op("danno", n=4), op("aggiungi", pezzo="terre_aride", n=1), op("aggiungi", pezzo="selvaggio", n=1)]}],
  it="Sciogliere la Terra in Sabbie Mobili")
c("settle_into_hunting_grounds", "Settle into Hunting-Grounds", M, 3, "veloce", ["luna", "fuoco", "pianta", "animale"], None, "io",
  [sp("terreno_di_caccia")], [{"el": {"pianta": 2, "animale": 3}, "eff": [sp("caccia_extra")]}], it="Stabilirsi in Terreni di Caccia")
c("sleep_and_never_waken", "Sleep and Never Waken", M, 3, "veloce", ["luna", "aria", "terra", "animale"], 2, "qualsiasi",
  [op("salta_azioni_invasori"), sp("sonno_eterno", n=2)], [{"el": {"luna": 3, "aria": 2, "animale": 2}, "eff": [sp("sonno_eterno_ovunque", n=6)]}],
  da="presenza_deserto", it="Dormi e Non Svegliarti Più")
c("spill_bitterness_into_the_earth", "Spill Bitterness into the Earth", M, 5, "veloce", ["fuoco", "acqua", "terra"], 0, "qualsiasi",
  [op("danno", n=6), op("aggiungi", pezzo="terre_aride", n=2), op("aggiungi", pezzo="flagello", n=1), sp("amarezza_adiacenti")],
  [{"el": {"fuoco": 3, "acqua": 3}, "eff": [sp("danno_ciascuno_adiacenti", n=3)]}], it="Versare Amarezza nella Terra")
c("storm_swath", "Storm-Swath", M, 3, "lenta", ["fuoco", "aria", "acqua"], 1, "qualsiasi",
  [op("paura", n=2), op("danno_ciascuno", pezzi=INV, n=1), sp("danno_origine")],
  [{"el": {"fuoco": 2, "aria": 3, "acqua": 2}, "eff": [op("paura", n=1), op("distruggi", pezzi=["villaggio"], n=1)]}], da="luogo_sacro", it="Scia di Tempesta")
c("the_wounded_wild_turns_on_its_assailants", "The Wounded Wild Turns on Its Assailants", M, 4, "lenta", ["fuoco", "pianta", "animale"], 1, "flagello",
  [op("aggiungi", pezzo="terre_aride", n=2), op("raduna", pezzi=["bestia"], n=2, fino=True), sp("ferita_selvaggia")],
  [{"el": {"fuoco": 2, "pianta": 3, "animale": 2}, "eff": [op("paura_per_distrutti", pezzi=INV, max=4), op("paura_per_distrutti", pezzi=INV, max=4)]}],
  it="La Natura Ferita si Rivolta contro gli Aggressori")
c("thickets_erupt_with_every_touch_of_breeze", "Thickets Erupt with Every Touch of Breeze", M, 3, "veloce", ["aria", "pianta"], 2, "interna",
  [op("danno", n=2), scelta([op("aggiungi", pezzo="selvaggio", n=3)], [op("rimuovi", pezzi=["flagello"], n=1)])],
  [{"el": {"pianta": 3}, "eff": [op("paura", n=1), op("danno", n=2)]}], da="luogo_sacro", it="Rovi che Esplodono a Ogni Soffio di Brezza")
c("transform_to_a_murderous_darkness", "Transform to a Murderous Darkness", M, 6, "lenta", ["luna", "fuoco", "aria", "acqua", "pianta"], None, "spirito",
  [sp("oscurita_assassina")], [{"el": {"luna": 3, "fuoco": 2, "aria": 2}, "eff": [sp("danno_adiacente", n=1), sp("danno_adiacente", n=1)]}],
  it="Trasformarsi in un'Oscurità Assassina")
c("trees_radiate_celestial_brilliance", "Trees Radiate Celestial Brilliance", M, 3, "veloce", ["sole", "luna", "pianta"], 1, "giungla_o_senza_flagello",
  [op("paura", n=3), op("difesa", n=6), sp("salta_costruzione")], [{"el": {"sole": 3, "luna": 2, "pianta": 2}, "eff": [sp("danno_per_sole")]}],
  it="Gli Alberi Irradiano uno Splendore Celeste")
c("unleash_a_torrent_of_the_self_s_own_essence", "Unleash a Torrent of the Self's Own Essence", M, 2, "veloce", ["sole", "luna", "fuoco", "acqua"], None, "io",
  [scelta([op("energia_io", n=4)], [sp("torrente")])], [{"el": {"sole": 2, "fuoco": 3}, "invece": True, "eff": [op("energia_io", n=4), sp("torrente")]}],
  it="Scatenare un Torrente della Propria Essenza")
c("utter_a_curse_of_dread_and_bone", "Utter a Curse of Dread and Bone", M, 4, "lenta", ["luna", "animale"], 1, "qualsiasi",
  [sp("maledizione"), op("paura", n=2), op("danno", n=1)], [{"el": {"luna": 3, "animale": 2}, "eff": [sp("maledizione"), sp("danno_adiacente", n=1)]}],
  da="luogo_sacro", it="Pronunciare una Maledizione di Terrore e Ossa")
c("vanish_softly_away_forgotten_by_all", "Vanish Softly Away, Forgotten by All", M, 3, "lenta", ["luna", "aria"], 2, "qualsiasi",
  [scelta([op("rimuovi", pezzi=INV, n=1), op("rimuovi", pezzi=["villaggio", "esploratore"], n=1)], [sp("rimuovi_danneggiati")])],
  [{"el": {"luna": 3, "aria": 3}, "eff": [sp("svanisci_ovunque")]}], it="Svanire Piano, Dimenticati da Tutti")
c("voice_of_command", "Voice of Command", M, 3, "veloce", ["sole", "aria"], 1, "dahan",
  [sp("voce_comando"), op("difesa", n=2)], [{"el": {"sole": 3, "aria": 2}, "prima": True, "eff": [op("raduna", pezzi=["esploratore", "villaggio", "dahan"], n=2, fino=True)]}],
  da="luogo_sacro", it="Voce di Comando")
c("walls_of_rock_and_thorn", "Walls of Rock and Thorn", M, 4, "veloce", ["sole", "terra", "pianta"], 2, ["montagna", "giungla"],
  [op("danno", n=2), op("difesa", n=8), op("aggiungi", pezzo="selvaggio", n=1), sp("isola")],
  [{"el": {"terra": 2, "pianta": 2}, "eff": [op("danno", n=2), op("difesa", n=2), op("aggiungi", pezzo="terre_aride", n=1)]}], da="luogo_sacro",
  it="Mura di Roccia e Spine")
c("weave_together_the_fabric_of_place", "Weave Together the Fabric of Place", M, 4, "veloce", ["sole", "luna", "aria", "acqua", "terra"], 1, "qualsiasi",
  [sp("intreccia_luoghi")], [{"el": {"aria": 4}, "eff": [sp("isola"), op("se_invasori", eff=[op("paura", n=2), op("rimuovi", pezzi=INV, n=2)])]}],
  da="luogo_sacro", it="Intrecciare il Tessuto dei Luoghi")
# ---------------------------------------------------------------- Paura
F = []
def f(id, nome, l1, l2, l3, it):
    F.append({"id": id, "nome_en": nome, "livelli": [l1, l2, l3], "immagine": "res://assets/carte/je/%s.jpg" % id, "_it": it})
f("beset_by_many_troubles", "Beset by Many Troubles",
  [op("difesa_terre", filtro="con_segnalini_je", n=3)], [op("difesa_terre", filtro="segnalini_je_o_vicini_3", n=5)], [op("difesa_per_segnalini", n=3)],
  "Assediati da Molti Guai")
f("dahan_reclaim_fishing_grounds", "Dahan Reclaim Fishing Grounds",
  [op("per_giocatore", filtro="costiera_con_dahan", eff=[op("danno", per="dahan", n=1)])],
  [op("per_giocatore", filtro="costiera", eff=[op("raduna", pezzi=["dahan"], n=1, fino=True), op("danno", per="dahan", n=1)])],
  [op("per_giocatore", filtro="costiera", eff=[op("raduna", pezzi=["dahan"], n=1, fino=True), op("danno", per="dahan", n=2)])],
  "I Dahan Riprendono le Zone di Pesca")
f("flee_from_dangerous_lands", "Flee from Dangerous Lands",
  [op("per_plancia", filtro="pericolo_je", eff=[op("spingi", pezzi=["villaggio", "esploratore"], n=1)])],
  [op("per_plancia", filtro="pericolo_je", eff=[op("rimuovi", pezzi=["villaggio", "esploratore"], n=1)])],
  [op("per_plancia", filtro="pericolo_je", eff=[op("rimuovi", pezzi=["citta", "villaggio", "esploratore"], n=1)])],
  "Fuggire dalle Terre Pericolose")
f("nerves_fray", "Nerves Fray",
  [op("per_giocatore", filtro="non_devasta", eff=[op("discordia", n=1)])],
  [op("per_giocatore", filtro="non_devasta", eff=[op("discordia", n=2)])],
  [op("per_giocatore", filtro="non_devasta", eff=[op("discordia", n=2), op("paura", n=1)])], "Nervi a Fior di Pelle")
f("sense_of_dread", "Sense of Dread",
  [op("per_plancia", filtro="devasta_inv", eff=[op("rimuovi", pezzi=["esploratore"], n=1)])],
  [op("per_plancia", filtro="devasta_inv", eff=[op("rimuovi", pezzi=["villaggio", "esploratore"], n=1)])],
  [op("per_plancia", filtro="devasta_inv", eff=[op("rimuovi", pezzi=INV, n=1)])], "Senso di Terrore")
f("theological_strife", "Theological Strife",
  [op("per_giocatore", filtro="con_presenza", eff=[op("discordia", n=1)])],
  [op("per_giocatore", filtro="con_presenza", eff=[op("discordia", n=1)]), op("energia_per_luogo_sacro_con_invasori")],
  [op("per_giocatore", filtro="con_presenza", eff=[op("discordia", n=1)]), op("discordia_infligge_ovunque")], "Contese Teologiche")
ital = {}
for x in P + F:
    ital[x["id"]] = {"titolo": x.pop("_it")}
p = os.path.join(R, "dati", "je.json")
d = json.load(open(p)) if os.path.exists(p) else {"spiriti": {}, "regole_speciali": {}}
d["poteri"] = P
d["paura"] = F
d.setdefault("italiano", {}).update(ital)
json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)
print(len(P), "poteri,", len(F), "paura")
