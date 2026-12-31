#!/usr/bin/env python3
"""Schede in italiano di Avversari e Scenari del gioco base, nello stile delle originali.

Testo riscritto in italiano con le icone dei pezzi ({vil}, {cit}, {esp}, {dah}, {fla}, {pre}, {pau})
e **grassetto**. Bandiere e sfondo di pergamena presi dalle schede originali del modulo TTS.
Uso: python3 tools/schede_it.py  ->  assets/schede_it/<id>.jpg
"""
import os, re
from PIL import Image, ImageDraw, ImageFont, ImageFilter

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FT = os.path.join(R, "tools/font_carte")
FONT_T = os.path.join(FT, "Oswald.ttf")
FONT_R = os.path.join(R, "assets/font/Philosopher-Regular.ttf")
FONT_B = os.path.join(R, "assets/font/Philosopher-Bold.ttf")
FONT_I = os.path.join(FT, "Philosopher-Italic.ttf")
ICONE = os.path.join(R, "tools/icone_carte")
OUT = os.path.join(R, "assets/schede_it")
W, H = 1600, 1060
INCHIOSTRO = (43, 30, 18)
MARRONE = (110, 62, 28)

AVVERSARI = {
    "prussia": {
        "titolo": "Il Regno di Brandeburgo-Prussia", "orig": "prussia",
        "perdita": "Nessuna.",
        "escalation": "**Corsa alla terra:** (prima di Esplorare) su ogni plancia con {vil}/{cit}, aggiungi 1 {vil} in una terra senza {vil}.",
        "livelli": [
            ("1", "2", "9 (3/3/3)", "**Partenza rapida:** nella preparazione, su ogni plancia aggiungi 1 {vil} nella terra 3."),
            ("2", "4", "9 (3/3/3)", "**Ondata di coloni:** nel mazzo Invasori metti 1 carta di fase III fra la fase I e la fase II. (Mazzo: 111-3-2222-3333)"),
            ("3", "6", "10 (3/4/3)", "**Efficienza:** togli un'altra carta di fase I. (Mazzo: 11-3-2222-3333)"),
            ("4", "7", "11 (4/4/3)", "**Tabella di marcia aggressiva:** togli un'altra carta di fase II. (Mazzo: 11-3-222-3333)"),
            ("5", "9", "11 (4/4/3)", "**Efficienza spietata:** togli un'altra carta di fase I. (Mazzo: 1-3-222-3333)"),
            ("6", "10", "12 (4/4/4)", "**Efficienza terrificante:** togli tutte le carte di fase I. (Mazzo: 3-222-3333)"),
        ],
    },
    "inghilterra": {
        "titolo": "Il Regno d'Inghilterra", "orig": "england",
        "perdita": "**Capitale fiera e potente:** se in una terra ci sono 7 o più {vil}/{cit}, vincono gli Invasori.",
        "escalation": "**Boom edilizio:** su ogni plancia con {vil}/{cit}, Costruisci nella terra con più {vil}/{cit}.",
        "livelli": [
            ("1", "3", "10 (3/4/3)", "**I servi a contratto si guadagnano la terra:** le Costruzioni valgono anche nelle terre senza Invasori adiacenti ad almeno 2 {vil}/{cit}."),
            ("2", "4", "11 (4/4/3)", "**Criminali e scontenti:** nella preparazione, su ogni plancia aggiungi 1 {cit} nella terra 1 e 1 {vil} nella terra 2."),
            ("3", "6", "13 (4/5/4)", "**Alta immigrazione (I):** un riquadro di Costruzione in più a sinistra della Devastazione: gli Invasori vi Costruiscono prima di Devastare. Le carte vi scivolano dalla Devastazione; il riquadro sparisce quando vi arriva una carta di fase II."),
            ("4", "7", "14 (4/5/5)", "**Alta immigrazione (completa):** il riquadro in più resta per tutta la partita."),
            ("5", "9", "14 (4/5/5)", "**Autonomia locale:** {vil}/{cit} hanno +1 Salute."),
            ("6", "11", "13 (4/5/4)", "**Risolutezza:** nella preparazione aggiungi 1 {pau} per giocatore alla riserva. In ogni fase Invasori in cui non risolvi carte Paura, la Costruzione dell'Alta immigrazione avviene due volte."),
        ],
    },
    "svezia": {
        "titolo": "Il Regno di Svezia", "orig": "sweden",
        "perdita": "Nessuna.",
        "escalation": "**Piegati dagli Invasori:** dopo l'Esplorazione, in ogni terra esplorata in cui gli Invasori sono almeno quanti i {dah}, sostituisci 1 {dah} con 1 {vil}.",
        "livelli": [
            ("1", "2", "9 (3/3/3)", "**Estrazione intensiva:** se in una Devastazione gli Invasori fanno almeno 6 Danni alla terra, aggiungi 1 {fla} in più (senza cascate e senza distruggere {pre})."),
            ("2", "3", "10 (3/4/3)", "**Pressione demografica in patria:** nella preparazione, su ogni plancia aggiungi 1 {cit} nella terra 4; se la terra 4 ha {fla}, spostalo nella terra 5."),
            ("3", "5", "10 (3/4/3)", "**Acciaio fine per attrezzi e armi:** {vil} infliggono 3 Danni, {cit} infliggono 5 Danni."),
            ("4", "6", "11 (3/4/4)", "**Appoggio reale:** dopo aver messo gli Invasori, scarta la prima carta Invasore; su ogni plancia aggiungi 1 {vil} nella terra di quel tipo con meno Invasori."),
            ("5", "7", "12 (4/4/4)", "**Corsa alle miniere:** quando una Devastazione aggiunge {fla} a una terra, aggiungi 1 {vil} in una terra adiacente senza {vil}/{cit}. Le cascate non lo fanno."),
            ("6", "8", "13 (4/4/5)", "**Avamposto minerario:** nella preparazione, su ogni plancia aggiungi 1 {vil} e 1 {fla} nella terra 8 (il {fla} viene dalla scatola, non dalla carta Flagello)."),
        ],
    },
}

AVVERSARI["francia"] = {
    "titolo": "Il Regno di Francia (colonia di piantagioni)", "orig": "france", "base": "2", "bandiera": (0.768, 0.025, 0.952, 0.2),
    "perdita": "**Piantagioni estese:** prima della preparazione rimetti nella scatola tutti i {vil} tranne 7 per giocatore. Gli Invasori vincono se non puoi piazzare un {vil}.",
    "escalation": "**Domanda di nuove colture:** dopo l'Esplorazione, su ogni plancia scegli una terra del terreno mostrato: se ha {vil}/{cit} aggiungi 1 {fla}, altrimenti aggiungi 1 {vil}.",
    "livelli": [
        ("1", "3", "9 (3/3/3)", "**Esploratori di frontiera:** tranne che nella preparazione, quando gli Invasori Esplorano con successo una terra che non aveva {vil}/{cit}, aggiungi 1 {esp} lì."),
        ("2", "5", "10 (3/4/3)", "**Lavoro degli schiavi:** dopo che gli Invasori Costruiscono in una terra con 2 o più {esp}, sostituisci tutti gli {esp} tranne 1 con altrettanti {vil}. L'Evento «Rivolta degli schiavi» entra nel mazzo degli Eventi come terzo o quarto."),
        ("3", "7", "11 (4/4/3)", "**Piantagioni precoci:** nella preparazione, su ogni plancia aggiungi 1 {vil} nella terra col numero più alto senza {vil} e 1 {vil} nella terra 1."),
        ("4", "8", "12 (4/4/4)", "**Commercio triangolare:** ogni volta che gli Invasori Costruiscono una {cit} Costiera, aggiungi 1 {vil} nella terra adiacente con meno {vil}."),
        ("5", "9", "13 (4/5/4)", "**Ecosistema lento a guarire:** il {fla} tolto dalla plancia va sulla scheda della Francia invece che sulla carta Flagello. Appena ce ne sono 3 per giocatore, tornano tutti sulla carta Flagello."),
        ("6", "10", "14 (4/5/5)", "**Esploratori tenaci:** dopo l'Esplorazione normale, su ogni plancia aggiungi 1 {esp} in una terra che non ne ha. Le carte Paura non tolgono mai {esp}: al loro posto li Spingono."),
    ],
}

AVVERSARI["scozia"] = {
    "titolo": "Il Regno di Scozia", "orig": "scotland", "base": "1", "bandiera": (0.761, 0.043, 0.95, 0.22),
    "perdita": "**Porto commerciale:** se le terre Costiere con {cit} sono più del doppio delle plance, gli Invasori vincono.",
    "escalation": "**I porti si allargano:** (prima di Esplorare) sulla plancia con più {vil}/{cit} Costieri aggiungi 1 {vil} nelle N terre Costiere con meno {vil} (N = numero di giocatori).",
    "livelli": [
        ("1", "3", "10 (3/4/3)", "**Porto commerciale:** durante la partita, nelle terre Costiere le carte Esplorazione aggiungono 1 {vil} invece di 1 {esp}. La carta «Terre Costiere» lo fa al massimo in 2 terre per plancia."),
        ("2", "4", "11 (4/4/3)", "**Cogliere l'occasione:** nella preparazione aggiungi 1 {cit} nella terra 2. La carta «Terre Costiere» è la terza della fase II (mazzo 11-22-1-C2-33333)."),
        ("3", "6", "13 (4/5/4)", "**Mappare la costa:** nelle terre Costiere le carte Costruzione riguardano anche le terre senza Invasori, purché adiacenti a una {cit}."),
        ("4", "7", "14 (5/5/4)", "**Ambizioni di una piccola nazione:** nella preparazione l'ultima carta della fase I diventa l'ultima della fase III (mazzo 11-22-3-C2-3333)."),
        ("5", "8", "15 (5/6/4)", "**Scarichi e acque di sentina:** quando una Devastazione aggiunge {fla} in una terra Costiera, aggiungi 1 {fla} nell'Oceano della plancia (senza cascata)."),
        ("6", "10", "16 (6/6/4)", "**L'esportazione spinge la crescita:** dopo la Devastazione aggiungi 1 {vil} in ogni terra Interna della carta Devastazione che sia entro 1 da {vil}/{cit}."),
    ],
}

AVVERSARI["asburgo"] = {
    "titolo": "Monarchia Asburgica (colonia di allevatori)", "orig": "habsburg_livestock", "base": "2", "bandiera": (0.775, 0.04, 0.96, 0.22),
    "perdita": "**Danno irreparabile:** conta quanti {fla} lasciano la carta Flagello durante Devastazioni che fanno 8 o più Danni alla terra. Se diventano più dei giocatori, vincono gli Invasori.",
    "escalation": "**In cerca dei pascoli migliori:** dopo l'Esplorazione, su ogni plancia con 4 o meno {fla} aggiungi 1 {vil} in una terra senza {vil}/{fla}. Sulle plance con 2 o meno {fla}, fallo di nuovo.",
    "livelli": [
        ("1", "3", "10 (3/4/3)", "**Pastori migranti:** dopo la normale Costruzione, in ogni terra della carta Costruzione Raduna 1 {vil} da una terra che non è della carta Costruzione."),
        ("2", "5", "11 (4/5/2)", "**Più rurale che urbana:** nella preparazione, su ogni plancia aggiungi 1 {vil} nella terra 2 e 1 {vil} nella terra col numero più alto senza pezzi iniziali. Durante la partita, quando gli Invasori Costruirebbero 1 {cit} in una terra Interna, Costruiscono invece 2 {vil}."),
        ("3", "6", "12 (4/5/3)", "**Diffusione rapida:** togli un'altra carta di fase I dal mazzo Invasori. (Mazzo: 11-2222-33333)"),
        ("4", "8", "12 (4/5/3)", "**Le mandrie prosperano nelle terre verdi:** i {vil} nelle terre senza {fla} hanno +2 Salute."),
        ("5", "9", "13 (4/6/3)", "**Ondata di immigrazione:** quando esce la quinta carta Invasore, su ogni plancia aggiungi 1 {cit} in una terra Costiera senza {cit} e 1 {vil} nelle 3 terre Interne con meno {fla}."),
        ("6", "10", "14 (5/6/3)", "**Mandrie lontane:** le Devastazioni fanno 2 Danni in più (in tutto) se una terra adiacente ha {vil}. (Non fa Devastare le terre senza Invasori.)"),
    ],
}

AVVERSARI["russia"] = {
    "titolo": "Lo Zarato di Russia", "orig": "russia", "base": "1", "bandiera": (0.765, 0.04, 0.95, 0.22),
    "perdita": "**I cacciatori invadono l'isola:** metti su questa scheda le {bes} Distrutte dalle regole dell'Avversario. Se qui ci sono più {bes} che sull'isola, vincono gli Invasori.",
    "escalation": "**Braccare i predatori:** dopo l'Esplorazione, su ogni plancia aggiungi 2 {esp} (in tutto) fra le terre con {bes}. Se non puoi, aggiungili fra le terre con {bes} di un'altra plancia.",
    "livelli": [
        ("1", "3", "10 (3/3/4)", "**I cacciatori cercano pelli e corna:** nella preparazione, su ogni plancia aggiungi 1 {bes} e 1 {esp} nella terra col numero più alto senza {vil}/{cit}. Durante la partita gli {esp} fanno +1 Danno. Quando una Devastazione aggiunge {fla} a una terra, Distruggi 1 {bes} lì."),
        ("2", "4", "11 (4/3/4)", "**Il fiuto per il disastro imminente:** la prima volta che un'Azione Distruggerebbe {esp}, se possibile 1 di essi viene invece Spinto; 1 {pau} quando succede."),
        ("3", "6", "11 (4/4/3)", "**Rivalità fra cacciatori:** le carte Devastazione valgono anche per le terre con 3 o più {esp} (che comunque Devastano una volta sola)."),
        ("4", "7", "12 (4/4/4)", "**Sfruttamento accelerato:** nel mazzo Invasori metti 1 carta di fase III dopo ogni carta di fase II. (Mazzo: 111-2-3-2-3-2-3-2-33)"),
        ("5", "9", "13 (4/5/4)", "**Trincerarsi davanti alla paura:** quando ottieni la terza e la settima carta Paura, gli Invasori Costruiscono subito anche con una carta di fase II (alla terza) o di fase III (alla settima) non usata."),
        ("6", "11", "14 (5/5/4)", "**Pressione per un profitto veloce:** dopo la Devastazione, dal turno 2, su ogni plancia in cui non ha aggiunto {fla}: nella terra con più {esp} (almeno 1) aggiungi 1 {esp} e 1 {vil}."),
    ],
}

AVVERSARI["miniere"] = {
    "titolo": "La Spedizione Mineraria Asburgica", "orig": "habsburg_mining", "base": "2", "bandiera": (0.774, 0.047, 0.96, 0.223),
    "perdita": "**La terra spogliata:** alla fine della fase dei Poteri Veloci vincono gli Invasori se una terra ha almeno 8 fra Invasori e {fla} (in tutto).",
    "escalation": "**Gallerie minerarie:** dopo lo scorrimento delle carte Invasore, su ogni plancia si Esplora in 2 terre i cui terreni non sono delle carte Devastazione e Costruzione (senza bisogno di una fonte).",
    "livelli": [
        ("1", "3", "9 (3/3/3)", "**Avidità premiata:** quando il {fla} di una Devastazione farebbe una cascata, invece Migliora 1 {esp}/{vil} (prima del contrattacco dei {dah}). **Estrazione incessante:** le terre con 3 o più Invasori sono terre Miniera; lì la {mal} ferma le Devastazioni come se fossero Costruzioni, e nella Costruzione le carte fanno Devastare invece di Costruire."),
        ("2", "4", "10 (3/3/4)", "**Minatori da ogni dove:** nella preparazione aggiungi 1 {esp} in ogni terra senza {dah}. Su ogni plancia aggiungi 1 {mal} e 1 {cit} nella terra col numero più alto con un {vil} stampato."),
        ("3", "5", "11 (3/4/4)", "**Boom minerario (I):** dopo la Costruzione, su ogni plancia scegli una terra con {esp} e Migliora 1 {esp} lì."),
        ("4", "7", "12 (4/4/4)", "**Depositi di sale intatti:** via la carta «Terre Costiere» di fase II; la carta «Depositi di Sale» prende il posto della seconda carta di fase II. (Mazzo: 111-2S22-33333; l'Escalation ignora S.)"),
        ("5", "9", "13 (4/5/4)", "**Boom minerario (II):** invece del Boom (I), dopo la Costruzione su ogni plancia scegli una terra con {esp}: si Costruisce lì (normalmente anche se è una Miniera), poi Migliora 1 {esp}."),
        ("6", "10", "13 (4/5/4)", "**L'Impero ascendente:** nella preparazione e nell'Esplorazione, sulle plance con 3 o meno {fla}, aggiungi +1 {esp} in ogni terra esplorata (al massimo 2 terre per plancia per carta)."),
    ],
}

SCENARI = {
    "blitz": {
        "titolo": "Blitz", "difficolta": "0",
        "colonne": [
            [("p", "Adatto a tutti, soprattutto a chi preferisce giocare e risolvere subito invece di pianificare i Poteri Lenti."),
             ("h", "Cambi alle regole"),
             ("p", "Tutti i Poteri sono **Veloci**."),
             ("p", "I Poteri Veloci costano 1 Energia in meno. (Le carte che costano 0 e i Poteri Innati danno invece 1 Energia.)"),
             ("p", "Quando gli Invasori Esplorano, una volta per plancia aggiungono 1 {esp} in più.")],
            [("h", "Cambi alla preparazione"),
             ("p", "Metti 1 {fla} in più per plancia sulla carta Flagello."),
             ("p", "Alla fine della preparazione gli Invasori fanno un altro giro di azioni: Esplorano, poi Costruiscono ed Esplorano.")],
        ],
    },
    "cuore_isola": {
        "titolo": "Proteggere il cuore dell'isola", "difficolta": "0",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "**Condizione di sconfitta in più:** dopo il primo turno, c'è un {vil}/{cit} in una terra interna."),
             ("h", "Terre interne"),
             ("p", "Una per plancia: con 1-2 giocatori la terra 7; con 3-4 giocatori la terra di ogni plancia al centro dell'isola, dove le plance si toccano.")],
            [("h", "Cambi alla preparazione"),
             ("p", "Dopo tutta la preparazione:"),
             ("p", "- togli tutti gli {esp};"),
             ("p", "- in ogni terra interna aggiungi 1 {esp} e 1 {pre} del giocatore che parte su quella plancia;"),
             ("p", "- ogni Spirito comincia con 2 carte Potere in più: una dal mazzo dei Minori e una dal mazzo dei Maggiori.")],
        ],
    },
    "rituali": {
        "titolo": "Rituali del Terrore", "difficolta": "3",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "I livelli di Terrore non si ottengono con le {pau} ma con il Rituale del Terrore."),
             ("p", "Le carte Paura guadagnate non si risolvono nella fase Invasori."),
             ("p", "Nella fase dei Poteri Veloci o Lenti gli Spiriti possono celebrare il Rituale se c'è una terra con almeno 1 {pre} di ogni Spirito e almeno 3 {dah} per giocatore: spendono in tutto 3 Energia e distruggono in tutto 3 {pre} in quella terra.")],
            [("p", "Quando si celebra il Rituale:"),
             ("p", "- si sale al livello di Terrore successivo (al terzo Rituale è la vittoria);"),
             ("p", "- si risolvono tutte le carte Paura guadagnate, al nuovo livello;"),
             ("p", "- tutti i {dah} della terra vengono Spinti nelle terre adiacenti, il più possibile alla pari."),
             ("h", "Cambi alla preparazione"),
             ("p", "Tutte le carte Paura vanno nel mazzo, senza divisori. Se finiscono, non se ne guadagnano altre.")],
        ],
    },
    "coste": {
        "titolo": "Custodire le Coste", "difficolta": "2",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "Una volta per turno ogni Spirito può giocare una carta Potere coperta come se fosse un Potere Veloce con Gittata 0 dalla sua {pre}, che costa 0 Energia: paghi 2 Energia per ogni {fla} e per ogni {vil}/{cit} della terra e vi aggiungi un **Disegno di Protezione**. La carta conta come una giocata."),
             ("p", "Ogni Disegno di Protezione dà Difesa 3 nella sua terra. Viene distrutto appena nella terra arriva un {fla}."),
             ("p", "**Ondata della fase III:** nella fase III l'Esplorazione aggiunge 1 {vil} oltre al solito {esp}.")],
            [("h", "Cambi alla preparazione"),
             ("p", "Preparato il mazzo Paura, tutte le altre carte Paura vanno in fondo. Se il mazzo finisce, si rimescola."),
             ("h", "Vittoria"),
             ("p", "Non c'è la normale vittoria per Paura. Invece:"),
             ("p", "**Terrore 2 o più:** in ogni terra costiera c'è un Disegno di Protezione.")],
        ],
    },
    "fiamma": {
        "titolo": "Rituali della Fiamma Distruttrice", "difficolta": "3",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "**Immunità degli Invasori:** quando qualcosa danneggerebbe o distruggerebbe gli Invasori, non succede nulla, a meno che entro Gittata 1 ci sia un Segnale di Fiamma, oppure che lo Spirito che usa il Potere paghi 2 Energia."),
             ("p", "Per gli effetti che non vengono dagli Spiriti (contrattacchi dei {dah}, Eventi, carte Paura) qualsiasi Spirito può pagare: 2 Energia coprono una terra."),
             ("p", "In questa versione il pagamento è automatico: paga chi usa il Potere, oppure lo Spirito con più Energia, se ne ha almeno 2.")],
            [("p", "**Rituale della Fiamma Distruttrice:** ogni turno, dopo la Crescita, ogni Spirito può Dimenticare una carta Potere con il Fuoco e scegliere una terra con la sua {pre}. Lì:"),
             ("p", "- aggiungi un Segnale di Fiamma e 1 {fla} (che distrugge {pre} come sempre);"),
             ("p", "- guadagni Energia pari alla fase degli Invasori;"),
             ("p", "- se ci sono Invasori, fai {pau} pari alla fase degli Invasori e 1 Danno per ogni {dah}."),
             ("p", "I Segnali di Fiamma restano per tutta la partita e non sono limitati.")],
        ],
    },
    "dimenticati": {
        "titolo": "Poteri Dimenticati", "difficolta": "1*",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "Quando in una terra ci sono 3 o più {dah}, gli Spiriti la perquisiscono."),
             ("p", "Quando in una terra ci sono 2 o più Invasori (3 contro la Francia), la perquisiscono gli Invasori."),
             ("p", "Perquisire una terra vuol dire girare il suo segnalino nascosto: se è vuoto si scarta, se ha un numero si è trovata una reliquia, che va a chi l'ha trovata (vedi la scheda delle reliquie)."),
             ("p", "**Più facile** per gli Spiriti che spostano bene i {dah} (per esempio Thunderspeaker).")],
            [("h", "Preparazione"),
             ("p", "Si mescolano i segnalini numerati da 1 a 8 e se ne prendono, senza guardarli, uno più uno per plancia."),
             ("p", "Si aggiungono 3 segnalini vuoti per plancia, meno uno."),
             ("p", "Si mescola tutto e se ne mettono 4 per plancia, coperti, in terre diverse senza {dah}."),
             ("h", "In questa versione"),
             ("p", "Le reliquie si usano subito, e quelle che chiedono una scelta (la terra della 7 e della 8 degli Spiriti) la fa il gioco.")],
        ],
    },
    "seconda_ondata": {
        "titolo": "Seconda Ondata", "difficolta": "+/-1",
        "colonne": [
            [("p", "Si gioca dopo una prima partita, decenni più tardi: nuovi Spiriti contro lo stesso Avversario. Alla fine di una partita premi **Salva per la Seconda Ondata**."),
             ("h", "Cosa resta dalla prima partita"),
             ("p", "Tanti {bes}, {sel} e {mal} quante le plance; 2 {fla} per plancia; tutti i {dah}, dove sono 3 o più se ne Spinge uno finché sono al massimo 2 (sulle plance con 2-4 {dah} se ne aggiunge uno, con 9 o più si scende a 8)."),
             ("p", "Ogni Spirito mette da parte la sua carta Potere più forte: **dalla fase III** chiunque può usarla gratis, su qualsiasi terra, con le soglie fino a 10 elementi già soddisfatte. Poi si scarta.")],
            [("h", "Preparazione"),
             ("p", "Isola rimasta Sana: l'Avversario sale di un livello. Isola Flagellata: la carta torna Sana con 2 {fla} per plancia, e quando si gira si usa il {fla} avanzato dalla prima partita."),
             ("p", "Niente {fla}, {dah} e segnalini stampati. Gli Invasori stampati nelle terre 6, 7 e 8 vanno nella terra numerata 3 in meno. Su ogni plancia 1 {vil} nella terra 5."),
             ("h", "Ondate successive"),
             ("p", "Ondata 3-7: resta più {fla} (3-7 per giocatore), gli Invasori si spostano meno verso la costa e ci sono più {vil} (terre 4-5, poi 3-5, 2-5, 1-5, 1-6).")],
        ],
    },
    "invocazione": {
        "titolo": "Invocazione Elementale", "difficolta": "1*",
        "colonne": [
            [("h", "Preparazione"),
             ("p", "Su ogni plancia aggiungi 1 {vil} nella terra 6. Aggiungi 1 carta Paura al Livello di Terrore I. Accelera il mazzo Invasori (scarta la prima carta della fase più bassa)."),
             ("h", "Piazzare gli Elementi"),
             ("p", "Una volta per fase degli Spiriti, ogni Spirito può pagare Energia per mettere 1 segnalino Elemento su uno spigolo di una sua terra (incrocio di 3 o più terre, o di terre e Oceano/bordo). Ogni spigolo ne tiene uno solo; restano per sempre."),
             ("p", "Costa 1 Energia, +1 per ogni spigolo vicino (lungo i confini) che ha già un segnalino. Si mettono solo Elementi presenti sulle proprie carte Potere in mano, giocate o scartate.")],
            [("h", "Effetto degli Elementi"),
             ("p", "Quando usi un Potere che bersaglia una terra, gli Elementi sugli spigoli di quella terra contano per le soglie del Potere."),
             ("p", "Non aiutano i Poteri che bersagliano Spiriti, né le regole speciali che contano i tuoi Elementi; non danno Gittata e non rendono Veloce un Potere."),
             ("p", "Ogni segnalino conta come 2 Energia per gli Eventi a scelta aiutati da quell'Elemento."),
             ("h", "In questa versione"),
             ("p", "Il gioco ti propone gli spigoli migliori quando hai Energia: scegli o rispondi «Non ora». Gli Eventi a scelta li decide il gioco.")],
        ],
    },
    "furto": {
        "titolo": "Furto Spregevole", "difficolta": "2",
        "colonne": [
            [("p", "Una riserva coperta di 18 Ladri: 12 vuoti e 1, 1, 1, 2, 2, 3. Sono piccoli gruppi che cercano di fuggire con conoscenze o tesori."),
             ("h", "Cosa fanno i Ladri"),
             ("p", "**Arrivano con gli {esp}:** quando gli Invasori Esplorano con successo una terra numerata 6 o più, vi aggiungi anche 1 Ladro."),
             ("p", "**Fuggono per mare:** prima della Devastazione tutti i Ladri si muovono. Quelli nelle terre Costiere fuggono: perdi 4 {pau} guadagnata (se puoi) e, se il Ladro ha un numero, accelera il mazzo Invasori altrettante volte. Gli altri si spostano di una terra verso l'Oceano della loro plancia.")],
            [("p", "I Ladri non sono Invasori e non partecipano alle azioni degli Invasori."),
             ("h", "Fermare i Ladri"),
             ("p", "Per le azioni dei giocatori contano come {esp} con 1 Salute (per nient'altro, nemmeno carte Paura ed Eventi)."),
             ("p", "Si possono Distruggere solo nelle terre senza {vil}/{cit} e con 2 o più {dah} (prima o dopo l'azione); altrimenti sfuggono e vengono Spinti."),
             ("p", "Ogni Ladro distrutto dà 1 {pau}. I Ladri usciti dall'isola tornano nella riserva a fine turno."),
             ("h", "In questa versione"),
             ("p", "Il Danno dei tuoi Poteri colpisce prima i Ladri catturabili; quello avanzato li cattura o li fa sfuggire.")],
        ],
    },
    "fiume": {
        "titolo": "Il Grande Fiume", "difficolta": "3",
        "colonne": [
            [("h", "Preparazione"),
             ("p", "Le plance stanno una sotto l'altra, con gli Oceani dallo stesso lato: sono un fiume immenso a ovest."),
             ("h", "La popolazione passa il fiume"),
             ("p", "Dopo la Costruzione normale, gli Invasori Costruiscono in tutte le terre Costiere senza {vil}/{cit} ma con {esp}."),
             ("p", "Dopo l'Esplorazione normale, Esplorano tutte le terre Costiere senza {vil}/{cit} (non nell'Esplorazione iniziale)."),
             ("h", "Sconfitta in più"),
             ("p", "Se fuggono oltre il bordo della mappa più {vil} del triplo delle plance, vincono gli Invasori.")],
            [("h", "Migrazione verso est"),
             ("p", "Alla fine dei Poteri Lenti ogni {vil} si sposta di una terra verso l'interno (più lontano dall'Oceano), partendo dalle terre più interne."),
             ("p", "Con più terre possibili, i {vil} si dividono il più possibile, cominciando da nord."),
             ("p", "L'Isolamento non li ferma, a meno che uno Spirito paghi 1 Energia (qui paga da solo chi ne ha di più, se ne ha almeno 2)."),
             ("p", "Un {vil} che non può andare più all'interno: se è sul bordo est della plancia fugge sulla scheda; altrimenti va in una terra adiacente altrettanto interna.")],
        ],
    },
    "diversita": {
        "titolo": "Una Varietà di Spiriti", "difficolta": "0",
        "colonne": [
            [("h", "Difficoltà a comunicare"),
             ("p", "Per **pianificare** e **discutere la strategia** gli Spiriti non possono usare una lingua comune, né guardare le carte Potere degli altri durante la fase degli Spiriti (dalla fase dei Poteri Veloci si vedono le carte giocate)."),
             ("p", "Si può parlare normalmente per eseguire le regole («2 Paura, per favore»), per dire cosa si fa e per le domande sulle regole. Il limite vale solo per coordinarsi."),
             ("p", "In questa versione digitale le IA non si coordinano comunque: il limite riguarda solo i giocatori umani seduti allo stesso tavolo.")],
            [("h", "Cosa va bene?"),
             ("p", "Gesti, suoni evocativi, linguaggio del corpo; indicare terre, giocatori o la scelta preferita in un Evento a scelta."),
             ("h", "Cosa rende la comunicazione troppo facile?"),
             ("p", "Indicare testi, numeri precisi (con le dita) o effetti precisi coi pezzi."),
             ("h", "La forza nella varietà"),
             ("p", "Dopo la Crescita, se hai aggiunto {pre} in terre con {pre} di altri Spiriti, guadagna 1 Energia o Recupera 1 carta Potere non Maggiore.")],
        ],
    },
    "destino": {
        "titolo": "Il Destino si Compie", "difficolta": "-1*",
        "colonne": [
            [("h", "Preparazione"),
             ("p", "Prima della prima Crescita ogni Spirito sceglie i Poteri del suo **Destino**, in due giri."),
             ("p", "1. Ogni Spirito riceve 6 carte Potere: 4 Minori e 2 Maggiori nel primo giro, 5 Minori e 1 Maggiore nel secondo."),
             ("p", "2. Ognuno ne tiene 1 per il suo Destino e passa le altre al vicino: a sinistra nel primo giro, a destra nel secondo."),
             ("p", "3. Si continua finché ognuno ne ha scelte 5. Le carte avanzate vanno negli scarti."),
             ("p", "Durante un giro non si comunica; prima di ogni giro si può discutere.")],
            [("h", "I Destini del Potere"),
             ("p", "Quando uno Spirito guadagnerebbe una carta Potere da un mazzo, prende invece una carta a scelta del suo Destino, rispettando il tipo richiesto (Minore o Maggiore)."),
             ("p", "Se non è possibile, pesca dal mazzo come al solito."),
             ("h", "Note"),
             ("p", "La difficoltà varia, di solito tra 0 e -2. Lo Scenario è più difficile per gli Spiriti che vogliono le stesse carte (per esempio perché usano gli stessi Elementi)."),
             ("p", "In questa versione digitale anche in due si gioca con la scelta normale, passando le carte; da soli si tengono 5 delle 6 carte di ogni giro.")],
        ],
    },
    "terreni": {
        "titolo": "Terreni Diversi", "difficolta": "2",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "Ogni terreno ha un effetto suo."),
             ("h", "Le Montagne possono nascondere l'oro"),
             ("p", "Quando gli Invasori Esplorano una Montagna, aggiungi +1 {esp} (anche nella preparazione)."),
             ("h", "Giungle disboscate per la terra"),
             ("p", "Dopo che gli Invasori Costruiscono 1 o più {cit} in una Giungla, aggiungi 1 {fla} lì.")],
            [("h", "Sabbie fragili"),
             ("p", "Durante la partita il {fla} aggiunto a un Deserto si propaga sempre, come se lì ci fosse già {fla}."),
             ("h", "Paludi fertili"),
             ("p", "Dopo che gli Invasori Costruiscono con successo in una Palude, Costruiscono lì una seconda volta.")],
        ],
    },
    "insurrezione": {
        "titolo": "Insurrezione dei Dahan", "difficolta": "4",
        "colonne": [
            [("h", "Cambi alle regole"),
             ("p", "**Incursioni continue:** ogni volta che dei {dah} passano da una terra a un'altra, ciascuno fa 1 Danno nella terra in cui arriva."),
             ("p", "**Risposta militare:** quando viene distrutta una {cit}, aggiungi 1 {vil} nella terra più vicina con {dah}; quando viene distrutto un {vil}, aggiungi 1 {esp} nella terra più vicina con {dah}."),
             ("p", "**Insurrezione coordinata:** se raggiungi la Vittoria per Terrore, i {dah} colpiscono gli Invasori in ogni terra come dopo una Devastazione. Se poi non è soddisfatta la condizione di vittoria della carta, perdi.")],
            [("h", "Vittoria"),
             ("p", "Non c'è la normale vittoria per Paura. Invece:"),
             ("p", "**Terrore 2:** non ci sono terre in cui {vil}/{cit} sono più dei {dah}."),
             ("p", "**Terrore 3:** le terre in cui {vil}/{cit} sono più dei {dah} sono meno dei giocatori."),
             ("h", "Condizione di sconfitta in più"),
             ("p", "Restano meno di 2 {dah} per giocatore.")],
        ],
    },
}


def font(p, s):
    return ImageFont.truetype(p, s)


_icone = {}


def icona(nome, h):
    k = (nome, h)
    if k not in _icone:
        im = Image.open(os.path.join(ICONE, nome + ".png")).convert("RGBA")
        # icona scura come l'inchiostro
        a = im.split()[3]
        scura = Image.new("RGBA", im.size, INCHIOSTRO + (255,))
        scura.putalpha(a)
        _icone[k] = scura.resize((int(im.width * h / im.height), h), Image.LANCZOS)
    return _icone[k]


def gettoni(testo):
    """Divide in parole, icone e grassetto: [(tipo, valore, grassetto)]."""
    out = []
    gr = False
    for pezzo in re.split(r"(\*\*|\{[a-z]+\}|\s+)", testo):
        if not pezzo:
            continue
        if pezzo == "**":
            gr = not gr
        elif re.fullmatch(r"\{[a-z]+\}", pezzo):
            out.append(("i", pezzo[1:-1], gr))
        elif pezzo.isspace():
            out.append(("s", " ", gr))
        else:
            out.append(("w", pezzo, gr))
    return out


def scrivi(d, img, x, y, larg, testo, dim, colore=INCHIOSTRO, corsivo=False):
    """Testo a capo con icone; restituisce la y dopo l'ultima riga."""
    fr = font(FONT_I if corsivo else FONT_R, dim)
    fb = font(FONT_B, dim)
    h_riga = int(dim * 1.32)
    righe, riga, w = [], [], 0
    for t in gettoni(testo):
        if t[0] == "s":
            if riga:
                riga.append(t)
                w += d.textlength(" ", font=fr)
            continue
        f = fb if t[2] else fr
        lw = icona(t[1], int(dim * 1.05)).width + 2 if t[0] == "i" else d.textlength(t[1], font=f)
        if w + lw > larg and riga:
            while riga and riga[-1][0] == "s":
                riga.pop()
            righe.append(riga)
            riga, w = [], 0
        riga.append(t)
        w += lw
    if riga:
        righe.append(riga)
    for r in righe:
        cx = x
        for t in r:
            f = fb if t[2] else fr
            if t[0] == "i":
                ic = icona(t[1], int(dim * 1.05))
                img.paste(ic, (int(cx), int(y + dim * 0.12)), ic)
                cx += ic.width + 2
            else:
                d.text((cx, y), t[1], font=f, fill=colore)
                cx += d.textlength(t[1], font=f)
        y += h_riga
    return y


def pergamena(orig, box):
    """Sfondo di pergamena allungato da una zona chiara dell'originale."""
    im = Image.open(orig).convert("RGB").crop(box).resize((W, H), Image.BICUBIC)
    return im.filter(ImageFilter.GaussianBlur(3))


def cornice(img):
    d = ImageDraw.Draw(img)
    for i, c in enumerate([(92, 58, 30), (150, 104, 58), (92, 58, 30)]):
        d.rectangle((10 + i * 4, 10 + i * 4, W - 11 - i * 4, H - 11 - i * 4), outline=c, width=3)


def avversario(aid, a):
    orig = os.path.join(R, "assets/carte/avversari/%s.jpg" % a["orig"])
    img = pergamena(os.path.join(R, "assets/carte/scenari/blitz.jpg"), (360, 180, 600, 340))
    d = ImageDraw.Draw(img)
    # fascia del titolo e bandiera dall'originale
    d.rectangle((0, 0, W, 212), fill=(226, 214, 186))
    d.line((0, 212, W, 212), fill=(120, 90, 60), width=3)
    band = Image.open(orig).convert("RGB")
    bw, bh = band.size
    bx0, by0, bx1, by1 = a.get("bandiera", (0.755, 0.01, 0.985, 0.24))
    flag = band.crop((int(bw * bx0), int(bh * by0), int(bw * bx1), int(bh * by1))).resize((300, 180), Image.LANCZOS)
    img.paste(flag, (W - 340, 22))
    d.text((60, 30), a["titolo"].upper(), font=font(FONT_T, 64), fill=INCHIOSTRO)
    d.text((60, 120), "DIFFICOLTÀ DI BASE %s" % a.get("base", "1"), font=font(FONT_T, 30), fill=MARRONE)
    # perdita ed escalation
    y0 = 300
    d.text((60, y0 - 50), "Condizione di sconfitta in più", font=font(FONT_I, 32), fill=MARRONE)
    yl = scrivi(d, img, 60, y0, 560, a["perdita"], 27)
    d.text((680, y0 - 50), "Escalation (fase II)", font=font(FONT_I, 32), fill=MARRONE)
    ye = scrivi(d, img, 680, y0, 560, a["escalation"], 27)
    y = max(yl, ye, 330) + 18
    # tabella
    d.rectangle((40, y, W - 40, H - 40), fill=(250, 247, 238), outline=(120, 90, 60), width=2)
    y += 14
    fi = font(FONT_I, 28)
    d.text((70, y), "Livello", font=fi, fill=INCHIOSTRO)
    d.text((60, y + 30), "(difficoltà)", font=font(FONT_I, 22), fill=INCHIOSTRO)
    d.text((230, y), "Carte Paura", font=fi, fill=INCHIOSTRO)
    d.text((440, y), "Effetti di gioco (si sommano)", font=fi, fill=INCHIOSTRO)
    y += 72
    # altezza di ogni riga secondo il suo testo, lo spazio che avanza diviso fra tutte
    prova = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    dim_l = 26
    while True:
        alte = [max(64, scrivi(prova, Image.new("RGB", (W, H)), 0, 0, W - 520, t[3], dim_l) + 14) for t in a["livelli"]]
        if dim_l <= 20 or y + sum(alte) <= H - 60:
            break
        dim_l -= 1
    extra = max(0, (H - 60 - y - sum(alte)) / len(alte))
    for (lv, diff, paura, testo), alta in zip(a["livelli"], alte):
        spazio = alta + extra
        d.line((60, y - 6, W - 60, y - 6), fill=(150, 120, 90), width=2)
        d.text((80, y - 4), lv, font=font(FONT_T, 52), fill=INCHIOSTRO)
        d.text((118, y + 26), "(%s)" % diff, font=font(FONT_T, 24), fill=INCHIOSTRO)
        d.text((230, y + 6), paura, font=font(FONT_R, 27), fill=INCHIOSTRO)
        scrivi(d, img, 440, y + 4, W - 520, testo, dim_l)
        y += spazio
    cornice(img)
    img.save(os.path.join(OUT, aid + ".jpg"), quality=90)


def scenario(sid, s):
    orig = os.path.join(R, "assets/carte/scenari/blitz.jpg")
    img = pergamena(orig, (360, 180, 600, 340))
    d = ImageDraw.Draw(img)
    # intestazione marrone come l'originale
    d.rectangle((0, 0, W, 190), fill=(124, 76, 40))
    d.rectangle((0, 182, W, 190), fill=(84, 50, 24))
    d.text((60, 22), "SCENARIO", font=font(FONT_T, 34), fill=(245, 230, 200))
    d.text((W - 330, 22), "DIFFICOLTÀ %s" % s["difficolta"], font=font(FONT_T, 34), fill=(245, 230, 200))
    d.text((60, 70), s["titolo"].upper(), font=font(FONT_T, 80), fill=(255, 246, 226))
    colw = (W - 180) // 2
    d.line((W // 2, 220, W // 2, H - 50), fill=(150, 110, 70), width=3)
    for c, col in enumerate(s["colonne"]):
        x = 70 + c * (colw + 40)
        y = 225
        for tipo, testo in col:
            if tipo == "h":
                y += 8
                d.text((x, y), testo.upper(), font=font(FONT_T, 36), fill=(150, 96, 52))
                y += 52
            else:
                y = scrivi(d, img, x, y, colw - 10, testo, s.get("dim", 30)) + s.get("spazio", 14)
    cornice(img)
    img.save(os.path.join(OUT, sid + ".jpg"), quality=90)


def reliquie():
    import importlib
    righe = []
    voci = [
        (1, "La scaglia che arde", "I Poteri col Fuoco non danneggiano né distruggono Invasori senza 1 Energia in più.", "I Poteri col Fuoco che fanno Danno: +1 Danno."),
        (2, "L'anello di bronzo", "Per Esplorare e Costruire, Invasori in un Deserto contano in tutti i Deserti.", "{pre} in un Deserto contano in tutti i Deserti."),
        (3, "Il dente che gocciola", "Esplorando una Palude, gli Invasori ci Costruiscono subito.", "+2 Energia nei turni in cui non recuperi carte."),
        (4, "La costola di ghiaccio", "Nel prossimo turno 1 sola giocata.", "Prossima Devastazione: 3 Danni in meno per terra."),
        (5, "La brace", "il primo {vil}/{cit} in Giungla o Palude porta 1 {fla}", "Niente Dimenticare quando prendi un Maggiore."),
        (6, "La corda di vento", "Niente Spinte o Raduni di Invasori senza 1 Energia in più.", "Tutti i Poteri hanno +1 Gittata."),
        (7, "La colonna di luce", "Subito: dove ci sono più {vil}/{cit}, via i {dah} e i segnalini, +1 {fla}.", "Subito: 2 carte Paura; i {dah} di una terra fanno Danno."),
        (8, "Il sacco cucito", "La terra non può più essere bersagliata dai Poteri.", "Subito: la terra con più Invasori si svuota (Presenze escluse)."),
    ]
    colonne = [[], []]
    for i, (n, nome, inv, spi) in enumerate(voci):
        col = colonne[i // 4]
        col.append(("h", "%d. %s" % (n, nome)))
        col.append(("p", "**Invasori:** " + inv))
        col.append(("p", "**Spiriti:** " + spi))
    return {"titolo": "Le reliquie", "difficolta": "1*", "colonne": colonne, "dim": 26, "spazio": 6}


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    import sys
    solo = sys.argv[1:]
    for k, v in AVVERSARI.items():
        if not solo or k in solo:
            avversario(k, v)
    if solo:
        sys.exit(0)
    for k, v in SCENARI.items():
        scenario(k, v)
    scenario("dimenticati_reliquie", reliquie())
    print("schede:", sorted(os.listdir(OUT)))
