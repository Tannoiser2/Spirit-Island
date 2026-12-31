extends SceneTree
## Diagnosi dell'IA: turno per turno Flagello, Presenze, Energia, carte giocate e Invasori.
func _initialize() -> void:
	Dati.carica()
	var spiriti := ["river_surges_in_sunlight", "lightning_s_swift_strike"]
	var p := Partita.new()
	p.prepara(spiriti, ["A", "B"], 1200, {"espansioni": []})
	for sid in spiriti:
		p.decisori[sid] = Ia.new(2)
	var st := p.s()
	var giocate := {}
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		Ia._carica_pesi()
		Ia.imposta_pesi(JSON.parse_string(args[0]))
	p.m.evento_applicato.connect(func(e):
		if e.tipo == Evento.Tipo.MESSAGGIO and e.dati.get("testo", "") == "potere_usato":
			var pz: Array = st.invasori_in(e.dati.get("bersaglio", "")) if st.terre.has(e.dati.get("bersaglio", "")) else []
			print("   ", e.dati.get("spirito", "").substr(0, 5), " ", e.dati.get("potere", ""), " -> ", e.dati.get("bersaglio", ""), " inv ", pz.map(func(x): return x["tipo"].substr(0, 3)))
		if e.tipo == Evento.Tipo.FASE:
			print("  fase ", e.dati.get("nome", ""), " ", e.dati.get("terreni", ""))
			if e.dati.get("nome", "") in ["devasta", "carte"]:
				var dv: Array = Partita.terreni_carta(st.slot_devasta) if st.slot_devasta != "" else []
				for k in st.terre_di_gioco():
					if p._corrisponde_terreno(k, dv) and st.ha_invasori(k):
						var vic := []
						for sid in st.ordine_spiriti:
							vic.append(sid.substr(0, 3) + str(st.terre_con_presenza(sid).map(func(x): return x)))
						print("     minacciata ", k, " ", st.invasori_in(k).map(func(x): return x["tipo"].substr(0, 3)), " dahan ", st.conta(k, "dahan"), " dif ", st.difese.get(k, 0))
				if e.dati.get("nome", "") == "carte":
					for sid in st.ordine_spiriti:
						print("     ", sid.substr(0, 5), " presenze ", st.terre_con_presenza(sid), " mano ", st.spiriti[sid]["mano"])
		if e.tipo == Evento.Tipo.AGGIUNGI and e.dati.get("tipo", "") == "flagello":
			print("   FLAGELLO in ", e.dati.get("terra", ""))
		if e.tipo == Evento.Tipo.MESSAGGIO and e.dati.get("testo", "") == "carta_giocata":
			var sd: String = e.dati.get("spirito", "")
			giocate[sd] = giocate.get(sd, []) + [e.dati.get("carta", "")])
	var l := 0
	while not p.terminata and l < 15:
		giocate.clear()
		var fl0 := st.flagello_totale()
		await p.turno()
		p._controlla_fine()
		var inv := 0
		var ed := 0
		for k in st.terre_di_gioco():
			inv += st.invasori_in(k).size()
			ed += st.conta_tipi(k, ["villaggio", "citta"])
		var riga := "t%d flagello carta %d (tolti %d) inv %d edifici %d paura %d/%d" % [st.turno, st.flagello_carta, fl0 - st.flagello_totale(), inv, ed, st.paura, st.paura_risolte]
		for sid in spiriti:
			var sp: Dictionary = st.spiriti[sid]
			riga += " | %s pres %d E %d mano %d gioc %s" % [sid.substr(0, 5), st.presenze_sull_isola(sid), sp["energia"], sp["mano"].size(), str(giocate.get(sid, []))]
		print(riga)
		l += 1
	print(st.vittoria, "/", st.sconfitta)
	quit()
