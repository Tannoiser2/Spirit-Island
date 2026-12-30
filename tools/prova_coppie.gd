extends SceneTree
## Banco di prova della IA a più Spiriti. Uso: -- [partite] [giocatori] [forza]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 8
	var g := int(args[1]) if args.size() > 1 else 2
	var forza := int(args[2]) if args.size() > 2 else 2
	Dati.carica()
	if args.size() > 3:
		Ia.COORDINA = args[3] == "1"
	if args.size() > 4:
		Ia.PESO_MINACCIA = float(args[4])
	if args.size() > 5:
		Ia.PESO_SCOPERTE = float(args[5])
	var base: Array = Dati.spiriti.keys().filter(func(k): return Dati.spiriti[k].get("espansione", "") == "")
	var vinte := 0
	var turni := 0
	for i in n:
		var sp: Array = []
		for j in g:
			sp.append(base[(i * g + j * 3) % base.size()])
		var p := Partita.new()
		p.prepara(sp, ["A", "B", "C", "D"].slice(0, g), 900 + i, {"carta_flagello": ["downward_spiral", "memory_fades_to_dust"][i % 2]})
		for sid in sp:
			p.decisori[sid] = Ia.new(forza)
		var l := 0
		while not p.terminata and l < 30:
			await p.turno(); p._controlla_fine(); l += 1
		turni += p.s().turno
		if p.s().vittoria != "": vinte += 1
		print(sp.map(func(x): return x.left(10)), " T", p.s().turno, " ", p.s().sconfitta, p.s().vittoria, " fl", p.s().flagello_carta)
	print("COPPIE VINTE %d / %d turni medi %.1f" % [vinte, n, float(turni) / n])
	quit()
