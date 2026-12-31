#!/usr/bin/env python3
"""Aspetti degli Spiriti (Jagged Earth e Nature Incarnate) -> dati/aspetti.json.

Ogni Aspetto descrive come cambia lo Spirito («mod») e il testo italiano della carta («carta»),
da cui tools/aspetti/carte_aspetti_it.py disegna la carta in italiano.
Le modifiche si applicano a una copia dei dati dello Spirito all'inizio della partita (Dati.applica_aspetti)."""
import json, math, os

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SPIRITI = {}
for f in ["spiriti_base.json", "bc.json", "ff.json", "je.json"]:
    SPIRITI.update(json.load(open(os.path.join(RADICE, "dati", f))).get("spiriti", {}))

ASPETTI = []


def op(nome, **k):
    d = {"op": nome}
    d.update(k)
    return d


def sp(id, **k):
    return op("speciale", id=id, **k)


def innato(nome, nome_en, vel, g, bers, livelli, da="presenza", **extra):
    d = {"nome": nome, "nome_en": nome_en, "velocita": vel, "gittata": g, "bersaglio": bers, "livelli": [], "da": da}
    if g is None:
        d.pop("da")
    for el, eff, _t in livelli:
        d["livelli"].append({"el": el, "eff": eff})
    d.update(extra)
    return d


def carta_innato(titolo, vel, gitt, bers, livelli):
    return {"tipo": "innato", "titolo": titolo, "velocita": vel, "gittata": gitt, "bersaglio": bers,
            "livelli": [[el, t] for el, _e, t in livelli]}


def aspetto(id, en, nome, spirito, esp, compl, immagini, mod, sostituisce="", prep="", blocchi=(), nota=""):
    assert spirito in SPIRITI, spirito
    ASPETTI.append({"id": id, "nome_en": en, "nome": nome, "spirito": spirito, "esp": esp, "complessita": compl,
                    "immagini": immagini, "mod": mod,
                    "carta": {"titolo": nome.upper(), "sostituisce": sostituisce, "prep": prep, "blocchi": list(blocchi)},
                    "nota": nota})


def regola(titolo, testo):
    return {"tipo": "regola", "titolo": titolo, "testo": testo}


def nome_innato(sid, i):
    return SPIRITI[sid]["innati"][i].get("nome", SPIRITI[sid]["innati"][i]["nome_en"])


EV = "{esp}/{vil}"

# ------------------------------------------------------------------ Il Fiume Scorre nella Luce del Sole
L = [({"sole": 2}, [sp("asp_sole_energia")], "Lo Spirito bersaglio guadagna Energia pari a 1 meno del numero più alto scoperto sulla tua traccia dell'Energia."),
     ({"sole": 3, "acqua": 1}, [sp("asp_sole_energia_io")], "Anche tu guadagni quella stessa Energia."),
     ({"sole": 4, "acqua": 2}, [sp("asp_sole_flagello")], "Lo Spirito bersaglio può rimuovere 1 {fla} da una delle sue terre.")]
aspetto("sunshine", "Sunshine", "Raggi di Sole", "river_surges_in_sunlight", "je", "+", ["sunshine"],
        {"carte_rimuovi": ["boon_of_vigor"], "energia_iniziale": 1,
         "innati_aggiungi": [innato("La Promessa della Luce del Sole", "Boon of Sunshine's Promise", "veloce", None, "altro_spirito", L)]},
        prep="Preparazione: rimetti nella scatola Dono del Vigore. Guadagna 1 Energia.",
        blocchi=[carta_innato("La Promessa della Luce del Sole", "veloce", "-", "ALTRO SPIRITO", L)])

aspetto("travel", "Travel", "Viaggio", "river_surges_in_sunlight", "je", "+", ["travel"],
        {"regole_meno": ["dominio_del_fiume"], "regole_piu": ["viaggio_fiume", "popolo_del_fiume"]},
        sostituisce="Sostituisce la Regola Speciale: Dominio del Fiume",
        blocchi=[regola("Viaggiare sul Dorso del Fiume", "Dopo la Crescita, scegli fino a 2 {dah} nelle tue terre. Sposta ciascuno in una qualsiasi terra collegata senza interruzioni dalla tua {pre}."),
                 regola("Il Popolo Cura il Fiume, il Fiume Cura il Popolo", "Le tue terre con 4 o più {dah} contano come Luoghi Sacri e hanno Difesa 1.")])

L = [({"sole": 1, "acqua": 1}, [sp("asp_rifugio", liv=1)], "Difesa E."),
     ({"sole": 1, "acqua": 2, "terra": 1}, [sp("asp_rifugio", liv=2)], "In una terra adiacente con la tua {pre}, Difesa E."),
     ({"sole": 1, "fuoco": 1}, [sp("asp_rifugio", liv=3)], "Nella terra bersaglio o in una adiacente con la tua {pre}, Raduna fino a E {dah}."),
     ({"sole": 1, "acqua": 1, "pianta": 2}, [sp("asp_rifugio", liv=4)], "Rimuovi Invasori per un totale di Salute fino a E.")]
aspetto("haven", "Haven", "Rifugio", "river_surges_in_sunlight", "ni", "+", ["haven"],
        {"innati_sostituisci": {"0": innato("Richiamo a un Rifugio Assolato", "Call to a Sunlit Haven", "veloce", 0, "qualsiasi", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("river_surges_in_sunlight", 0),
        blocchi=[{"tipo": "regola", "titolo": "", "testo": "E è il numero più alto scoperto sulla tua traccia dell'Energia."},
                 carta_innato("Richiamo a un Rifugio Assolato", "veloce", "0 da {pre}", "QUALSIASI", L)])

# ------------------------------------------------------------------ Fulmine Rapido
L = [({"fuoco": 3, "aria": 2}, [op("paura", n=2), op("discordia", n=1)], "2 {pau}. Aggiungi 1 {dis}."),
     ({"fuoco": 4, "aria": 3}, [op("paura", n=2), op("discordia", n=1)], "2 {pau}. Aggiungi 1 {dis}."),
     ({"fuoco": 5, "aria": 4, "luna": 1}, [op("paura", n=3), op("discordia", n=1)], "3 {pau}. Aggiungi 1 {dis}."),
     ({"fuoco": 5, "aria": 5, "luna": 2}, [op("paura", n=4), op("discordia", n=1)], "4 {pau}. Aggiungi 1 {dis}.")]
aspetto("pandemonium", "Pandemonium", "Pandemonio", "lightning_s_swift_strike", "je", "+", ["pandemonium"],
        {"innati_sostituisci": {"0": innato("Cieli Squarciati Incitano al Pandemonio", "Lightning-Torn Skies Incite Pandemonium", "lenta", 1, "invasori", L, effetto_visivo="fulmine")}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("lightning_s_swift_strike", 0),
        blocchi=[carta_innato("Cieli Squarciati Incitano al Pandemonio", "lenta", "1 da {pre}", "INVASORI", L)])

L = [({"aria": 1}, [sp("asp_vento", liv=1)], "In questo turno tu e lo Spirito bersaglio potete rendere Veloce uno dei vostri Poteri Lenti non Maggiori."),
     ({"aria": 3}, [sp("asp_vento", liv=2)], "Tu e lo Spirito bersaglio avete +1 Gittata con tutti i Poteri in questo turno."),
     ({"aria": 4, "acqua": 1}, [sp("asp_vento", liv=3)], "Tu e lo Spirito bersaglio potete Spingere fino a 2 {esp} da una delle vostre terre."),
     ({"aria": 5, "acqua": 2}, [op("ripeti")], "Ripeti questo Potere.")]
aspetto("wind", "Wind", "Vento", "lightning_s_swift_strike", "je", "+", ["wind"],
        {"regole_meno": ["fulmine_rapido"],
         "innati_aggiungi": [innato("Esaltazione del Vento di Tempesta", "Exaltation of the Storm-Wind", "veloce", None, "spirito", L)]},
        sostituisce="Sostituisce la Regola Speciale: La Rapidità del Fulmine",
        blocchi=[carta_innato("Esaltazione del Vento di Tempesta", "veloce", "-", "ALTRO SPIRITO", L)],
        nota="In solitario il Vento può bersagliare te stesso.")

aspetto("immense", "Immense", "Immensità", "lightning_s_swift_strike", "je", "+", ["immense"],
        {"regole_meno": ["fulmine_rapido"], "regole_piu": ["immenso"]},
        sostituisce="Sostituisce la Regola Speciale: La Rapidità del Fulmine",
        blocchi=[regola("Uno Spirito Immenso, Torreggiante e Lento",
                        "La tua traccia superiore della {pre} ti dà il doppio dell'Energia durante la fase degli Spiriti (i modificatori si contano dopo).\n"
                        "Giocare una carta Potere costa 2 Giocate invece di 1. Se a fine fase avanza una Giocata, guadagni 1 Elemento a tua scelta.\n"
                        "Per ogni Potere Maggiore che giochi, guadagni 2 Elementi diversi a tua scelta.")])

L = [({"sole": 2, "fuoco": 5, "aria": 3}, [sp("asp_scintilla_danno")], "Una volta in questo turno, dopo che lo Spirito bersaglio usa un Potere che bersaglia una terra, può fare 1 Danno a ogni Invasore in quella terra."),
     ({"fuoco": 2, "aria": 2}, [sp("asp_guadagna", tipo="minore")], "Lo Spirito bersaglio guadagna un Potere Minore."),
     ({"sole": 1, "fuoco": 3, "aria": 2}, [sp("asp_gioca_subito")], "Lo Spirito bersaglio può giocare una carta Potere pagandone il costo.")]
aspetto("sparking", "Sparking", "Scintille", "lightning_s_swift_strike", "ni", "+", ["sparking"],
        {"carte_sostituisci": {"raging_storm": "smite_the_land_with_fulmination"},
         "innati_sostituisci": {"0": innato("Dono del Cielo Scintillante", "Gift of the Sparking Sky", "veloce", None, "spirito", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("lightning_s_swift_strike", 0),
        prep="Preparazione: sostituisci Tempesta Furiosa con Colpire la Terra con la Folgore.",
        blocchi=[carta_innato("Dono del Cielo Scintillante", "veloce", "-", "QUALSIASI SPIRITO", L)])

# ------------------------------------------------------------------ Memoria Mutevole delle Ere
L = [({"aria": 1}, [sp("asp_mentore", liv=1)], "Metti una carta Potere della tua mano o dei tuoi scarti nella mano dello Spirito bersaglio."),
     ({"aria": 3, "terra": 2}, [sp("asp_gioca_subito")], "Lo Spirito bersaglio può giocare subito quella carta pagandone il costo."),
     ({"sole": 1, "aria": 4, "terra": 3}, [sp("asp_gioca_subito")], "Lo Spirito bersaglio può Ripetere quella carta una volta in questo turno pagandone il costo."),
     ({"aria": 1}, [sp("asp_mentore", liv=4)], "Prepara 1 segnalino Elemento uguale a un Elemento di quella carta e 1 a tua scelta.")]
aspetto("mentor", "Mentor", "Mentore", "shifting_memory_of_ages", "ni", "+", ["mentor"],
        {"regole_meno": ["lunghe_ere"], "regole_piu": ["mentore"],
         "innati_sostituisci": {"1": innato("Condividere Guida ed Esperienza", "Share Mentorship and Expertise", "veloce", None, "altro_spirito", L)}},
        sostituisce="Sostituisce la Regola Speciale: Lunghe Ere di Sapere e Oblio\ne il Potere Innato: " + nome_innato("shifting_memory_of_ages", 1),
        blocchi=[regola("Insegnamenti del Passato", "Quando guadagni carte Potere, peschi 2 carte in meno (minimo 2) e ne guadagni 1 in più (di solito: peschi 2 e le guadagni entrambe). Coi Poteri Maggiori dimentichi una sola carta."),
                 carta_innato("Condividere Guida ed Esperienza", "veloce", "-", "ALTRO SPIRITO", L)],
        nota="Il terzo livello si gioca come un'altra carta subito, pagandone il costo.")

aspetto("intensify", "Intensify", "Intensità", "shifting_memory_of_ages", "ni", "+", ["intensify"],
        {"regole_meno": ["intuizioni_del_mondo"], "regole_piu": ["intensifica"],
         "preparati_iniziali": {"luna": 2, "aria": 1, "terra": 1, "fuoco": 1}},
        sostituisce="Sostituisce la Regola Speciale: Intuizioni sulla Natura del Mondo",
        prep="Bonus: prepara 1 {luna} e 1 Elemento a scelta.",
        blocchi=[regola("Intensificare con la Comprensione",
                        "Puoi spendere segnalini Elemento per potenziare le tue Azioni (al massimo 1 per tipo per Azione):\n"
                        "{sole} +1 {ari} o +1 {sel}   {luna} Rimuovi/Sostituisci +1 pezzo   {acqua} Sposta +1 pezzo\n"
                        "{terra} Difesa +2   {fuoco} +1 Danno   {pianta} Aggiungi +2   {aria} Usa un Minore come Veloce   {animale} +1 {bes} o +1 {mal}\n"
                        "Tranne {aria}, ogni potenziamento vale per 1 sola terra.")],
        nota="Nel gioco i segnalini si spendono da soli: {fuoco} per il Danno, {terra} per la Difesa, {acqua} per Spingere o Radunare, {aria} per un Minore Lento.")

# ------------------------------------------------------------------ Ombre Tremolanti come Fiamme
OMBRE = "Sostituisce la Regola Speciale: Le Ombre dei Dahan"
aspetto("dark_fire", "Dark Fire", "Fuoco Oscuro", "shadows_flicker_like_flame", "ni", "+", ["dark_fire"],
        {"regole_meno": ["ombre_dei_dahan"], "regole_piu": ["fuoco_oscuro"], "carte_aggiungi": ["unquenchable_flames"],
         "elementi_permanenti": {"fuoco": 1}},
        sostituisce=OMBRE, prep="Preparazione: guadagna Fiamme Inestinguibili (Potere Minore). Bonus: 1 {fuoco} (o {luna}) sempre.",
        blocchi=[regola("Buio e Fuoco Sono Una Cosa Sola", "Puoi contare ogni {luna} come {fuoco} e viceversa (lo scegli a ogni Azione). Puoi scartare o Dimenticare Poteri che danno {luna} per pagare {fuoco}, e viceversa."),
                 regola("Ombre Spaventose Sfuggono alla Distruzione", "La prima volta che un'Azione distruggerebbe la tua {pre}, puoi invece Spingere 1 di quelle {pre}.")])

L = [({"aria": 2}, [sp("asp_presagio", liv=1)], "Gli altri tuoi Poteri possono ignorare la Gittata quando bersagliano questa terra."),
     ({"luna": 1}, [sp("asp_presagio", liv=2)], "Dopo che un'Azione genera {pau} qui (anche distruggendo {vil}/{cit}): Spingi fino a 1 {esp}/{vil} ogni 2 {pau}."),
     ({"fuoco": 2}, [op("paura", n=1)], "1 {pau}."),
     ({"luna": 2, "aria": 4}, [op("paura", n=2)], "2 {pau}.")]
aspetto("foreboding", "Foreboding", "Presagio", "shadows_flicker_like_flame", "je", "+", ["foreboding"],
        {"regole_meno": ["ombre_dei_dahan"],
         "innati_aggiungi": [innato("Allungare le Spire del Terrore Presago", "Stretch Out Coils of Foreboding Dread", "veloce", 2, "qualsiasi", L)]},
        sostituisce=OMBRE, blocchi=[carta_innato("Allungare le Spire del Terrore Presago", "veloce", "2 da {pre}", "QUALSIASI", L)])

aspetto("madness", "Madness", "Follia", "shadows_flicker_like_flame", "je", "+", ["madness"],
        {"regole_meno": ["ombre_dei_dahan"], "regole_piu": ["follia"]},
        sostituisce=OMBRE,
        blocchi=[regola("Le Ombre Gettano una Sottile Follia", "Quando aggiungi {pre} durante la Crescita, puoi aggiungere anche 1 {dis} in quella terra."),
                 regola("Uno Sguardo nel Vuoto delle Ombre", "Quando la tua {pre} viene distrutta, se ci sono Invasori: 1 {pau} per ogni {pre} distrutta lì.")])

aspetto("amorphous", "Amorphous", "Amorfo", "shadows_flicker_like_flame", "je", "+", ["amorphous"],
        {"regole_meno": ["ombre_dei_dahan"], "regole_piu": ["amorfo"]},
        sostituisce=OMBRE,
        blocchi=[regola("Le Ombre Partecipano dello Spazio Amorfo", "Durante ogni fase dei Poteri Veloci e dei Poteri Lenti puoi spostare 1 tua {pre} in una terra adiacente, o in una terra con {dah} ovunque sull'isola.")])

aspetto("reach", "Reach", "Portata", "shadows_flicker_like_flame", "je", "-", ["reach"],
        {"regole_meno": ["ombre_dei_dahan"], "regole_piu": ["portata"]},
        sostituisce=OMBRE,
        blocchi=[regola("Raggiungere Attraverso la Distanza Effimera", "Una volta per turno puoi ignorare la Gittata: durante la Crescita o per un Potere, qualunque cosa abbia una freccia di Gittata o la parola «Gittata». Vale per una sola tua Azione.")])

# ------------------------------------------------------------------ Forza Vitale della Terra
VITA = "Sostituisce la Regola Speciale: La Vitalità della Terra"
L = [({"acqua": 1, "pianta": 1}, [op("raduna", pezzi=["dahan"], n=1, fino=True)], "Raduna fino a 1 {dah}."),
     ({"acqua": 1, "pianta": 2}, [op("aggiungi", pezzo="vitalita", n=1)], "Aggiungi 1 Vitalità."),
     ({"acqua": 1, "terra": 1, "pianta": 2}, [sp("asp_dahan_salute"), op("se_almeno", pezzi=["dahan"], n=2, eff=[op("aggiungi", pezzo="dahan", n=1)])],
      "Ogni {dah} ha +2 Salute finché è nella terra bersaglio. Se la terra ha almeno 2 {dah}, aggiungi 1 {dah}.")]
aspetto("nourishing", "Nourishing", "Nutrimento", "vital_strength_of_the_earth", "ni", "+", ["nourishing"],
        {"regole_meno": ["vitalita_della_terra"], "regole_piu": ["nutrimento"],
         "carte_sostituisci": {"a_year_of_perfect_stillness": "voracious_growth"},
         "innati_aggiungi": [innato("Infondere Vitalità Nutriente", "Imbue with Nourishing Vitality", "veloce", 1, "senza_flagello", L)]},
        sostituisce=VITA, prep="Preparazione: sostituisci Un Anno di Perfetta Quiete con Crescita Vorace (Potere Minore).",
        blocchi=[regola("Fiorire con la Forza della Natura", "Dopo aver guadagnato un Potere Maggiore, guadagna un Potere Minore."),
                 carta_innato("Infondere Vitalità Nutriente", "veloce", "1 da {pre}", "SENZA {fla}", L)])

L = [({"pianta": 1}, [sp("asp_potenza_giocata")], "Puoi giocare un'altra carta Potere pagando 1 Energia più il suo costo (i suoi Elementi valgono per le soglie successive di questo Potere)."),
     ({"sole": 1, "terra": 2}, [sp("asp_danno_turno")], "Fai +1 Danno con ogni Potere che infligge Danni in questo turno."),
     ({"pianta": 2, "terra": 3}, [sp("asp_danno_turno")], "Fai +1 Danno con ogni Potere che infligge Danni in questo turno."),
     ({"sole": 1, "pianta": 3}, [op("carta_potere", tipo="minore")], "Guadagna una carta Potere.")]
aspetto("might", "Might", "Possanza", "vital_strength_of_the_earth", "je", "+", ["might"],
        {"regole_meno": ["vitalita_della_terra"],
         "innati_aggiungi": [innato("La Terra si Muove con Vigore e Potenza", "Earth Moves with Vigor and Might", "veloce", None, "io", L)]},
        sostituisce=VITA, blocchi=[carta_innato("La Terra si Muove con Vigore e Potenza", "veloce", "-", "TE STESSO", L)])

aspetto("resilience", "Resilience", "Resilienza", "vital_strength_of_the_earth", "je", "=", ["resilience"],
        {"regole_meno": ["vitalita_della_terra"], "regole_piu": ["resilienza"]},
        sostituisce=VITA,
        blocchi=[regola("Ancorare la Resilienza della Terra", "Nelle terre col tuo Luogo Sacro servono 8 Danni in più per aggiungere {fla} alla terra. (Di solito, 10 Danni aggiungono {fla}. Non protegge affatto i {dah}: i Danni a loro restano gli stessi.)")])

# ------------------------------------------------------------------ Voce del Tuono
L = [({"sole": 1, "fuoco": 2}, [op("se_almeno", pezzi=["villaggio", "citta"], n=1, eff=[op("paura", n=1)]), op("danno", n=1)], "1 {pau} se ci sono {vil}/{cit}. 1 Danno."),
     ({"sole": 3, "fuoco": 3}, [op("danno", n=1, per="dahan")], "1 Danno per {dah}.")]
aspetto("warrior", "Warrior", "Guerriero", "thunderspeaker", "ni", "+", ["warrior"],
        {"regole_piu": ["guerriero"], "carte_sostituisci": {"manifestation_of_power_and_glory": "call_to_bloodshed"},
         "prep_modifica": {"1": {"presenze": 0, "segnalino": "incarna", "dahan": 1}},
         "innati_sostituisci": {"1": innato("Guidare i Guerrieri in Battaglia", "Lead the Warriors to Battle", "lenta", 99, "incarna_dahan", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("thunderspeaker", 1),
        prep="Preparazione: sostituisci 1 tua {pre} con la tua Incarna e 1 {dah}. Sostituisci Manifestazione di Potere e Gloria con Chiamata al Sangue (Potere Minore).",
        blocchi=[regola("La Banda di Razziatori dello Spirito Guerriero", "Quando le tue Azioni spostano {dah} e questi portano con sé l'Incarna, puoi fare 1 Danno dove arriva l'Incarna (al massimo 1 Danno per Azione)."),
                 carta_innato("Guidare i Guerrieri in Battaglia", "lenta", "-", "INCARNA + {dah}", L)])

aspetto("tactician", "Tactician", "Stratega", "thunderspeaker", "ni", "=", ["tactician"],
        {"crescita_sostituisci": {"2": [op("carta_potere"), op("presenza", g=0), op("energia", n=1), op("elementi_uno", el=["sole", "fuoco"])]}},
        sostituisce="Sostituisce l'opzione di Crescita più a destra",
        blocchi=[regola("Stratega Adattabile", "La tua terza opzione di Crescita diventa: guadagna una carta Potere, aggiungi una {pre} a Gittata 0, guadagna 1 Energia, guadagna {sole} oppure {fuoco}.")])

# ------------------------------------------------------------------ Fame dell'Oceano
L1 = [({"acqua": 2}, [sp("asp_abissi_danno")], "1 Danno per Abisso, solo a {vil}/{cit}."),
      ({"acqua": 4, "terra": 2}, [sp("asp_abissi_inghiotti")], "Se ci sono almeno 3 Abissi e nessun {vil}/{cit}: Annega tutti gli {esp}/{dah}, Spingi tutti gli Abissi tranne 2. La terra diventa per sempre parte dell'Oceano della sua plancia."),
      ({"luna": 2, "acqua": 3}, [op("ripeti")], "Ripeti questo Potere nella terra bersaglio o in una terra con la tua {pre}.")]
L2 = [({"acqua": 2}, [op("aggiungi", pezzo="abisso", n=1)], "Aggiungi 1 Abisso."),
      ({"acqua": 3}, [sp("asp_abisso_altrove")], "Aggiungi 1 Abisso in un'altra terra Costiera (su qualsiasi plancia)."),
      ({"luna": 3, "acqua": 4, "terra": 3}, [sp("asp_abisso_altrove")], "Aggiungi 1 Abisso in una terza terra Costiera (su qualsiasi plancia).")]
aspetto("deeps", "Deeps", "Abissi", "ocean_s_hungry_grasp", "ni", "+", ["deeps_1", "deeps"],
        {"innati_sostituisci": {
            "0": innato("Reclamate dagli Abissi", "Reclaimed by the Deeps", "lenta", 1, "abisso", L1, effetto_visivo="inondazione"),
            "1": innato("L'Acqua Divora le Radici della Terra", "Water Eats Away the Deep Roots of Earth", "lenta", 1, "costiera", L2, effetto_visivo="inondazione")}},
        sostituisce="Sostituisce i Poteri Innati: " + nome_innato("ocean_s_hungry_grasp", 0) + " e " + nome_innato("ocean_s_hungry_grasp", 1),
        blocchi=[carta_innato("L'Acqua Divora le Radici della Terra", "lenta", "1 da {pre}", "COSTIERA", L2),
                 carta_innato("Reclamate dagli Abissi", "lenta", "1 da {pre}", "CON ABISSI", L1)])

# ------------------------------------------------------------------ Portatore di Sogni e Incubi
aspetto("violence", "Violence", "Violenza", "bringer_of_dreams_and_nightmares", "ni", "+", ["violence"],
        {"innati_rimuovi": [0], "regole_piu": ["violenza"], "energia_iniziale": 1,
         "carte_sostituisci": {"dreams_of_the_dahan": "bats_scout_for_raids_by_darkness"}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("bringer_of_dreams_and_nightmares", 0),
        prep="Preparazione: guadagna 1 Energia. Sostituisci Sogni dei Dahan con Pipistrelli in Ricognizione per Razzie nel Buio (Potere Minore).",
        blocchi=[regola("Incubi di Violenza e Morte",
                        "Le Giocate della tua traccia inferiore della {pre} valgono il doppio durante la fase degli Spiriti. Le Giocate in più servono solo per carte con istruzioni di Danno o Distruzione.\n"
                        "Quando Sognare Mille Morti genera {pau}, genera +1 {pau} per ogni {esp}/{vil} coinvolto (quindi 1/3/5 {pau} per {esp}/{vil}/{cit}).")])

L = [({"luna": 2, "aria": 1}, [sp("asp_meno_danno")], "Ogni Invasore/{dah} fa -1 Danno finché è nella terra bersaglio."),
     ({"luna": 2, "animale": 2}, [op("raduna", pezzi=["esploratore", "villaggio"], n=1, fino=True)], "Raduna fino a 1 " + EV + "."),
     ({"luna": 3, "aria": 2, "animale": 1}, [sp("asp_meno_danno")], "Ogni Invasore/{dah} fa -1 Danno finché è nella terra bersaglio."),
     ({"luna": 4, "aria": 3, "animale": 2}, [op("raduna", pezzi=["esploratore", "villaggio"], n=4, fino=True)], "Raduna fino a 4 " + EV + ".")]
aspetto("enticing", "Enticing", "Seduzione", "bringer_of_dreams_and_nightmares", "ni", "=", ["enticing"],
        {"innati_sostituisci": {"1": innato("Sogni Seducenti e Cullanti", "Enticing and Lulling Dreams", "veloce", 1, "qualsiasi", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("bringer_of_dreams_and_nightmares", 1),
        blocchi=[carta_innato("Sogni Seducenti e Cullanti", "veloce", "1 da {pre}", "QUALSIASI", L)])

# ------------------------------------------------------------------ Il Dilagare del Verde
L = [({"sole": 1, "pianta": 2}, [op("aggiungi", pezzo="selvaggio", n=1)], "Aggiungi 1 {sel}."),
     ({"sole": 2, "pianta": 3}, [op("spingi", pezzi=["esploratore"], n=1)], "Spingi 1 {esp}."),
     ({"sole": 2, "pianta": 4}, [sp("isola")], "Isola la terra bersaglio."),
     ({"sole": 3, "pianta": 5}, [op("declassa", pezzi=["citta"], n=1), op("aggiungi", pezzo="selvaggio", n=1)], "Declassa 1 {cit}. Aggiungi 1 {sel}.")]
aspetto("tangles", "Tangles", "Grovigli", "a_spread_of_rampant_green", "ni", "+", ["tangles"],
        {"carte_sostituisci": {"gift_of_proliferation": "belligerent_and_aggressive_crops"},
         "innati_sostituisci": {"0": innato("Grovigli Impenetrabili di Verde", "Impenetrable Tangles of Greenery", "veloce", 0, "qualsiasi", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("a_spread_of_rampant_green", 0),
        prep="Preparazione: sostituisci Dono della Proliferazione con Raccolti Bellicosi e Aggressivi.",
        blocchi=[carta_innato("Grovigli Impenetrabili di Verde", "veloce", "0 da {pre}", "QUALSIASI", L)])

L = [({"acqua": 2, "pianta": 3}, [], "Questo Potere può bersagliare qualsiasi terreno."),
     ({"acqua": 1, "pianta": 3}, [op("aggiungi", pezzo="ricrescita", n=1)], "Aggiungi 1 Ricrescita."),
     ({"acqua": 2, "pianta": 4}, [op("aggiungi", pezzo="ricrescita", n=1)], "Aggiungi 1 Ricrescita."),
     ({"acqua": 3, "pianta": 5}, [sp("asp_ricrescita_adiacente")], "Aggiungi 1 Ricrescita in una terra adiacente.")]
aspetto("regrowth", "Regrowth", "Ricrescita", "a_spread_of_rampant_green", "ni", "+", ["regrowth"],
        {"regole_meno": ["rigenerazione"], "regole_piu": ["ricrescita"],
         "innati_sostituisci": {"1": innato("Ricrescita Incredibile", "Unbelievable Regrowth", "lenta", 1, ["giungla", "palude"], L,
                                            bersaglio_soglia={"el": {"acqua": 2, "pianta": 3}, "bersaglio": "qualsiasi"})}},
        sostituisce="Sostituisce la Regola Speciale: Rigenerazione Costante\ne il Potere Innato: " + nome_innato("a_spread_of_rampant_green", 1),
        prep="Preparazione: prendi 13 segnalini Ricrescita.",
        blocchi=[carta_innato("Ricrescita Incredibile", "lenta", "1 da {pre}", "GIUNGLA O PALUDE", L)],
        nota="I segnalini Ricrescita contano come tua Presenza per la Gittata; a ogni Tempo che Passa, ognuno diventa una tua Presenza distrutta, se ne hai.")

# ------------------------------------------------------------------ Custode delle Terre Proibite
k_en = SPIRITI["keeper_of_the_forbidden_wilds"]["energia"]
k_meta = [math.ceil(x / 2) if isinstance(x, int) else x for x in k_en]
aspetto("spreading_hostility", "Spreading Hostility", "Ostilità Dilagante", "keeper_of_the_forbidden_wilds", "ni", "+", ["spreading_hostility"],
        {"regole_piu": ["ostilita"], "energia_iniziale": 1, "energia": k_meta,
         "crescita_sostituisci": {"3": [op("elementi_uno", el=["fuoco"]), op("muovi_presenza", g=1), op("muovi_presenza", g=1), op("danno_crescita", g=0, n=1)]}},
        sostituisce="Sostituisce l'opzione di Crescita più a destra; abbassa l'Energia per turno",
        prep="Preparazione: guadagna 1 Energia.",
        blocchi=[regola("Terre Ostili all'Umanità", "I tuoi {sel} possono contare anche come {ari} (lo scegli a ogni Azione)."),
                 regola("I Semi dell'Insegnamento Germogliano", "I numeri di Energia sulla tua traccia superiore della {pre} sono dimezzati (per eccesso)."),
                 regola("Inimicizia Implacabile e Dilagante", "La tua quarta opzione di Crescita diventa: guadagna {fuoco}, sposta una {pre} di 1, sposta una {pre} di 1, 1 Danno a Gittata 0. (Questa opzione non costa Energia.)")])

# ------------------------------------------------------------------ Zanne Affilate dietro le Foglie
L_rh = json.loads(json.dumps(SPIRITI["sharp_fangs_behind_the_leaves"]["innati"][0]))
L_rh["bersaglio"] = "qualsiasi"
aspetto("unconstrained", "Unconstrained", "Senza Freni", "sharp_fangs_behind_the_leaves", "ni", "-", ["unconstrained"],
        {"regole_meno": ["richiamo_dei_predatori"], "regole_piu": ["predatori_liberi"],
         "prep_modifica": {"0": {"segnalino": ""}},
         "innati_sostituisci": {"0": L_rh}},
        sostituisce="Sostituisce la Regola Speciale: Richiamare i Predatori",
        prep="Preparazione: non aggiungere una {bes} durante la preparazione dello Spirito.",
        blocchi=[regola("Liberi dalle Terre Devastate", "Caccia nel Territorio (il tuo Potere Innato di sinistra) può bersagliare terre con {fla}."),
                 regola("I Predatori si Destano", "A ogni fase degli Spiriti, prepara 1 segnalino {animale} (tienilo accanto alla plancia) oppure aggiungi quanti segnalini {animale} preparati vuoi, come {bes}, in una delle tue terre.")])

L = [({"pianta": 1, "animale": 2}, [sp("asp_accerchia", liv=1)], "Puoi Radunare 1 {bes} nella terra bersaglio o in una adiacente. Se lo fai, 1 Danno in quella terra."),
     ({"luna": 1, "animale": 3}, [sp("asp_accerchia", liv=2)], "Se ci sono almeno 2 {bes} entro Gittata 1 dalla terra bersaglio, 1 Danno."),
     ({"luna": 1, "pianta": 2, "animale": 4}, [sp("asp_accerchia", liv=3)], "Per ogni terra adiacente con {bes}, 1 Danno.")]
aspetto("encircle", "Encircle", "Accerchiamento", "sharp_fangs_behind_the_leaves", "ni", "=", ["encircle"],
        {"regole_meno": ["alleato_delle_bestie"], "regole_piu": ["caccia_branco"],
         "innati_sostituisci": {"0": innato("Accerchiare la Preda Ignara", "Encircle the Unsuspecting Prey", "lenta", 1, "qualsiasi", L)}},
        sostituisce="Sostituisce la Regola Speciale: Alleato delle Bestie\ne il Potere Innato: " + nome_innato("sharp_fangs_behind_the_leaves", 0),
        blocchi=[regola("Caccia in Branco", "I tuoi Poteri hanno +1 Gittata per bersagliare terre con {bes}."),
                 carta_innato("Accerchiare la Preda Ignara", "lenta", "1 da {pre}", "QUALSIASI", L)])

# ------------------------------------------------------------------ Cuore dell'Incendio
L = [({"fuoco": 4, "pianta": 1}, [sp("asp_trasforma", liv=1)], "Lo Spirito bersaglio può Dimenticare una carta Potere per guadagnare una carta Potere e 1 Elemento qualsiasi. Tu puoi fare lo stesso."),
     ({"fuoco": 3, "terra": 1, "pianta": 2}, [sp("asp_trasforma", liv=2)], "Lo Spirito bersaglio può pagare 1 Energia per Sostituire 1 {fla} con 1 {sel} in una sua terra. Tu puoi fare lo stesso."),
     ({"sole": 1, "fuoco": 3, "animale": 1}, [sp("asp_trasforma", liv=3)], "Lo Spirito bersaglio può Sostituire 1 {esp} con 1 {bes} in una sua terra. Tu puoi fare lo stesso.")]
aspetto("transforming", "Transforming", "Trasformazione", "heart_of_the_wildfire", "ni", "+", ["transforming"],
        {"regole_piu": ["trasformare"],
         "innati_sostituisci": {"1": innato("Esaltazione della Fiamma Trasformante", "Exaltation of the Transforming Flame", "lenta", None, "altro_spirito", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("heart_of_the_wildfire", 1),
        blocchi=[regola("Trasformare Invece di Consumare",
                        "Quando le tue Azioni distruggerebbero una {cit} (anche coi Danni), invece: 2 {pau}, sostituisci quella {cit} con 1 {vil} e 1 {esp} e Spingili entrambi.\n"
                        "Quando distruggerebbero un {vil}, invece: 1 {pau}, sostituiscilo con 2 {esp} e Spingili entrambi."),
                 carta_innato("Esaltazione della Fiamma Trasformante", "lenta", "-", "ALTRO SPIRITO", L)])

# ------------------------------------------------------------------ Serpente che Dorme sotto l'Isola
L = [({"acqua": 2, "terra": 1}, [sp("asp_fulcro", liv=1)], "Dopo che uno Spirito usa una carta Potere che bersaglia una terra, può Ripeterla nella terra dell'Incarna pagandone il costo (al massimo 1 carta per turno)."),
     ({"luna": 2, "terra": 2, "pianta": 1}, [sp("asp_fulcro", liv=2)], "Aggiungi 1 Vitalità nella terra dell'Incarna.")]
aspetto("locus", "Locus", "Fulcro", "serpent_slumbering_beneath_the_island", "ni", "+", ["locus_1", "locus"],
        {"regole_piu": ["fulcro"], "carte_sostituisci": {"elemental_aegis": "pull_beneath_the_hungry_earth"},
         "prep_aggiungi": [{"numero": 5, "presenze": 0, "segnalino": "incarna"}],
         "innati_sostituisci": {"0": innato("La Forza dell'Isola che si Desta", "Strength of the Waking Island", "veloce", None, "io", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("serpent_slumbering_beneath_the_island", 0),
        prep="Preparazione: sostituisci Egida Elementale con Trascinare nella Terra Affamata (Potere Minore). Metti la tua Incarna nella terra 5 della tua plancia iniziale.",
        blocchi=[regola("Il Fulcro dello Sguardo del Serpente", "L'Incarna conta come tua Presenza per bersagliare, ma non per il limite del Sonno Profondo. Dopo aver scoperto lo spazio {terra} della traccia della {pre}, Potenzia l'Incarna."),
                 carta_innato("La Forza dell'Isola che si Desta", "veloce", "-", "TE STESSO", L)],
        nota="Le Presenze assorbite degli altri Spiriti non si usano: il Ripeti vale per le tue carte.")

# ------------------------------------------------------------------ Richiamo della Natura Profonda
L = [({"luna": 1}, [sp("asp_tana", liv=1)], "Ogni 3 {esp}/{dah}, Declassa un diverso {vil}/{cit}."),
     ({"luna": 3, "aria": 1}, [op("raduna", pezzi=["esploratore", "villaggio"], n=1), op("raduna", pezzi=["dahan"], n=1)], "Raduna 1 " + EV + " e 1 {dah}."),
     ({"luna": 4, "aria": 1}, [sp("asp_tana", liv=3)], "Una volta ogni 6 {esp}/{dah} presenti: Raduna un Invasore entro Gittata 2 di una terra verso la Tana.")]
aspetto("lair", "Lair", "Tana", "lure_of_the_deep_wilderness", "ni", "+", ["lair"],
        {"regole_meno": ["incanta_esploratori"], "regole_piu": ["tana"],
         "prep_aggiungi": [{"numero": 7, "presenze": 0, "segnalino": "incarna"}],
         "innati_sostituisci": {"0": innato("La Società si Dissolve nel Cuore che Chiama", "Society Dissolves at the Beckoning Heart", "veloce", 99, "incarna", L)}},
        sostituisce="Sostituisce il Potere Innato: " + nome_innato("lure_of_the_deep_wilderness", 0) + "\ne la Regola Speciale: Incantare gli Esploratori Stranieri",
        prep="Preparazione: metti la tua Incarna in una terra interna della tua plancia iniziale.",
        blocchi=[regola("Un'Unica Tana Seducente", "Invasori, {dah}, {bes} e {pre} (di qualsiasi Spirito) nella terra della Tana non possono muoversi.\n6 {esp} e 3 {dah} nella Tana non partecipano alla Devastazione (non fanno e non subiscono Danni)."),
                 carta_innato("La Società si Dissolve nel Cuore che Chiama", "veloce", "-", "TANA", L)],
        nota="La Tana resta dove la metti; le 3 Presenze tolte dalla scatola non si usano.")

# ------------------------------------------------------------------ Sudario di Nebbia Silenziosa
aspetto("stranded", "Stranded", "Smarriti", "shroud_of_silent_mist", "ni", "-", ["stranded"],
        {"regole_meno": ["nebbie_mobili"], "regole_piu": ["nebbie_alla_deriva"]},
        sostituisce="Sostituisce la Regola Speciale: Le Nebbie si Spostano e Fluiscono",
        blocchi=[regola("Nebbie alla Deriva", "Fino a due volte nella fase dei Poteri Veloci e fino a due volte in quella dei Poteri Lenti, Spingi 1 tua {pre}."),
                 regola("Smarriti nella Nebbia Mutevole", "Una volta in ogni fase dei Poteri Veloci, Isola una delle tue terre.")])

# ------------------------------------------------------------------ Poteri unici degli Aspetti
POTERI = [
    {"id": "smite_the_land_with_fulmination", "nome_en": "Smite the Land with Fulmination", "tipo": "unica", "costo": 2, "velocita": "lenta",
     "elementi": ["sole", "fuoco", "aria"], "gittata": 1, "da": "presenza", "bersaglio": "qualsiasi",
     "effetti": [op("danno", n=1), op("aggiungi", pezzo="terre_aride", n=1)], "soglie": [], "effetto_visivo": "fulmine",
     "immagine": "res://assets/carte/aspetti/smite_the_land_with_fulmination.jpg"},
    {"id": "belligerent_and_aggressive_crops", "nome_en": "Belligerent and Aggressive Crops", "tipo": "unica", "costo": 1, "velocita": "lenta",
     "elementi": ["sole", "fuoco", "pianta"], "gittata": 2, "da": "luogo_sacro", "bersaglio": "edifici",
     "effetti": [op("aggiungi", pezzo="selvaggio", n=1), op("danno", n=1, pezzi=["villaggio", "citta"]),
                 sp("asp_raccolti")], "soglie": [],
     "immagine": "res://assets/carte/aspetti/belligerent_and_aggressive_crops.jpg"},
]
ITALIANO = {"smite_the_land_with_fulmination": {"titolo": "Colpire la Terra con la Folgore"},
            "belligerent_and_aggressive_crops": {"titolo": "Raccolti Bellicosi e Aggressivi"}}
TESTI_CARTE = {"smite_the_land_with_fulmination": {"testo": "1 Danno.\nAggiungi 1 {ari}."},
               "belligerent_and_aggressive_crops": {"testo": "Aggiungi 1 {sel}.\n1 Danno, solo a {vil}/{cit}.\nSe ci sono {sel} adiacenti: 1 {pau}. 1 Danno, solo a {vil}/{cit}."}}

out = {"nota": "Generato da tools/aspetti/genera_aspetti.py", "aspetti": {a["id"]: a for a in ASPETTI},
       "poteri": POTERI, "italiano": ITALIANO, "testi_carte": TESTI_CARTE}
json.dump(out, open(os.path.join(RADICE, "dati", "aspetti.json"), "w"), ensure_ascii=False, indent=1)
print(len(ASPETTI), "aspetti")
