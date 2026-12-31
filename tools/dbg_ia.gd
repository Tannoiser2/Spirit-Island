extends SceneTree
## Diagnosi della IA: turno per turno, poteri usati coi bersagli, terre devastate, Flagello aggiunto.
func _initialize() -> void:
	Dati.carica()
	var args := OS.get_cmdline_user_args()
	var sp: Array = args[0].split(",") if args.size() > 0 else ["river_surges_in_sunlight"]
	var seme := int(args[1]) if args.size() > 1 else 901
	var p := Partita.new()
	var isole: Array = ["A", "B", "C", "D"].slice(0, sp.size())
	p.prepara(sp, isole, seme, {})
	for s in sp:
		p.decisori[s] = Ia.new(3)
	var st := p.s()
	var l := 0
	var da := 0
	while not p.terminata and l < 14:
		var dev := st.slot_devasta
		var cos := st.slot_costruisci
		await p.turno()
		p._controlla_fine()
		var reg: Array = p.m.registro
		var righe: Array = []
		for i in range(da, reg.size()):
			var e: Dictionary = reg[i]
			var d: Dictionary = e["dati"]
			if e["tipo"] == "MESSAGGIO" and d.get("testo", "") == "potere_usato":
				righe.append("  potere %s su %s" % [d["potere"], d["bersaglio"]])
			elif e["tipo"] == "AGGIUNGI" and d.get("tipo", "") == "flagello":
				righe.append("  FLAGELLO in %s" % d["terra"])
			elif e["tipo"] == "FASE":
				righe.append(" fase %s" % d.get("nome", ""))
		da = reg.size()
		print("T%d devasta %s costruisci %s | flag carta %d" % [st.turno - 1, Partita.terreni_carta(dev) if dev != "" else [], Partita.terreni_carta(cos) if cos != "" else [], st.flagello_carta])
		for r in righe:
			if not r.begins_with(" fase"):
				print(r)
		l += 1
	print(st.vittoria, "/", st.sconfitta)
	quit()
