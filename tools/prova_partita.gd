extends SceneTree
## Partite automatiche con sole IA: controlla che il motore regga e misura i risultati.
## Uso: godot --headless --path . --script res://tools/prova_partita.gd -- [partite] [forza]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 8
	var forza := int(args[1]) if args.size() > 1 else 2
	Dati.carica()
	var spiriti := Dati.spiriti.keys()
	var esiti := {}
	var turni := 0
	for i in n:
		var sid: String = spiriti[i % spiriti.size()]
		var p := Partita.new()
		p.prepara([sid], ["ABCD"[i % 4]], 1000 + i)
		p.decisori[sid] = Ia.new(forza)
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		var st := p.s()
		var e := "%s/%s" % [st.vittoria, st.sconfitta]
		esiti[e] = esiti.get(e, 0) + 1
		turni += st.turno
		var non_auto := {}
		for ev in p.m.registro:
			if ev["dati"].get("testo", "") == "effetto_non_automatizzato":
				non_auto[ev["dati"]["parte"]] = true
		print("%-34s isola %s  esito %-18s turni %2d  paura risolte %d  flagello carta %d  eventi %d %s" % [sid, "ABCD"[i % 4], e, st.turno, st.paura_risolte, st.flagello_carta, p.m.registro.size(), non_auto.keys()])
	print("ESITI ", esiti, "  turni medi ", float(turni) / n)
	quit()
