# Spirit Island — versione digitale 3D

Gioco base di Spirit Island in Godot 4.7 (renderer Compatibility, esportazione web).
Isole 3D ricostruite dalle plance originali, miniature animate e ogni effetto mostrato sulla mappa.

## Come si gioca
1. Nel **menu dei posti** scegli per ogni posto nome, Umano / IA (principiante, esperta, maestra) / Nessuno e lo Spirito.
2. Ogni turno: **Crescita** (scegli l'opzione, poi tocca il disco sulla traccia e la terra illuminata),
   **Carte Potere** (tocca le carte da giocare e conferma), **Poteri Veloci**, **Invasori**, **Poteri Lenti**.
3. Per usare un Potere tocca la carta giocata (o il Potere Innato) e poi la terra con il bordo luminoso.
4. Tieni premuta una carta (o passaci sopra col mouse) per vederla in grande; tocca la plancia per ingrandirla.
5. A fine partita puoi scaricare il **LOG** per addestrare la IA.

Camera: un dito trascina, due dita pizzicano (zoom), ruotano e inclinano; col mouse tasto sinistro, destro e rotella.

## Struttura
- `scripts/core/` motore delle regole a eventi (`Motore`, `Partita`, `Effetti`, `Stato`, `Dati`, `Disposizione`)
- `scripts/vista/` tavolo 3D, isole, miniature, acqua, animazioni
- `scripts/ui/` schermata di gioco, decisori (umano e IA), testi italiani
- `scripts/ia/` IA a simulazione
- `dati/` carte, Spiriti, mazzi, isole (contorni e adiacenze), caselle delle plance
- `tools/` estrazione dal modulo TTS, generazione isole, prove automatiche, catture, controllo glifi

## Prove
```
godot --headless --path . --script res://tools/verifica.gd          # tutti gli script compilano
godot --headless --path . --script res://tools/prova_partita.gd -- 8 2   # partite con sole IA
python3 tools/controlla_glifi.py                                      # nessun glifo mancante nei font
```

La pubblicazione su Pages parte solo a mano (Run workflow) o con un commit marcato `[pubblica]`.
