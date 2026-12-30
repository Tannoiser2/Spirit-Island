extends SceneTree
## Allenatore della IA: gioca le partite di prova [inizio, inizio+quante) con i pesi dati e stampa il risultato.
## Uso: godot --headless -s tools/allena.gd -- '<pesi json>' inizio quante
## Le partite sono sempre le stesse per ogni numero: Spiriti, isole, seme e carta Flagello fissi.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	Dati.carica()
	Ia._pesi_caricati = true      # i pesi arrivano dalla riga di comando, non dal file
	Ia.imposta_pesi(JSON.parse_string(args[0]))
	var inizio := int(args[1])
	var quante := int(args[2])
	var base: Array = Dati.spiriti.keys().filter(func(k): return Dati.spiriti[k].get("espansione", "") == "")
	base.sort()
	for n in range(inizio, inizio + quante):
		var g := 1 if n % 4 != 3 else 2      # tre partite su quattro in solitario, una a due Spiriti
		var sp: Array = []
		for j in g:
			sp.append(base[(n * 3 + j * 5) % base.size()])
		var lettere: Array = []
		for j in g:
			lettere.append("ABCD"[(n + j) % 4])
		var p := Partita.new()
		seed(10000 + n)
		p.prepara(sp, lettere, 10000 + n, {"carta_flagello": ["downward_spiral", "memory_fades_to_dust"][n % 2]})
		for sid in sp:
			p.decisori[sid] = Ia.new(2)
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		var st := p.s()
		print("RIS %d %d %d %d" % [n, 1 if st.vittoria != "" else 0, st.turno, st.flagello_totale()])
	quit()
