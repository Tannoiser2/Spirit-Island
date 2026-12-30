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
	if args.size() > 6:
		Ia.PESO_QUALITA = float(args[6])
	if args.size() > 7:
		Ia.PESO_PAURA = float(args[7])
	if args.size() > 8:
		Ia.COSTO_GIOCATA = float(args[8])
	if args.size() > 9:
		Ia.COMBO_CONGIUNTE = int(args[9])
	Dati.carica()
	var vinte := 0
	var tot := 0
	var turni := 0
	for sid in Dati.spiriti.keys():
		if Dati.spiriti[sid].get("espansione", "") != "":
			continue
		for i in n:
			var p := Partita.new()
			p.prepara([sid], ["ABCD"[(i + tot) % 4]], 500 + tot, {"carta_flagello": ["downward_spiral", "memory_fades_to_dust"][tot % 2]})
			p.decisori[sid] = Ia.new(forza)
			var limite := 0
			while not p.terminata and limite < 30:
				await p.turno()
				p._controlla_fine()
				limite += 1
			tot += 1
			turni += p.s().turno
			var st := p.s()
			var pres := 0
			for x in st.pezzi.values():
				if x["tipo"] == "presenza": pres += 1
			if args.size() > 5:
				print("%s T%d %s pres%d E/t%d G/t%d paura%d terrore%d fl%d edif%d" % [sid.left(14), st.turno, st.sconfitta + st.vittoria, pres, st.energia_per_turno(sid), st.giocate_per_turno(sid), st.paura_risolte, st.livello_terrore(), st.flagello_carta, _edifici(st)])
			if p.s().vittoria != "":
				vinte += 1
	print("VINTE %d / %d  turni medi %.1f" % [vinte, tot, float(turni) / tot])
	quit()


func _edifici(st: Stato) -> int:
	var n := 0
	for k in st.terre_di_gioco():
		n += st.conta(k, "villaggio") + st.conta(k, "citta")
	return n
