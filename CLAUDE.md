# Spirit Island — versione digitale (Godot 4.7)

Progetto della ludoteca digitale di Stefano (Tannoiser2). Si parte dal **gioco base**; le espansioni arriveranno dopo.
Rispondere sempre in italiano, dando del «tu».

## Obiettivo
Spirit Island in **3D**, con **ogni movimento ed effetto animato** sulla mappa (un'inondazione deve vedersi come acqua che invade la terra).
Miniature 3D riconoscibili e animate per Invasori (Esploratore, Villaggio, Città), Dahan, Presenza, Flagello.

## Architettura (da rispettare)
- `scripts/core/` — **motore delle regole puro**, senza nodi grafici. Lo stato (`Stato`) cambia SOLO tramite
  **eventi primitivi** (`Evento`): sposta pezzo, aggiungi/rimuovi pezzo, danno, distruggi, difesa, paura, flagello,
  energia, carta giocata, ecc. Ogni carta Potere è una sequenza di primitivi.
- `scripts/vista/` — vista 3D: riceve la coda di eventi e anima ogni primitivo (`Animatore`).
  L'aspetto dell'animazione dipende dagli **elementi** della carta (Acqua = onde, Fuoco = fiamme, Pianta = radici...).
  Le carte scenografiche hanno effetti speciali propri (`effetti_speciali/`).
- Il **replay finale** riusa la stessa coda di eventi, in modo **continuo** (gli effetti non interrompono il movimento).
- `scripts/ia/` — IA degli Spiriti; ogni partita produce un LOG scaricabile per addestrarla.
- `dati/` — JSON di carte, Spiriti, isole, Avversari, Scenari. `tools/` — script di estrazione dal modulo TTS.

## Materiale sorgente
`/Volumes/SABRENT 4 TB NVMe/LUDOTECA/Spirit Island/` — modulo TTS «Ender's Spirit Island Collection».
Le immagini estratte del base stanno in `_estrazione/base/` (vedi `tools/estrai_base.py`).

## Regole fisse della ludoteca
- Pan / zoom / rotazione col **tocco su iPad**: un dito trascina, due pizzicano, due ruotano **nel verso delle dita**
  e **inclinano** la vista 3D; staccando le dita la mappa non deve saltare.
- Luce 3D **morbida**: niente bianchi bruciati.
- Pedine **ferme sul tavolo** col loro orientamento: niente billboard verso la camera.
- **Niente simboli Unicode** che il font non contiene: testo semplice o icone disegnate. Verificare i glifi.
- Etichette sempre con larghezza minima / EXPAND_FILL: mai testo in colonna una lettera per riga.
  Controllare menu e pannelli con screenshot reali a varie risoluzioni (anche iPad) prima di pubblicare.
- **Niente barre di scorrimento**: tutto in una pagina.
- **Le carte sono i comandi**: si clicca la carta, grande e leggibile; non ripetere in testo ciò che è scritto sulla carta.
- Grafica e font **a tema** (isola, spiriti, natura), non generici.
- **Menu dei posti**: per ogni posto nome modificabile e Umano / IA (con forza) / Nessuno; partita con sole IA possibile.
- A fine partita: **LOG scaricabile**.
- Pacchetto completo: regolamento illustrato in italiano, tutorial passo passo, carte in italiano con grafica originale.
- Esportazione web (GitHub Pages) → renderer **Compatibility**.
