extends SceneTree
## Seconda Ondata: una partita, il salvataggio, poi l'ondata 2 e la 3 con Spiriti nuovi (sole IA).
func _initialize() -> void:
	Dati.carica()
	var gruppi := [["river_surges_in_sunlight", "thunderspeaker"], ["vital_strength_of_the_earth", "lightning_s_swift_strike"],
		["a_spread_of_rampant_green", "shadows_flicker_like_flame"]]
	var ondata := {}
	for g in 3:
		var p := Partita.new()
		var opz := {"avversario": "prussia", "livello": 1, "espansioni": ["bc"]}
		if not ondata.is_empty():
			opz["scenario"] = "seconda_ondata"
			opz["ondata"] = ondata
		p.prepara(gruppi[g], ["A", "B"] if ondata.is_empty() else ondata["lettere"], 500 + g, opz)
		for sid in gruppi[g]:
			p.decisori[sid] = Ia.new(2)
		var st := p.s()
		var conta := func(t): return st.terre_di_gioco().reduce(func(a, k): return a + st.conta(k, t), 0)
		print("ondata %d  livello %d  flagello carta %d  dopo giro %d  dahan %d  flagello isola %d  villaggi %d  aiuti %s" % [maxi(1, st.ondata), p.livello_avv, st.flagello_carta, st.flagello_dopo_giro, conta.call("dahan"), conta.call("flagello"), conta.call("villaggio"), str(st.assistenza)])
		var usati_aiuti := st.assistenza.size()
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		print("   esito %s/%s turni %d  aiuti usati %d" % [st.vittoria, st.sconfitta, st.turno, usati_aiuti - st.assistenza.size()])
		ondata = JSON.parse_string(JSON.stringify(p.dati_seconda_ondata()))
		print("   salvata: ondata %d, %d pezzi, flagellata %s, avanzato %d, aiuti %s" % [ondata["ondata"], ondata["pezzi"].size(), ondata["flagellata"], ondata["flagello_avanzato"], str(ondata["assistenza"])])
	quit()
