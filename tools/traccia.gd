extends SceneTree
func _initialize() -> void:
	Dati.carica()
	var sid := "river_surges_in_sunlight"
	var p := Partita.new()
	p.prepara([sid], ["A"], 1004)
	p.decisori[sid] = Ia.new(2)
	var st := p.s()
	print("mazzo inv ", st.mazzo_invasori, " slot C ", st.slot_costruisci, " E ", st.slot_esplora)
	var da := 0
	var limite := 0
	while not p.terminata and limite < 12:
		await p.turno()
		p._controlla_fine()
		limite += 1
		for ev in p.m.registro.slice(da):
			var d: Dictionary = ev["dati"]
			match ev["tipo"]:
				"FASE": print("== ", d.get("nome"), " ", d.get("terreni", ""), d.get("carta", ""))
				"AGGIUNGI": if d["tipo"] != "esploratore" or true: print("  + ", d["tipo"], " ", d["terra"], " da ", d.get("da", ""))
				"DISTRUGGI": print("  x ", d["tipo"], " ", d["terra"], " ", d.get("causa", ""))
				"FLAGELLO": print("  flagello rimasti ", d["carta_rimasti"])
				"MESSAGGIO": print("  > ", d.get("testo"), " ", d.get("carta", d.get("potere", "")), " ", d.get("bersaglio", ""))
				"SPOSTA": print("  ~ ", d["tipo"], " ", d["da"], "->", d["verso"])
				"DANNO": print("  ! danno ", d["terra"], " ", d["quantita"], " ", d.get("causa", ""))
				"ENERGIA": print("  energia ", d["totale"])
		da = p.m.registro.size()
	print("esito ", st.vittoria, st.sconfitta)
	quit()
