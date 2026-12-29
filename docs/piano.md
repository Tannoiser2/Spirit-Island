# Piano di lavoro — Spirit Island (gioco base)

## Fatto
- Estrazione dal modulo TTS di Ender: 36 Poteri Minori, 22 Maggiori, 15 Paura (+ divisori Terrore),
  15 carte Invasore, 3 Avversari (Inghilterra, Prussia, Svezia), 4 Scenari, isole A-D, 8 Spiriti (plance e Poteri unici).
- Isole A-D ricostruite in 3D dalle plance originali: contorni delle terre, terreno, adiacenze, costa, pezzi di preparazione
  (`dati/isole_base.json`, generato da `tools/genera_isole.py`).
- Motore puro a eventi primitivi: preparazione, Esplorazione, Costruzione, Devastazione (Difesa, Flagello e cascata,
  danno ai Dahan e contrattacco, Paura da Villaggi e Città).
- Vista 3D: terre in rilievo con la grafica delle plance, mare animato, miniature provvisorie riconoscibili,
  animazioni (sbarco a piedi dalla costa, costruzione, crollo, caduta, danno, Flagello, inondazione dalla costa).
- Camera con tocco iPad (trascina, pizzica, ruota nel verso delle dita, inclina) e mouse.

## Prossimi passi
1. Turno completo: Crescita, Presenza dalle plance, Energia, Poteri veloci/lenti, carte Invasore e Paura, vittoria/sconfitta.
2. Dati delle carte (costo, velocità, gittata, bersaglio, elementi, effetti) e testo italiano.
3. Catalogo effetti per elemento + effetti speciali per le carte scenografiche.
4. Più plance (2-4 giocatori), Avversari e Scenari del base.
5. Miniature Meshy (una per tipo) con animazioni.
6. GUI a tema: carte come comandi, plancia Spirito, menu dei posti, IA, LOG, replay continuo.
7. Regolamento illustrato e tutorial passo passo.
