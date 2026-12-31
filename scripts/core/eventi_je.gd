class_name EventiJE
extends RefCounted
## Carte Evento di Jagged Earth. Stessa struttura di quelle di Branch & Claw (evento principale,
## evento dei segnalini, evento dei Dahan); alcune hanno tre scelte. Gli effetti passano dal Motore.
## Qualche effetto molto particolare è semplificato e la descrizione lo dice.

const EVENTI := {
	"134000": {"titolo": "Le Città Costiere si Moltiplicano / Cooperazione tra Villaggi", "tipo": "salute",
		"a": "Le Città Costiere si Moltiplicano: su ogni plancia aggiungi 1 Villaggio in una terra Costiera adiacente a un Villaggio Costiero.",
		"b": "Cooperazione tra Villaggi: gli Invasori fanno +1 Danno (per terra) quando Devastano nelle terre con Villaggi/Città e senza Discordia.",
		"seg": "esploratori_maldestri", "dah": "maggiore_eta_sana"},
	"134100": {"titolo": "Impegno Civico / La Rete della Vita si Strappa", "tipo": "salute",
		"a": "Impegno Civico: su ogni plancia togli 1 Discordia; se non puoi, su quella plancia gli Invasori fanno +1 Danno (per terra) Devastando nelle terre con Villaggi/Città.",
		"b": "La Rete della Vita si Strappa: su ogni plancia con 6 o più Flagelli aggiungi 1 Flagello in una terra adiacente a un Flagello.",
		"seg": "vittime_di_zanne", "dah": "lontano_dalla_peste"},
	"134200": {"titolo": "La Frontiera Chiama / Il Sacrificio Compra Tempo", "tipo": "salute",
		"a": "La Frontiera Chiama: le Esplorazioni aggiungono +1 Esploratore nelle terre senza Villaggi/Città.",
		"b": "Il Sacrificio Compra Tempo: distruggi 1 Presenza di ogni Spirito. I prossimi X Flagelli aggiunti all'isola in questo turno vengono dalla scatola (X = numero di Spiriti).",
		"seg": "tana_selvaggia", "dah": "nuovi_terreni"},
	"134300": {"titolo": "Le Fatiche della Crescita / Il Flagello si Approfondisce", "tipo": "salute",
		"a": "Le Fatiche della Crescita: ogni Spirito sceglie: distruggere 2 sue Presenze e guadagnare una carta Potere, oppure Dimenticare una carta Potere, guadagnare 2 Energia e spostare fino a 2 sue Presenze.",
		"b": "Il Flagello si Approfondisce: su ogni plancia aggiungi 1 Flagello in una terra con Flagello, senza cascata. Si evita distruggendo 1 Presenza sulla plancia.",
		"seg": "focolai_irregolari", "dah": "difesa_prudente"},
	"134400": {"titolo": "Commercio Fiorente / Natura Spartita", "tipo": "salute",
		"a": "Commercio Fiorente: su ogni plancia aggiungi 1 Città in una terra Costiera con Città.",
		"b": "Natura Spartita: su ogni plancia con 4 o più terre con Villaggi, aggiungi 1 Flagello in una terra con o adiacente a Villaggi. Si evita distruggendo 3 Presenze sulla plancia.",
		"seg": "peste_dalle_vele", "dah": "cooperazione_astuta"},
	"134500": {"titolo": "Le Terre Ferite Attirano Esploratori / Il Vigore del Mondo Svanisce", "tipo": "salute",
		"a": "Le Terre Ferite Attirano Esploratori: su ogni plancia aggiungi 1 Esploratore in una terra con Flagello.",
		"b": "Il Vigore del Mondo Svanisce: togli dalla carta Flagello 1 Flagello per giocatore (torna nella scatola). Ogni Spirito può evitarne 1 distruggendo 2 sue Presenze.",
		"seg": "bestie_cacciano_coloni", "dah": "razzie_e_rappresaglie"},
	"134700": {"titolo": "Troppa Sicurezza / Il Terrore Genera Aggressività", "tipo": "terrore", "soglia_b": 2,
		"a": "Troppa Sicurezza: se hai carte Paura ottenute, scartane 2 (senza i loro effetti). Altrimenti perdi 2 Paura per giocatore.",
		"b": "Il Terrore Genera Aggressività: per ogni 2 carte Paura ottenute, gli Invasori fanno +1 Danno (per terra) quando Devastano.",
		"seg": "bestie_si_moltiplicano", "dah": "difesa_coordinata"},
	"134800": {"titolo": "Tregua Temporanea / Cautela Temporanea", "tipo": "terrore", "soglia_b": 2,
		"a": "Tregua Temporanea: nelle terre con Dahan, 1 Dahan e 1 Villaggio/Città non partecipano alle Devastazioni.",
		"b": "Cautela Temporanea: durante la Devastazione, su ogni plancia salta 1 Devastazione in una terra dove i Dahan sono più dei Villaggi/Città.",
		"seg": "predare_incauti_je", "dah": "rabbia_degli_spiriti"},
	"135000": {"titolo": "Nuovi Campi da Coltivare / Consumo Vorace", "tipo": "salute",
		"a": "Nuovi Campi da Coltivare: in ogni terra con 2 o più Villaggi, Spingi 1 Villaggio in una terra senza Villaggi.",
		"b": "Consumo Vorace: su ogni plancia, dopo la Devastazione, aggiungi 1 Flagello in una terra con Città e senza Flagello. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "pestilenze_paura_morte", "dah": "alle_loro_condizioni"},
	"135100": {"titolo": "I Burocrati Ritoccano i Fondi / Saccheggia e Fuggi", "tipo": "terrore", "soglia_b": 3,
		"a": "I Burocrati Ritoccano i Fondi: sulle plance con 9 o più Villaggi/Città, la Costruzione salta la terra di numero più alto; sulle plance con 3 o meno, c'è una Costruzione in più nella terra di numero più alto.",
		"b": "Saccheggia e Fuggi: dopo la Devastazione, su ogni plancia, nella terra con più Città (almeno 1) si Devasta, poi togli 1 Città.",
		"seg": "bestie_terrificanti", "dah": "difesa_coordinata"},
	"135300": {"titolo": "Sede Provinciale / Terre Vuote di Promesse", "tipo": "salute",
		"a": "Sede Provinciale: su ogni plancia scegli una terra con Città e Costruisci lì.",
		"b": "Terre Vuote di Promesse: su ogni plancia aggiungi 1 Flagello in una terra senza Presenza. Si evita distruggendo 2 Presenze sulla plancia.",
		"seg": "bestie_cacciano_coloni", "dah": "soccorso_ai_parenti"},
	"135400": {"titolo": "L'Espansione Frenata dalla Natura / La Dissoluzione Minaccia", "tipo": "salute",
		"a": "L'Espansione Frenata dalla Natura: su ogni plancia aggiungi 1 Selvaggio in una terra senza Invasori. Costruisci nella terra con più Villaggi/Città (almeno 1).",
		"b": "La Dissoluzione Minaccia: ogni Spirito sceglie: distruggere 2 sue Presenze mettendo 1 Selvaggio al posto di ognuna, oppure rimettere in una sua terra 1 Presenza distrutta.",
		"seg": "esploratori_maldestri", "dah": "imboscate"},
	"135600": {"titolo": "Esploratori Impazienti / Xenofobia", "tipo": "terrore", "soglia_b": 2,
		"a": "Esploratori Impazienti: su ogni plancia, dopo la prima Costruzione riuscita, aggiungi 1 Esploratore in una terra adiacente senza Invasori.",
		"b": "Xenofobia: Devastando nelle terre con Dahan, ogni Invasore fa 1 Danno in meno alla terra. (Semplificato: il Danno in più ai Dahan non si conta.)",
		"seg": "bestie_cacciano_coloni", "dah": "alle_loro_porte"},
	"135700": {"titolo": "Popolazione Intraprendente / Spogliare la Terra", "tipo": "terrore", "soglia_b": 2,
		"a": "Popolazione Intraprendente: per il resto del turno, dopo un'Azione che distrugge Villaggi/Città, aggiungi 1 Villaggio in una terra adiacente.",
		"b": "Spogliare la Terra: nella prossima Devastazione ogni Villaggio fa +1 Danno. Quando una Devastazione aggiunge Flagello, togli 1 Esploratore e 1 Villaggio da quella terra.",
		"seg": "virulenza", "dah": "offerte_di_storie"},
	"135900": {"titolo": "Uniti nelle Avversità / Purificare la Terra col Sale e col Fuoco", "tipo": "terrore", "soglia_b": 3,
		"a": "Uniti nelle Avversità: per il resto del turno ignora 1 Discordia su ogni Invasore.",
		"b": "Purificare la Terra col Sale e col Fuoco: su ogni plancia, in una terra con 2 o più Villaggi: aggiungi 1 Flagello senza cascata, aggiungi 2 Terre Aride, togli tutti i Villaggi.",
		"seg": "esploratori_maldestri", "dah": "difesa_prudente"},
	"136000": {"titolo": "Corruzione Graduale / Natura Devastata", "tipo": "salute",
		"a": "Corruzione Graduale: su ogni plancia aggiungi 1 Flagello in una terra con Villaggi/Città. Si evita pagando X Energia per plancia (X = carte negli scarti Invasori).",
		"b": "Natura Devastata: su ogni plancia togli 1 Bestia da una terra con Flagello e 1 Selvaggio da una terra con Flagello.",
		"seg": "vittime_crescono", "dah": "benedizioni"},
	"136200": {"titolo": "Ottimismo Incrollabile / Culture che si Mescolano e si Scontrano", "tipo": "terrore", "soglia_b": 2,
		"a": "Ottimismo Incrollabile: per il resto del turno distruggere Villaggi/Città non genera Paura.",
		"b": "Culture che si Mescolano e si Scontrano: su ogni plancia, se i Dahan superano Villaggi/Città di 2 o più, sostituisci 1 Villaggio con 1 Dahan; se Villaggi/Città superano i Dahan di 2 o più, sostituisci 1 Dahan con 1 Villaggio.",
		"seg": "malattie_straniere", "dah": "offerte_di_danze"},
	"136300": {"titolo": "Cercatori di Fortuna / La Generosità della Terra si Esaurisce", "tipo": "salute",
		"a": "Cercatori di Fortuna: la prossima carta Esplorazione vale per tutte le terre senza Villaggi/Città invece del terreno stampato.",
		"b": "La Generosità della Terra si Esaurisce: nelle terre senza Presenza basta 1 Danno per aggiungere Flagello.",
		"seg": "triste_tributo", "dah": "antiche_storie"},
	"136400": {"titolo": "Raccolto Abbondante, Raccolto di Polvere / Disboscamento Diffuso", "tipo": "fasi3",
		"a": "Raccolto Abbondante (isola Sana): su ogni plancia, in una terra con Villaggi/Città, si Devasta. Raccolto di Polvere (isola Flagellata): su ogni plancia Spingi 1 Villaggio da una terra con 2 o più Villaggi/Città in una senza.",
		"b": "Disboscamento Diffuso: su ogni plancia, in una terra con Villaggi/Città, aggiungi 1 Flagello senza cascata. Si evita distruggendo 2 Presenze/Dahan in quella terra.",
		"seg": "esploratori_maldestri", "dah": "attacchi_coordinati"},
	"136500": {"titolo": "Sorgono le Città / Suolo Impoverito", "tipo": "salute",
		"a": "Sorgono le Città: su ogni plancia, nella terra con più Villaggi, sostituisci 2 Villaggi con 2 Città (1 se c'è un solo Villaggio).",
		"b": "Suolo Impoverito: nelle terre con Villaggi/Città basta 1 Danno per aggiungere Flagello.",
		"seg": "bestie_cacciano_coloni", "dah": "difesa_prudente"},
	"136600": {"titolo": "Nascono Piccoli Porti / Costruzioni Estese", "tipo": "fasi3",
		"a": "Nascono Piccoli Porti: su ogni plancia con esattamente 1 Città Costiera, aggiungi 1 Villaggio in una terra Costiera senza Città.",
		"b": "Costruzioni Estese: su ogni plancia Costruisci in una terra con Invasori che non corrisponde alla carta Costruzione.",
		"seg": "colpiti", "dah": "coloni_troppo_vicini"},
	"136700": {"titolo": "I Cartografi Mappano la Natura / Aggressività Crescente", "tipo": "fasi3",
		"a": "I Cartografi Mappano la Natura: durante l'Esplorazione ignora i Selvaggi. Sulle plance senza Selvaggi le Esplorazioni aggiungono +1 Esploratore.",
		"b": "Aggressività Crescente: gli Invasori fanno +1 Danno (per terra) quando Devastano.",
		"seg": "predare_incauti_je", "dah": "maggiore_eta_tranquilla"},
	"136800": {"titolo": "Nessun Coraggio senza Numeri / Il Coraggio della Folla", "tipo": "fasi3",
		"a": "Nessun Coraggio senza Numeri: gli Invasori non Devastano nelle terre dove non sono più del Livello di Terrore.",
		"b": "Il Coraggio della Folla: come sopra, e le Devastazioni fanno +2 Danni (per terra).",
		"seg": "predare_incauti_je", "dah": "lasciare_terra_ostile"},
	"136900": {"titolo": "Aristocrazia Investita / Visita di Dignitari Stranieri", "tipo": "fasi3",
		"a": "Aristocrazia Investita: dopo la Devastazione, su ogni plancia dove non ha aggiunto Flagello, aggiungi 1 Villaggio nella terra di numero più alto senza Invasori.",
		"b": "Visita di Dignitari Stranieri: se l'isola è Sana, le Devastazioni fanno +2 Danni nella terra corrispondente di numero più basso di ogni plancia. Se è Flagellata, aggiungi 1 carta Paura in cima al mazzo Paura.",
		"seg": "predare_incauti_je", "dah": "maggiore_eta_due"},
	"dahan_trade_with_the_invaders": {"titolo": "I Dahan Commerciano con gli Invasori", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Ignorare il loro Interesse: i Dahan non partecipano alle Devastazioni in questo turno.", "costo": 0, "aiuto": ""},
			{"testo": "Mostrare l'Ira per il Tradimento (2 Energia per giocatore; aiuta Fuoco): ogni Spirito con Dahan nelle sue terre ne distrugge 1 e genera 1 Paura.", "costo": 2, "aiuto": "fuoco"},
			{"testo": "Cambiare e Imparare dal Nemico (6 Energia per giocatore; aiuta Luna): i Dahan non partecipano alle Devastazioni; ogni Spirito Dimentica una carta Potere; dal prossimo turno ogni Dahan dà Difesa 1 nella sua terra.", "costo": 6, "aiuto": "luna"}],
		"seg": "focolai_si_spostano", "dah": ""},
	"hard_working_settlers": {"titolo": "Coloni Laboriosi", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Agire con Cautela nell'Ombra: su ogni plancia Spingi fino a 2 Dahan, aggiungi 1 Villaggio in una terra senza Villaggi e si Devasta subito nella terra con più Invasori che corrisponde a una carta Devastazione.", "costo": 0, "aiuto": ""},
			{"testo": "Creare Distrazioni Inquietanti: le carte Devastazione saltano una terra per plancia; 1 Paura per giocatore; togli dal gioco l'ultima carta di fase II e di fase III del mazzo Invasori.", "costo": 0, "aiuto": ""}],
		"seg": "bestie_sui_feriti", "dah": ""},
	"lesser_spirits_imperiled": {"titolo": "Spiriti Minori in Pericolo", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Curare la Propria Forza: ogni Spirito guadagna 1 Energia. Scarta 1 Potere Minore per giocatore: per ognuno con Pianta togli 1 Flagello dalla carta Flagello; per ognuno con Animale distruggi 1 Dahan in una terra con Flagello.", "costo": 0, "aiuto": ""},
			{"testo": "Tessere una Rete di Sostegno (4 Energia per giocatore; aiuta Pianta): ogni Spirito distrugge 1 sua Presenza e guadagna 1 Elemento permanente.", "costo": 4, "aiuto": "pianta"}],
		"seg": "lasciare_i_campi", "dah": "antichi_pilastri"},
	"life_s_balance_tilts": {"titolo": "L'Equilibrio della Vita Vacilla", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Lasciare Spazio alla Distruzione: su ogni plancia togli 1 Bestia e aggiungi 1 Malattia; per ogni plancia scarta il primo Potere Minore: se è Veloce, aggiungi 1 Flagello. Invasori e Dahan hanno -1 Salute in questo turno.", "costo": 0, "aiuto": ""},
			{"testo": "Fortificare la Vita (4 Energia per giocatore; aiuta Animale): su ogni plancia aggiungi 1 Bestia e togli 1 Malattia; per ogni plancia scarta il primo Potere Minore: se è Lento, togli 1 Flagello. Invasori e Dahan hanno +1 Salute in questo turno.", "costo": 4, "aiuto": "animale"}],
		"seg": "", "dah": "mille_piccole_lotte"},
	"numinous_crisis": {"titolo": "Crisi Spirituale", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Attingere Forza Finché si Può: togli 1 Flagello per giocatore dalla carta Flagello, poi continua finché la carta si gira; 3 Energia per ogni Flagello tolto, divise fra gli Spiriti.", "costo": 0, "aiuto": ""},
			{"testo": "Versare la Propria Forza nell'Isola: ogni Spirito paga 3 Energia, Dimentica 2 Poteri o rimette 1 Presenza sulle tracce; aggiungi 1 Flagello per Spirito alla carta Flagello (dalla scatola).", "costo": 0, "aiuto": ""}],
		"seg": "pestilenze_paura_morte", "dah": "difesa_prudente"},
	"remnants_of_a_spirit_s_heart": {"titolo": "Resti del Cuore di uno Spirito", "tipo": "scelta3",
		"opzioni": [
			{"testo": "Lasciare la sua Forza ai Dahan: i Dahan hanno +10 Salute in questo turno; nelle terre con Dahan gli Invasori hanno +1 Salute.", "costo": 0, "aiuto": ""},
			{"testo": "Creare una Grande Protezione (4 Energia per giocatore; aiuta Terra): in questo turno la Difesa degli Spiriti è 4 più bassa per terra; nel prossimo turno tutte le terre hanno Difesa 4.", "costo": 4, "aiuto": "terra"}],
		"seg": "battute_di_caccia", "dah": "mille_piccole_lotte"},
}

const SEGNALINI := {
	"esploratori_maldestri": "Esploratori Maldestri: su ogni plancia distruggi 2 Esploratori fra le terre con Bestie.",
	"vittime_di_zanne": "Vittime di Zanne e Pungiglioni: su ogni plancia distruggi 1 Esploratore/Villaggio in una terra con Bestie.",
	"tana_selvaggia": "Tana nelle Terre Indomite: su ogni plancia aggiungi 1 Bestia in una terra senza Villaggi/Città/Flagello.",
	"focolai_irregolari": "Focolai Irregolari: in questa fase la Malattia non ferma le Costruzioni. 1 Paura per ogni plancia con Malattia.",
	"peste_dalle_vele": "La Peste Arriva con le Vele: su ogni plancia aggiungi 1 Malattia nella terra Costiera con più Villaggi/Città (almeno 1); lì 3 Danni ai Dahan.",
	"bestie_cacciano_coloni": "Le Bestie Cacciano i Coloni: su ogni plancia Spingi fino a 2 Esploratori o 1 Villaggio da una terra con Bestie.",
	"bestie_si_moltiplicano": "Le Bestie si Moltiplicano: su ogni plancia aggiungi 1 Bestia in una terra adiacente a una Bestia, poi distruggi 1 Dahan in una terra con Bestie.",
	"predare_incauti_je": "Predare gli Incauti: in ogni terra con Bestie, 1 Danno per ogni Bestia.",
	"pestilenze_paura_morte": "Le Pestilenze Portano Paura e Morte: 1 Paura per ogni plancia con Malattia. Su ogni plancia 2 Danni ai Dahan in una terra con Malattia.",
	"bestie_terrificanti": "Bestie Terrificanti: 2 Paura per ogni plancia con 2 o più Bestie.",
	"virulenza": "Virulenza nelle Case Affollate: su ogni plancia aggiungi 1 Malattia nella terra Interna con più Villaggi/Città (almeno 1).",
	"vittime_crescono": "Le Vittime Crescono: in ogni terra con Malattia, 1 Danno a ogni Invasore e 1 Danno a ogni Dahan; togli 1 Malattia dove questo distrugge Villaggi/Città.",
	"malattie_straniere": "Malattie Straniere: su ogni plancia, nella terra con più Invasori e Dahan insieme (almeno 1 per tipo), aggiungi 1 Malattia e 2 Danni ai Dahan.",
	"triste_tributo": "Triste Tributo: su ogni plancia, in una terra con Malattia, 2 Danni agli Invasori e 2 Danni ai Dahan.",
	"colpiti": "Colpiti: nelle terre con Malattia o Discordia gli Invasori saltano la Devastazione.",
	"focolai_si_spostano": "I Focolai si Spostano: su ogni plancia Spingi 1 Malattia nella terra adiacente con più Invasori (almeno 1).",
	"bestie_sui_feriti": "Le Bestie Predano i Feriti: su ogni plancia distruggi un Invasore danneggiato in una terra con Bestie.",
	"lasciare_i_campi": "Lasciare i Campi Coltivati: su ogni plancia Spingi 1 Bestia in una terra senza Villaggi/Città; 1 Paura se lì ci sono Esploratori.",
	"battute_di_caccia": "Battute di Caccia: per ogni terra con Bestie e Città, 1 Paura e distruggi 1 Bestia lì.",
}

const DAHAN := {
	"maggiore_eta_sana": "Maggiore Età: su ogni plancia aggiungi 1 Dahan in una terra con Dahan e senza Flagello/Malattia.",
	"lontano_dalla_peste": "Lontano dalle Terre della Peste: su ogni plancia Spingi 3 Dahan dalle terre con Malattia a terre senza.",
	"nuovi_terreni": "In Cerca di Nuovi Terreni: su ogni plancia Raduna 1 o 2 Dahan in una terra senza Dahan.",
	"difesa_prudente": "Difesa Prudente: quando gli Invasori Devastano, se la terra ha Dahan, Difesa 2.",
	"cooperazione_astuta": "Cooperazione Astuta: ogni Spirito può Spingere 1 sua Presenza da una terra con Dahan; 2 Danni nella terra di arrivo.",
	"razzie_e_rappresaglie": "Razzie e Rappresaglie: in ogni terra con Villaggi/Città, 1 Danno per ogni Dahan, poi ogni Villaggio/Città superstite fa 1 Danno ai Dahan.",
	"difesa_coordinata": "Difesa Coordinata: quando gli Invasori Devastano, se la terra ha Dahan e Presenza, Difesa 5.",
	"rabbia_degli_spiriti": "Parlare della Rabbia degli Spiriti: per ogni plancia, 1 Paura se ci sono Dahan in terre con Villaggi/Città.",
	"alle_loro_condizioni": "Combattere alle Loro Condizioni: durante la Devastazione i Dahan fanno solo 1 Danno ciascuno.",
	"soccorso_ai_parenti": "In Soccorso dei Parenti Lontani: su ogni plancia Raduna 1 Dahan in una terra con Dahan; lì Difesa 1 per ogni Dahan.",
	"imboscate": "Tendere Imboscate: durante la Devastazione i Dahan fanno Danno insieme agli Invasori.",
	"alle_loro_porte": "Alle Loro Porte a Chiedere Giustizia: 2 Paura per ogni terra con Dahan e Città.",
	"offerte_di_storie": "Offerte di Storie e Stagioni: ogni Spirito con almeno 3 Dahan nelle sue terre guadagna 1 Energia e può Recuperare 1 carta.",
	"benedizioni": "Benedizioni di Abbondanza e Salute: ogni Spirito può aggiungere 1 Dahan in una sua terra con Dahan.",
	"offerte_di_danze": "Offerte di Forme e Danze: ogni Spirito con almeno 2 Dahan nelle sue terre guadagna 1 Energia.",
	"antiche_storie": "Raccontare le Antiche Storie: ogni Spirito con almeno 2 Dahan nelle sue terre Recupera 1 carta Potere.",
	"attacchi_coordinati": "Attacchi Coordinati: in ogni terra con 3 o più Dahan, 2 Danni e Difesa 2.",
	"coloni_troppo_vicini": "I Coloni Arrivano Troppo Vicino: su ogni plancia, in una terra con Villaggi e Dahan, Spingi 1 Villaggio ogni 2 Dahan.",
	"maggiore_eta_tranquilla": "Maggiore Età: su ogni plancia aggiungi 1 Dahan in una terra con Dahan e senza Terre Aride/Bestie/Malattia/Selvaggio.",
	"lasciare_terra_ostile": "Lasciare la Terra Ostile: in ogni terra Spingi 1 Dahan per ogni Terra Arida/Malattia verso terre senza.",
	"maggiore_eta_due": "Maggiore Età: su ogni plancia aggiungi 1 Dahan in una terra con 2 o più Dahan.",
	"antichi_pilastri": "Ritorno agli Antichi Pilastri: su ogni plancia Raduna 1 o 2 Dahan in una terra con Dahan.",
	"mille_piccole_lotte": "Mille Piccole Lotte: su ogni plancia con 4 o più Villaggi/Città e 4 o meno Dahan, aggiungi 1 Flagello in una terra senza Dahan.",
}


static func mazzo() -> Array:
	return EVENTI.keys()


## Pezzi in sospeso da un turno precedente (Resti del Cuore di uno Spirito, I Dahan Commerciano).
static func inizio_fase(p: Partita) -> void:
	var st := p.s()
	if st.mod_persistenti.get("guardia_prossimo_turno", -1) == st.turno:
		st.mod_turno["difesa_tutte"] = 4
		st.mod_persistenti.erase("guardia_prossimo_turno")


# ---------------------------------------------------------------- risoluzione

static func risolvi(p: Partita, id: String) -> void:
	var st := p.s()
	var m := p.m
	m.nuovo_contesto("")
	var ev: Dictionary = EVENTI[id]
	m.fase("evento", {"carta": id})
	var parte := "a"
	var corpo := ""
	match ev["tipo"]:
		"fasi3":
			parte = "b" if Eventi.fase_invasori(st) >= 3 else "a"
		"terrore":
			parte = "b" if st.livello_terrore() >= int(ev["soglia_b"]) else "a"
		"salute":
			parte = "b" if st.isola_flagellata else "a"
		"scelta3":
			parte = await _scelta(p, id, ev)
	if ev.has("opzioni"):
		corpo = ev["opzioni"][int(parte)]["testo"]
	else:
		corpo = ev[parte]
	m.messaggio("evento", {"carta": id, "titolo": ev["titolo"], "corpo": corpo})
	await _principale(p, id, parte)
	if st.sconfitta != "":
		return
	if ev["seg"] != "":
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei segnalini", "corpo": SEGNALINI[ev["seg"]]})
		_segnalini(p, ev["seg"])
	if st.sconfitta != "":
		return
	if ev["dah"] != "":
		m.messaggio("evento", {"carta": id, "titolo": "Evento dei Dahan", "corpo": DAHAN[ev["dah"]]})
		_dahan(p, ev["dah"])


static func _costo(p: Partita, op: Dictionary) -> int:
	var st := p.s()
	var costo: int = int(op.get("costo", 0)) * st.ordine_spiriti.size()
	if op.get("aiuto", "") != "":
		for sid in st.ordine_spiriti:
			costo -= int(st.elementi(sid).get(op["aiuto"], 0))
	return maxi(0, costo)


## Scelta del Gruppo fra 2 o 3 opzioni: il primo umano decide; l'IA una regola semplice.
static func _scelta(p: Partita, id: String, ev: Dictionary) -> String:
	var st := p.s()
	var energia := 0
	for sid in st.ordine_spiriti:
		energia += int(st.spiriti[sid]["energia"])
	var opz: Array = ev["opzioni"]
	var testi: Array = []
	for o in opz:
		testi.append(o["testo"] + ("" if _costo(p, o) <= energia else "  [Energia insufficiente]"))
	var umano := Eventi._umano(p)
	var i := 0
	if umano != "":
		i = await p.decisori[umano].scegli_tra_testi(p, umano, ev["titolo"], testi)
	else:
		match id:
			"hard_working_settlers":
				i = 1
			"numinous_crisis":
				i = 0 if not st.isola_flagellata and st.flagello_carta <= st.ordine_spiriti.size() * 2 else 1
			"life_s_balance_tilts", "remnants_of_a_spirit_s_heart":
				i = 1 if _costo(p, opz[1]) <= energia - st.ordine_spiriti.size() * 2 else 0
			_:
				i = 0
	i = clampi(i, 0, opz.size() - 1)
	if _costo(p, opz[i]) > energia:
		i = 0
	Eventi._paga(p, _costo(p, opz[i]))
	return str(i)


# ---------------------------------------------------------------- utilità

static func _plance(st: Stato) -> Array:
	return Eventi._plance(st)


static func _terre(st: Stato, lettera: String, filtro: Callable = Callable()) -> Array:
	return Eventi._terre(st, lettera, filtro)


static func _ed(st: Stato, k: String) -> int:
	return st.conta_tipi(k, ["villaggio", "citta"])


static func _adiacenti(st: Stato, k: String) -> Array:
	return st.terre[k]["adiacenti"].filter(func(a): return not st.e_oceano(a))


static func _spingi(m: Motore, st: Stato, k: String, tipo: String, n: int, filtro: Callable = Callable()) -> String:
	var dest := ""
	for i in n:
		var l := st.pezzi_in(k, tipo)
		if l.is_empty():
			break
		var vie: Array = _adiacenti(st, k)
		if filtro.is_valid():
			vie = vie.filter(filtro)
		if vie.is_empty():
			break
		dest = vie[i % vie.size()]
		m.sposta(l[0]["id"], dest)
	return dest


static func _raduna(m: Motore, st: Stato, k: String, tipo: String, n: int) -> void:
	var fatti := 0
	for a in _adiacenti(st, k):
		for pz in st.pezzi_in(a, tipo):
			if fatti >= n:
				return
			m.sposta(pz["id"], k)
			fatti += 1


static func _distruggi_uno(m: Motore, st: Stato, k: String, tipi: Array) -> bool:
	for t in tipi:
		var l := st.pezzi_in(k, t)
		if not l.is_empty():
			m.distruggi(l[0]["id"], "evento")
			return true
	return false


static func _presenze_plancia(st: Stato, lettera: String) -> Array:
	var r: Array = []
	for k in _terre(st, lettera):
		r.append_array(st.pezzi_in(k, "presenza"))
	return r


static func _dahan_in_terre(st: Stato, sid: String) -> int:
	var n := 0
	for k in st.terre_con_presenza(sid):
		n += st.conta(k, "dahan")
	return n


static func _recupera_una(st: Stato, sid: String) -> void:
	var sp: Dictionary = st.spiriti[sid]
	if sp["scarti"].is_empty():
		return
	var migliore: String = sp["scarti"][0]
	for c in sp["scarti"]:
		if int(Dati.poteri[c]["costo"]) > int(Dati.poteri[migliore]["costo"]):
			migliore = c
	sp["scarti"].erase(migliore)
	sp["mano"].append(migliore)


static func _dimentica_peggiore(p: Partita, sid: String) -> void:
	var sp: Dictionary = p.s().spiriti[sid]
	var pool: Array = sp["scarti"] + sp["mano"]
	if pool.size() <= 3:
		return
	var peggiore: String = pool[0]
	for c in pool:
		if int(Dati.poteri[c]["costo"]) < int(Dati.poteri[peggiore]["costo"]):
			peggiore = c
	p.dimentica(sid, peggiore)


# ---------------------------------------------------------------- eventi principali

static func _principale(p: Partita, id: String, parte: String) -> void:
	var st := p.s()
	var m := p.m
	var mod := st.mod_turno
	var n_gioc := st.ordine_spiriti.size()
	match id + "_" + parte:
		"134000_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.terre[k]["costiera"] and _adiacenti(st, k).any(func(a): return st.terre[a]["costiera"] and st.conta(a, "villaggio") > 0))
				if not c.is_empty():
					m.aggiungi("villaggio", c[0])
		"134000_b":
			mod["devasta_edifici_extra"] = {"isole": _plance(st), "senza_discordia": true}
		"134100_a":
			var isole: Array = []
			for lettera in _plance(st):
				var tolta := false
				for k in _terre(st, lettera):
					for pz in st.invasori_in(k):
						if int(pz.get("discordia", 0)) > 0 and not tolta:
							pz["discordia"] = int(pz["discordia"]) - 1
							m.effetto("discordia_usata", k)
							tolta = true
				if not tolta:
					isole.append(lettera)
			if not isole.is_empty():
				mod["devasta_edifici_extra"] = {"isole": isole, "senza_discordia": false}
		"134100_b":
			for lettera in _plance(st):
				var fl := 0
				for k in _terre(st, lettera):
					fl += st.conta(k, "flagello")
				if fl >= 6:
					var c := _terre(st, lettera, func(k): return st.conta(k, "flagello") == 0 and _adiacenti(st, k).any(func(a): return st.conta(a, "flagello") > 0))
					if not c.is_empty():
						m.aggiungi_flagello(c[0])
		"134200_a":
			mod["esplora_frontiera"] = true
		"134200_b":
			for sid in st.ordine_spiriti:
				m.distruggi_una_presenza(sid)
			mod["flagello_dalla_scatola"] = n_gioc
		"134300_a":
			for sid in st.ordine_spiriti:
				if st.presenze_sull_isola(sid) >= 5:
					for i in 2:
						m.distruggi_una_presenza(sid)
					await p.guadagna_carta(sid, "minore")
				else:
					_dimentica_peggiore(p, sid)
					m.energia(sid, 2)
		"134300_b":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "flagello") > 0)
				if c.is_empty():
					continue
				var pres := _presenze_plancia(st, lettera)
				if pres.size() >= 3 and st.flagello_totale() <= 6:
					m.distruggi(pres[0]["id"], "evento")
				else:
					m.aggiungi_flagello(c[0], false)
		"134400_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.terre[k]["costiera"] and st.conta(k, "citta") > 0)
				if not c.is_empty():
					m.aggiungi("citta", c[0])
		"134400_b":
			for lettera in _plance(st):
				var conv := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0)
				if conv.size() >= 4:
					var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0 or _adiacenti(st, k).any(func(a): return st.conta(a, "villaggio") > 0))
					c.sort_custom(func(a, b): return st.conta(a, "presenza") < st.conta(b, "presenza"))
					await Eventi._flagello_evitabile(p, lettera, c[0], 3)
		"134500_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "flagello") > 0)
				if not c.is_empty():
					m.aggiungi("esploratore", c[0])
		"134500_b":
			var togli := n_gioc
			for sid in st.ordine_spiriti:
				if togli > 0 and st.flagello_carta <= togli + 1 and st.presenze_sull_isola(sid) >= 5:
					for i in 2:
						m.distruggi_una_presenza(sid)
					togli -= 1
			st.flagello_carta = maxi(0, st.flagello_carta - togli)
		"134700_a":
			if not st.paura_da_risolvere.is_empty():
				for i in 2:
					if not st.paura_da_risolvere.is_empty():
						st.paura_usate.append(st.paura_da_risolvere.pop_back())
				st.carte_paura_guadagnate = st.paura_da_risolvere.size()
			else:
				st.paura = maxi(0, st.paura - 2 * n_gioc)
		"134700_b":
			mod["devasta_extra"] = int(mod.get("devasta_extra", 0)) + st.paura_da_risolvere.size() / 2
		"134800_a":
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") > 0 and st.ha_invasori(k):
					if not st.salta.has(k):
						st.salta[k] = []
					st.salta[k].append("dahan_fuori")
					if st.conta(k, "villaggio") > 0:
						st.salta[k + "#danno_extra"] = int(st.salta.get(k + "#danno_extra", 0)) - 2
					elif st.conta(k, "citta") > 0:
						st.salta[k + "#danno_extra"] = int(st.salta.get(k + "#danno_extra", 0)) - 3
		"134800_b":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.ha_invasori(k) and st.conta(k, "dahan") > _ed(st, k))
				c.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not c.is_empty():
					if not st.salta.has(c[0]):
						st.salta[c[0]] = []
					st.salta[c[0]].append("devasta")
		"135000_a":
			for k in st.terre_di_gioco():
				if st.conta(k, "villaggio") >= 2:
					_spingi(m, st, k, "villaggio", 1, func(a): return st.conta(a, "villaggio") == 0)
		"135000_b":
			mod["dopo_devasta_vorace"] = true
		"135100_a":
			var terreni := Partita.terreni_carta(st.slot_costruisci) if st.slot_costruisci != "" else []
			for lettera in _plance(st):
				var ed := 0
				for k in _terre(st, lettera):
					ed += _ed(st, k)
				var corr := _terre(st, lettera, func(k): return p._corrisponde_terreno(k, terreni))
				if corr.is_empty():
					continue
				corr.sort_custom(func(a, b): return st.terre[a]["n"] > st.terre[b]["n"])
				if ed >= 9:
					if not st.salta.has(corr[0]):
						st.salta[corr[0]] = []
					st.salta[corr[0]].append("costruisci")
				elif ed <= 3:
					mod["costruzioni_extra"] = mod.get("costruzioni_extra", []) + [corr[0]]
		"135100_b":
			mod["dopo_devasta_saccheggio"] = true
		"135300_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "citta") > 0)
				if not c.is_empty():
					m.costruisci_terra(c[0])
		"135300_b":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "presenza") == 0)
				c.sort_custom(func(a, b): return st.conta(a, "flagello") > st.conta(b, "flagello"))
				if not c.is_empty():
					await Eventi._flagello_evitabile(p, lettera, c[0], 2)
		"135400_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return not st.ha_invasori(k))
				if not c.is_empty():
					m.aggiungi("selvaggio", c[0])
				var e := _terre(st, lettera, func(k): return _ed(st, k) > 0)
				e.sort_custom(func(a, b): return _ed(st, a) > _ed(st, b))
				if not e.is_empty():
					m.costruisci_terra(e[0])
		"135400_b":
			for sid in st.ordine_spiriti:
				var sp: Dictionary = st.spiriti[sid]
				if int(sp["presenza_distrutta"]) > 0 and not st.terre_con_presenza(sid).is_empty():
					sp["presenza_distrutta"] = int(sp["presenza_distrutta"]) - 1
					m.aggiungi("presenza", st.terre_con_presenza(sid)[0], "", sid)
				elif st.presenze_sull_isola(sid) >= 5:
					for i in 2:
						var mie := st.terre_con_presenza(sid)
						if mie.is_empty():
							break
						m.distruggi_una_presenza(sid, mie[0])
						m.aggiungi("selvaggio", mie[0])
		"135600_a":
			mod["dopo_costruzione_impazienti"] = true
		"135600_b":
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") > 0 and st.ha_invasori(k):
					st.salta[k + "#danno_extra"] = int(st.salta.get(k + "#danno_extra", 0)) - st.invasori_in(k).size()
		"135700_a":
			mod["popolo_intraprendente"] = true
		"135700_b":
			st.mod_persistenti["villaggi_extra"] = int(st.mod_persistenti.get("villaggi_extra", 0)) + 1
			mod["spoglia"] = true
		"135900_a":
			mod["ignora_discordia"] = true
		"135900_b":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") >= 2)
				if c.is_empty():
					continue
				var k: String = c[0]
				m.aggiungi_flagello(k, false)
				m.aggiungi("terre_aride", k)
				m.aggiungi("terre_aride", k)
				for pz in st.pezzi_in(k, "villaggio"):
					m.rimuovi(pz["id"])
		"136000_a":
			var x := st.scarti_invasori.size()
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return _ed(st, k) > 0)
				if c.is_empty():
					continue
				var tot := 0
				for sid in st.ordine_spiriti:
					tot += int(st.spiriti[sid]["energia"])
				if x <= 2 and tot >= x:
					Eventi._paga(p, x)
				else:
					m.aggiungi_flagello(c[0])
		"136000_b":
			for lettera in _plance(st):
				for t in ["bestia", "selvaggio"]:
					var c := _terre(st, lettera, func(k): return st.conta(k, "flagello") > 0 and st.conta(k, t) > 0)
					if not c.is_empty():
						m.rimuovi(st.pezzi_in(c[0], t)[0]["id"])
		"136200_a":
			mod["edifici_senza_paura"] = true
		"136200_b":
			for lettera in _plance(st):
				var dah := 0
				var ed := 0
				for k in _terre(st, lettera):
					dah += st.conta(k, "dahan")
					ed += _ed(st, k)
				if dah - ed >= 2:
					var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0)
					if not c.is_empty():
						m.sostituisci(st.pezzi_in(c[0], "villaggio")[0]["id"], "dahan")
				elif ed - dah >= 2:
					var c := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0)
					if not c.is_empty():
						m.sostituisci(st.pezzi_in(c[0], "dahan")[0]["id"], "villaggio")
		"136300_a":
			st.mod_persistenti["esplora_senza_edifici"] = true
		"136300_b":
			mod["flagello_1_senza_presenza"] = true
		"136400_a":
			for lettera in _plance(st):
				if not st.isola_flagellata:
					var c := _terre(st, lettera, func(k): return _ed(st, k) > 0)
					c.sort_custom(func(a, b): return st.invasori_in(a).size() < st.invasori_in(b).size())
					if not c.is_empty():
						m.devasta_terra(c[0])
				else:
					var c := _terre(st, lettera, func(k): return _ed(st, k) >= 2 and st.conta(k, "villaggio") > 0)
					if not c.is_empty():
						_spingi(m, st, c[0], "villaggio", 1, func(a): return _ed(st, a) == 0)
		"136400_b":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return _ed(st, k) > 0)
				if c.is_empty():
					continue
				var k: String = c[0]
				var dif: Array = st.pezzi_in(k, "presenza") + st.pezzi_in(k, "dahan")
				if dif.size() >= 3 and st.flagello_totale() <= 5:
					m.distruggi(dif[0]["id"], "evento")
					m.distruggi(dif[1]["id"], "evento")
				else:
					m.aggiungi_flagello(k, false)
		"136500_a":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0)
				c.sort_custom(func(a, b): return st.conta(a, "villaggio") > st.conta(b, "villaggio"))
				if c.is_empty():
					continue
				var vil := st.pezzi_in(c[0], "villaggio")
				for i in mini(2, vil.size()):
					m.sostituisci(vil[i]["id"], "citta")
		"136500_b":
			mod["flagello_1_edifici"] = true
		"136600_a":
			for lettera in _plance(st):
				var cc := _terre(st, lettera, func(k): return st.terre[k]["costiera"] and st.conta(k, "citta") > 0)
				if cc.size() == 1:
					var c := _terre(st, lettera, func(k): return st.terre[k]["costiera"] and st.conta(k, "citta") == 0)
					if not c.is_empty():
						m.aggiungi("villaggio", c[0])
		"136600_b":
			var terreni := Partita.terreni_carta(st.slot_costruisci) if st.slot_costruisci != "" else []
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.ha_invasori(k) and not p._corrisponde_terreno(k, terreni))
				c.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not c.is_empty():
					m.costruisci_terra(c[0])
		"136700_a":
			mod["ignora_selvaggio"] = true
			var senza: Array = []
			for lettera in _plance(st):
				if _terre(st, lettera, func(k): return st.conta(k, "selvaggio") > 0).is_empty():
					senza.append(lettera)
			mod["esplora_extra_isole"] = senza
		"136700_b":
			mod["devasta_extra"] = int(mod.get("devasta_extra", 0)) + 1
		"136800_a":
			mod["devasta_min_invasori"] = st.livello_terrore() + 1
		"136800_b":
			mod["devasta_min_invasori"] = st.livello_terrore() + 1
			mod["devasta_extra"] = int(mod.get("devasta_extra", 0)) + 2
		"136900_a":
			mod["dopo_devasta_aristocrazia"] = true
		"136900_b":
			if not st.isola_flagellata:
				var terreni := Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
				for lettera in _plance(st):
					var c := _terre(st, lettera, func(k): return p._corrisponde_terreno(k, terreni))
					c.sort_custom(func(a, b): return st.terre[a]["n"] < st.terre[b]["n"])
					if not c.is_empty():
						st.salta[c[0] + "#danno_extra"] = int(st.salta.get(c[0] + "#danno_extra", 0)) + 2
			else:
				var libere: Array = Dati.paura.map(func(c): return c["id"]).filter(func(c): return not c in st.mazzo_paura and not c in st.paura_usate)
				if not libere.is_empty():
					st.mazzo_paura.push_front(libere[randi() % libere.size()])
		# ---- eventi a scelta
		"dahan_trade_with_the_invaders_0", "dahan_trade_with_the_invaders_2":
			for k in st.terre_di_gioco():
				for i in st.conta(k, "dahan"):
					if not st.salta.has(k):
						st.salta[k] = []
					st.salta[k].append("dahan_fuori")
			if parte == "2":
				for sid in st.ordine_spiriti:
					_dimentica_peggiore(p, sid)
				st.mod_persistenti["dahan_difesa"] = 1
		"dahan_trade_with_the_invaders_1":
			for sid in st.ordine_spiriti:
				for k in st.terre_con_presenza(sid):
					if st.conta(k, "dahan") > 0:
						m.distruggi(st.pezzi_in(k, "dahan")[0]["id"], "evento")
						m.aggiungi_paura(1)
						break
		"hard_working_settlers_0":
			var terreni := Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
			for lettera in _plance(st):
				var dah := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and st.ha_invasori(k))
				if not dah.is_empty():
					_spingi(m, st, dah[0], "dahan", 2, func(a): return not st.ha_invasori(a))
				var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") == 0)
				if not c.is_empty():
					m.aggiungi("villaggio", c[0])
				var dv := _terre(st, lettera, func(k): return st.ha_invasori(k) and p._corrisponde_terreno(k, terreni))
				dv.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not dv.is_empty():
					m.devasta_terra(dv[0])
		"hard_working_settlers_1":
			var terreni := Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
			for lettera in _plance(st):
				var dv := _terre(st, lettera, func(k): return st.ha_invasori(k) and p._corrisponde_terreno(k, terreni))
				dv.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not dv.is_empty():
					if not st.salta.has(dv[0]):
						st.salta[dv[0]] = []
					st.salta[dv[0]].append("devasta")
			m.aggiungi_paura(n_gioc)
			for fase_r in [2, 3]:
				for i in range(st.mazzo_invasori.size() - 1, -1, -1):
					if Partita._fase_carta_statica(st.mazzo_invasori[i]) == fase_r:
						st.mazzo_invasori.remove_at(i)
						break
		"lesser_spirits_imperiled_0":
			for sid in st.ordine_spiriti:
				m.energia(sid, 1)
			for i in n_gioc:
				var c := Eventi._scarta_minore(st)
				if c == "":
					continue
				var el: Array = Dati.poteri[c].get("elementi", [])
				if "pianta" in el:
					st.flagello_carta = maxi(0, st.flagello_carta - 1)
				if "animale" in el:
					for k in st.terre_di_gioco():
						if st.conta(k, "flagello") > 0 and st.conta(k, "dahan") > 0:
							m.distruggi(st.pezzi_in(k, "dahan")[0]["id"], "evento")
							break
		"lesser_spirits_imperiled_1":
			for sid in st.ordine_spiriti:
				m.distruggi_una_presenza(sid)
				var sp: Dictionary = st.spiriti[sid]
				if not sp.has("elementi_fissi"):
					sp["elementi_fissi"] = {}
				var e := st.elemento_da_preparare(sid)
				sp["elementi_fissi"][e] = int(sp["elementi_fissi"].get(e, 0)) + 1
		"life_s_balance_tilts_0", "life_s_balance_tilts_1":
			var tolgo := "bestia" if parte == "0" else "malattia"
			var metto := "malattia" if parte == "0" else "bestia"
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, tolgo) > 0)
				if not c.is_empty():
					m.rimuovi(st.pezzi_in(c[0], tolgo)[0]["id"])
				var d := _terre(st, lettera, func(k): return st.ha_invasori(k))
				if not d.is_empty():
					m.aggiungi(metto, d[0])
				var carta := Eventi._scarta_minore(st)
				if carta == "":
					continue
				var vel: String = Dati.poteri[carta]["velocita"]
				if parte == "0" and vel == "veloce":
					var f := _terre(st, lettera, func(k): return st.ha_invasori(k))
					if not f.is_empty():
						m.aggiungi_flagello(f[0])
				elif parte == "1" and vel == "lenta":
					var f := _terre(st, lettera, func(k): return st.conta(k, "flagello") > 0)
					if not f.is_empty():
						m.rimuovi(st.pezzi_in(f[0], "flagello")[0]["id"])
			mod["salute_invasori"] = -1 if parte == "0" else 1
			mod["salute_dahan"] = -1 if parte == "0" else 1
		"numinous_crisis_0":
			var tolti := 0
			if not st.isola_flagellata:
				tolti = st.flagello_carta
				st.flagello_carta = 0
			else:
				tolti = mini(n_gioc, st.flagello_carta)
				st.flagello_carta -= tolti
			var en := 3 * tolti
			var i := 0
			while en > 0:
				m.energia(st.ordine_spiriti[i % n_gioc], 1)
				en -= 1
				i += 1
		"numinous_crisis_1":
			for sid in st.ordine_spiriti:
				var sp: Dictionary = st.spiriti[sid]
				if int(sp["energia"]) >= 3:
					m.energia(sid, -3)
				elif st.presenze_sull_isola(sid) >= 3:
					m.distruggi_una_presenza(sid)
				else:
					_dimentica_peggiore(p, sid)
					_dimentica_peggiore(p, sid)
			st.flagello_carta += n_gioc
		"remnants_of_a_spirit_s_heart_0":
			mod["salute_dahan"] = 10
			mod["salute_invasori_con_dahan"] = 1
		"remnants_of_a_spirit_s_heart_1":
			mod["difesa_spiriti_meno"] = 4
			st.mod_persistenti["guardia_prossimo_turno"] = st.turno + 1


# ---------------------------------------------------------------- eventi dei segnalini

static func _segnalini(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	match chiave:
		"esploratori_maldestri":
			for lettera in _plance(st):
				var n := 2
				for k in _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0):
					while n > 0 and st.conta(k, "esploratore") > 0:
						m.distruggi(st.pezzi_in(k, "esploratore")[0]["id"], "bestie")
						n -= 1
		"vittime_di_zanne":
			for lettera in _plance(st):
				for k in _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0 and st.conta_tipi(k, ["esploratore", "villaggio"]) > 0):
					_distruggi_uno(m, st, k, ["villaggio", "esploratore"])
					break
		"tana_selvaggia":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta_tipi(k, ["villaggio", "citta", "flagello"]) == 0)
				if not c.is_empty():
					m.aggiungi("bestia", c[0])
		"focolai_irregolari":
			st.mod_turno["malattia_non_ferma"] = true
			for lettera in _plance(st):
				if not _terre(st, lettera, func(k): return st.conta(k, "malattia") > 0).is_empty():
					m.aggiungi_paura(1)
		"peste_dalle_vele", "virulenza":
			for lettera in _plance(st):
				var costiera := chiave == "peste_dalle_vele"
				var c := _terre(st, lettera, func(k): return st.terre[k]["costiera"] == costiera and _ed(st, k) > 0)
				c.sort_custom(func(a, b): return _ed(st, a) > _ed(st, b))
				if not c.is_empty():
					m.aggiungi("malattia", c[0])
					if costiera and st.conta(c[0], "dahan") > 0:
						m.danneggia_dahan(c[0], 3, "evento")
		"bestie_cacciano_coloni":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0 and st.conta_tipi(k, ["esploratore", "villaggio"]) > 0)
				if c.is_empty():
					continue
				if st.conta(c[0], "villaggio") > 0:
					_spingi(m, st, c[0], "villaggio", 1)
				else:
					_spingi(m, st, c[0], "esploratore", 2)
		"bestie_si_moltiplicano":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "bestia") == 0 and _adiacenti(st, k).any(func(a): return st.conta(a, "bestia") > 0))
				if not c.is_empty():
					m.aggiungi("bestia", c[0])
				var d := _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0 and st.conta(k, "dahan") > 0)
				if not d.is_empty():
					m.distruggi(st.pezzi_in(d[0], "dahan")[0]["id"], "bestie")
		"predare_incauti_je":
			for k in st.terre_di_gioco():
				var b := st.conta(k, "bestia")
				if b > 0 and st.ha_invasori(k):
					m.effetto("assalto_bestie", k, ["animale"])
					m.danneggia_invasori(k, b, "bestie")
		"pestilenze_paura_morte":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "malattia") > 0)
				if c.is_empty():
					continue
				m.aggiungi_paura(1)
				var d := c.filter(func(k): return st.conta(k, "dahan") > 0)
				if not d.is_empty():
					m.danneggia_dahan(d[0], 2, "evento")
		"bestie_terrificanti":
			for lettera in _plance(st):
				var b := 0
				for k in _terre(st, lettera):
					b += st.conta(k, "bestia")
				if b >= 2:
					m.aggiungi_paura(2)
		"vittime_crescono":
			for k in st.terre_di_gioco():
				if st.conta(k, "malattia") == 0:
					continue
				var ed_prima := _ed(st, k)
				for pz in st.invasori_in(k):
					Eventi._danneggia_pezzo(m, pz, 1, "malattia")
				for pz in st.pezzi_in(k, "dahan"):
					Eventi._danneggia_pezzo(m, pz, 1, "malattia")
				if _ed(st, k) < ed_prima and st.conta(k, "malattia") > 0:
					m.rimuovi(st.pezzi_in(k, "malattia")[0]["id"])
		"malattie_straniere":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.ha_invasori(k) and st.conta(k, "dahan") > 0)
				c.sort_custom(func(a, b): return st.invasori_in(a).size() + st.conta(a, "dahan") > st.invasori_in(b).size() + st.conta(b, "dahan"))
				if not c.is_empty():
					m.aggiungi("malattia", c[0])
					m.danneggia_dahan(c[0], 2, "evento")
		"triste_tributo":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "malattia") > 0)
				if not c.is_empty():
					m.danneggia_invasori(c[0], 2, "malattia")
					m.danneggia_dahan(c[0], 2, "evento")
		"colpiti":
			for k in st.terre_di_gioco():
				if st.conta(k, "malattia") > 0 or st.conta_discordia(k) > 0:
					if not st.salta.has(k):
						st.salta[k] = []
					st.salta[k].append("devasta")
		"focolai_si_spostano":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "malattia") > 0)
				if c.is_empty():
					continue
				var vie := _adiacenti(st, c[0])
				vie.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not vie.is_empty() and st.ha_invasori(vie[0]):
					m.sposta(st.pezzi_in(c[0], "malattia")[0]["id"], vie[0])
		"bestie_sui_feriti":
			for lettera in _plance(st):
				for k in _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0):
					var fer: Array = st.invasori_in(k).filter(func(pz): return int(pz.get("danno", 0)) > 0)
					if not fer.is_empty():
						m.distruggi(fer[0]["id"], "bestie")
						break
		"lasciare_i_campi":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "bestia") > 0)
				if c.is_empty():
					continue
				var dest := _spingi(m, st, c[0], "bestia", 1, func(a): return _ed(st, a) == 0)
				if dest != "" and st.conta(dest, "esploratore") > 0:
					m.aggiungi_paura(1)
		"battute_di_caccia":
			for k in st.terre_di_gioco():
				if st.conta(k, "bestia") > 0 and st.conta(k, "citta") > 0:
					m.aggiungi_paura(1)
					m.distruggi(st.pezzi_in(k, "bestia")[0]["id"], "evento")


# ---------------------------------------------------------------- eventi dei Dahan

static func _dahan(p: Partita, chiave: String) -> void:
	var st := p.s()
	var m := p.m
	var mod := st.mod_turno
	match chiave:
		"maggiore_eta_sana", "maggiore_eta_tranquilla", "maggiore_eta_due":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k):
					if chiave == "maggiore_eta_due":
						return st.conta(k, "dahan") >= 2
					if chiave == "maggiore_eta_sana":
						return st.conta(k, "dahan") > 0 and st.conta_tipi(k, ["flagello", "malattia"]) == 0
					return st.conta(k, "dahan") > 0 and st.conta_tipi(k, ["terre_aride", "bestia", "malattia", "selvaggio"]) == 0)
				if not c.is_empty():
					m.aggiungi("dahan", c[0])
		"lontano_dalla_peste", "lasciare_terra_ostile":
			for lettera in _plance(st):
				var n := 3
				for k in _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and st.conta_tipi(k, ["malattia"] if chiave == "lontano_dalla_peste" else ["malattia", "terre_aride"]) > 0):
					var q: int = n if chiave == "lontano_dalla_peste" else st.conta_tipi(k, ["malattia", "terre_aride"])
					var prima := st.conta(k, "dahan")
					_spingi(m, st, k, "dahan", q, func(a): return st.conta_tipi(a, ["malattia", "terre_aride"]) == 0)
					n -= prima - st.conta(k, "dahan")
					if chiave == "lontano_dalla_peste" and n <= 0:
						break
		"nuovi_terreni", "antichi_pilastri":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return (st.conta(k, "dahan") == 0) == (chiave == "nuovi_terreni") and _adiacenti(st, k).any(func(a): return st.conta(a, "dahan") > 0))
				c.sort_custom(func(a, b): return st.invasori_in(a).size() > st.invasori_in(b).size())
				if not c.is_empty():
					_raduna(m, st, c[0], "dahan", 2)
		"difesa_prudente":
			mod["difesa_se_dahan"] = int(mod.get("difesa_se_dahan", 0)) + 2
		"difesa_coordinata":
			mod["difesa_dahan_presenza"] = 5
		"cooperazione_astuta":
			for sid in st.ordine_spiriti:
				for k in st.terre_con_presenza(sid):
					if st.conta(k, "dahan") == 0 or st.presenza_di(sid, k) < 2:
						continue
					var vie: Array = _adiacenti(st, k).filter(func(a): return st.ha_invasori(a))
					if vie.is_empty():
						continue
					for pz in st.pezzi_in(k, "presenza"):
						if pz["spirito"] == sid:
							m.sposta(pz["id"], vie[0])
							m.danneggia_invasori(vie[0], 2, "dahan")
							break
					break
		"razzie_e_rappresaglie":
			for k in st.terre_di_gioco():
				if _ed(st, k) > 0 and st.conta(k, "dahan") > 0:
					m.effetto("contrattacco_dahan", k)
					m.danneggia_invasori(k, st.conta(k, "dahan"), "dahan")
					if _ed(st, k) > 0:
						m.danneggia_dahan(k, _ed(st, k), "evento")
		"rabbia_degli_spiriti":
			for lettera in _plance(st):
				if not _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and _ed(st, k) > 0).is_empty():
					m.aggiungi_paura(1)
		"alle_loro_condizioni":
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") > 0:
					mod["meno_contrattacco_" + k] = st.conta(k, "dahan")
		"soccorso_ai_parenti":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "dahan") > 0 and st.ha_invasori(k))
				if c.is_empty():
					continue
				_raduna(m, st, c[0], "dahan", 1)
				m.difendi(c[0], st.conta(c[0], "dahan"))
		"imboscate":
			for k in st.terre_di_gioco():
				if not st.salta.has(k):
					st.salta[k] = []
				st.salta[k].append("dahan_simultanei")
		"alle_loro_porte":
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") > 0 and st.conta(k, "citta") > 0:
					m.aggiungi_paura(2)
		"offerte_di_storie":
			for sid in st.ordine_spiriti:
				if _dahan_in_terre(st, sid) >= 3:
					m.energia(sid, 1)
					_recupera_una(st, sid)
		"offerte_di_danze":
			for sid in st.ordine_spiriti:
				if _dahan_in_terre(st, sid) >= 2:
					m.energia(sid, 1)
		"antiche_storie":
			for sid in st.ordine_spiriti:
				if _dahan_in_terre(st, sid) >= 2:
					_recupera_una(st, sid)
		"benedizioni":
			for sid in st.ordine_spiriti:
				var c: Array = st.terre_con_presenza(sid).filter(func(k): return st.conta(k, "dahan") > 0)
				if not c.is_empty():
					m.aggiungi("dahan", c[0])
		"attacchi_coordinati":
			for k in st.terre_di_gioco():
				if st.conta(k, "dahan") >= 3:
					if st.ha_invasori(k):
						m.danneggia_invasori(k, 2, "dahan")
					m.difendi(k, 2)
		"coloni_troppo_vicini":
			for lettera in _plance(st):
				var c := _terre(st, lettera, func(k): return st.conta(k, "villaggio") > 0 and st.conta(k, "dahan") >= 2)
				if not c.is_empty():
					_spingi(m, st, c[0], "villaggio", st.conta(c[0], "dahan") / 2)
		"mille_piccole_lotte":
			for lettera in _plance(st):
				var ed := 0
				var dah := 0
				for k in _terre(st, lettera):
					ed += _ed(st, k)
					dah += st.conta(k, "dahan")
				if ed >= 4 and dah <= 4:
					var c := _terre(st, lettera, func(k): return st.conta(k, "dahan") == 0 and st.ha_invasori(k))
					if not c.is_empty():
						m.aggiungi_flagello(c[0])
