# Piano di lavoro — Spirit Island (gioco base)

## Fatto
- Estrazione dal modulo TTS: 36 Minori, 22 Maggiori, 15 Paura, 15 Invasori, 3 Avversari, 4 Scenari, isole A-D, 8 Spiriti.
- Isole A-D in 3D dalle plance (contorni, terreni, adiacenze, costa, preparazione); disposizione a 2 plance
  incastrate come quella ufficiale, con le terre confinanti fra plance calcolate dalla geometria.
- Dati di tutte le 90 carte Potere del base (costo, velocità ed elementi dal TTS; gittata, bersaglio ed effetti trascritti),
  degli 8 Spiriti (Crescita, tracce Presenza, Innati, regole speciali, preparazione) e delle 15 carte Paura.
- Turno completo: Crescita, Energia, carte, Poteri Veloci, Invasori (Paura, Devastazione, Costruzione, Esplorazione),
  Poteri Lenti, il tempo passa; mazzi Invasori 3/4/5 e Paura 3/3/3; vittoria per Terrore e sconfitte
  (Flagello 5 per giocatore + 1, Presenza, mazzo Invasori finito).
- IA a simulazione (3 livelli), partita con sole IA, LOG scaricabile.
- Interfaccia: menu dei posti, plancia dello Spirito con le Presenze sulle caselle vere, elementi, Innati,
  mano di carte (le carte sono i comandi), terre selezionabili con bordo luminoso, anteprima grande delle carte.
- Miniature Meshy animate (Esploratore, Dahan con camminata/attacco/morte; Villaggio, Città, Presenza, Flagello, nave).
- Effetti dei Poteri sulla mappa (`scripts/vista/effetti_visivi.gd`): uno per elemento (Fuoco fiamme, Acqua cerchi
  e spruzzi, Aria vortice, Terra scossa, Pianta radici, Animale artigliate, Sole raggio, Luna nebbia) e speciali
  (Tsunami muro d'acqua, inondazione dalla costa, fulmine, tempesta, vortice che inghiotte, incubi, spettri della Paura).
- Carte Potere in italiano con la grafica originale (90 carte, `tools/carte_it.py` + `dati/carte_it.json`):
  titolo, etichette, bersaglio, testo e soglia riscritti sulla pergamena ricostruita, con le icone delle carte.
- Carte Paura in italiano (mostrate grandi in partita col livello di Terrore evidenziato) e plance degli 8 Spiriti
  in italiano (`tools/plance_it.py` + `dati/plance_it.json`: etichette, Innati e regole speciali).
- Regolamento illustrato in italiano (14 pagine, menu e pulsante «Regole» in partita) e tutorial passo passo
  (partita guidata col Fiume: spiegazione di ogni fase la prima volta e consiglio dell'IA evidenziato a ogni scelta).
- Isola 3D realistica (`scripts/vista/terreno.gd`): rilievi veri per tipo di terra (montagne rocciose, giungla fitta,
  paludi con pozze e canneti, dune), radure piane per i pezzi, spiagge e mare con onde e riflessi; alberi riusati da
  Stone Age; Villaggio e Città nuovi fatti con Meshy (30 crediti). Fuoco con lingue di fiamma e fumo, pioggia vera,
  terremoto con crepe, polvere e camera che trema.
- Da 1 a 4 Spiriti (plance incastrate con gli Oceani verso l'esterno, solchi chiusi da un fondo, adiacenze calcolate); vista 2D con le plance originali e i gettoni
  (pulsante «Vista 2D»); Villaggi e Città senza basetta e più grandi; onde che arrivano a riva; tsunami con
  un'onda vera che si abbatte sulla terra; particelle morbide per fumo, polvere e spruzzi.
- Replay finale continuo («Rivedi la partita»): riusa tutta la coda di eventi, gli effetti non fermano il movimento.

- Avversari (Brandeburgo-Prussia, Inghilterra, Svezia, livelli 0-6 con Escalation) e Scenari (Blitz, Proteggere il cuore
  dell'isola, Rituali del Terrore, Insurrezione dei Dahan) selezionabili; schede in italiano (`tools/schede_it.py`) e carte
  Invasore con le iniziali italiane (`tools/invasori_it.py`). Prova automatica: `tools/prova_sfide.gd`.

- Spingi / Raduna «fino a»: il giocatore può lasciare un pezzo dov'è toccando la terra di partenza (o la terra
  bersaglio, per Radunare). Poteri speciali completati: Apparizioni Spaventose, Rinascita Ardente (soglia),
  Dono della Marea, Potere Intrecciato, Sciogliere i Legami (soglia), Gli Alberi e le Pietre Parlano di Guerra (soglia),
  Vendetta dei Morti, Gli Spiriti Possono Ancora Sognare (rivela la prossima carta Paura).

- Correzioni: il Flagello tolto dall'isola torna sulla carta Flagello (regola); cache delle simulazioni dell'IA che
  confondeva stati diversi; l'IA guarda la carta che pescherebbe e non accumula Energia inutile.
- Effetti: Devastazione con roghi, fumo nero e cenere; Costruzione con assi e pietre che volano; su iPad
  metà vegetazione, ombre più leggere e niente MSAA.

- Branch & Claw (prima parte): segnalini Bestie, Malattia, Terre Selvagge, Discordia, Terre Aride con le loro regole e
  miniature 3D; 30 Minori, 21 Maggiori, 15 carte Paura, Custode delle Terre Selvagge Proibite e Zanne Affilate dietro
  le Foglie (Crescita a due scelte, regole speciali, innati); opzione nel menu. Dati: `tools/bc/*.py` → `dati/bc.json`.
  Prove: `tools/prova_bc.gd`, `tools/prova_carte_bc.gd`.

## Da fare per Branch & Claw
- Carte in italiano (immagini), Eventi, carte Flagello, Avversario Francia, Scenari (Ward the Shores, Powers Long
  Forgotten, Rituals of the Destroying Flame, Second Wave), plance dei 2 Spiriti in italiano, miniature Meshy dei segnalini.

## Semplificazioni da completare
- Insurrezione dei Dahan: il Danno delle incursioni arriva a ogni spostamento (non a Potere finito); con 3-4 plance le
  terre interne di «Proteggere il cuore» sono quelle che toccano più terre delle altre plance.
- Potere Intrecciato: le carte guadagnate sono Minori e il dono reciproco di un Potere della soglia non c'è;
  Dono della Marea spinge solo il Villaggio (i Dahan, facoltativi, restano).
- La IA perde ancora quasi sempre per Flagello in 5-8 turni (1 su 16 vince da sola): serve una ricerca su più turni
  o un addestramento dai LOG, non bastano i ritocchi dei pesi.

## Prossimi passi
1. Carte Invasore, Avversari e Scenari in italiano.
2. Avversari e Scenari.
3. Rifinire gli effetti (fuoco, pioggia, terremoto, tsunami) secondo le osservazioni di Stefano.
4. IA più forte (dai LOG delle partite).
