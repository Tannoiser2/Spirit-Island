extends SceneTree
## Banco di prova della IA: N partite in solitario per ogni Spirito base. Uso: -- [partite per spirito] [forza] [peso_presenza]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 1
	var forza := int(args[1]) if args.size() > 1 else 2
	if args.size() > 4:
		Ia.PESO_PRESENZA = float(args[2])
		Ia.PESO_ENERGIA = float(args[3])
		Ia.PESO_GIOCATE = float(args[4])
	Dati.carica()
	var vinte := 0
	var tot := 0
	var turni := 0
	for sid in Dati.spiriti.keys():
		if Dati.spiriti[sid].get("espansione", "") != "":
			continue
		for i in n:
			var p := Partita.new()
			p.prepara([sid], ["ABCD"[(i + tot) % 4]], 500 + tot, {"carta_flagello": "downward_spiral"})
			p.decisori[sid] = Ia.new(forza)
			var limite := 0
			while not p.terminata and limite < 30:
				await p.turno()
				p._controlla_fine()
				limite += 1
			tot += 1
			turni += p.s().turno
			if p.s().vittoria != "":
				vinte += 1
	print("VINTE %d / %d  turni medi %.1f" % [vinte, tot, float(turni) / tot])
	quit()
