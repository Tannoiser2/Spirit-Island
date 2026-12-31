extends SceneTree
## Aspetti: ogni innato degli Aspetti eseguito a mano e partite con sole IA (da soli e in due).
## Uso: godot --headless --path . -s tools/prova_aspetti.gd -- [id aspetto ...]
func _initialize() -> void:
	Dati.carica()
	var lista: Array = OS.get_cmdline_user_args()
	if lista.is_empty():
		lista = Dati.aspetti.keys()
	var esp := ["bc", "ff", "je", "hz", "ni"]
	for aid in lista:
		var a: Dictionary = Dati.aspetti[aid]
		var sid: String = a["spirito"]
		var compagno := "thunderspeaker" if sid != "thunderspeaker" else "river_surges_in_sunlight"
		# innati e carte uniche eseguiti direttamente, con tutti gli elementi
		var p := Partita.new()
		p.prepara([sid, compagno], ["A", "B"], 9, {"espansioni": esp, "aspetti": {sid: aid}})
		var st0 := p.s()
		for e in Stato.ELEMENTI:
			st0.spiriti[sid]["elementi_extra"][e] = 6
		for inn in Dati.spiriti[sid]["innati"]:
			var b: Array = p.bersagli_validi(sid, inn)
			if b.is_empty():
				print("  innato %s: nessun bersaglio" % inn.get("nome", ""))
				continue
			var ef := p.crea_effetti(sid, inn, b[0])
			ef.esegui_innato(inn)
			print("  innato %s bersagli %d" % [inn.get("nome", ""), b.size()])
		for c in Dati.spiriti[sid]["carte_uniche"]:
			var pot: Dictionary = Dati.poteri[c]
			var b2: Array = p.bersagli_validi(sid, pot)
			if not b2.is_empty():
				var ef2 := p.crea_effetti(sid, pot, b2[0])
				ef2.esegui_carta(pot)
		for i in 2:
			var spl: Array = [sid] if i == 0 else [sid, compagno]
			var q := Partita.new()
			q.prepara(spl, ["A", "B"].slice(0, spl.size()), 700 + i, {"espansioni": esp, "aspetti": {sid: aid}})
			for x in spl:
				q.decisori[x] = Ia.new(2)
			var st := q.s()
			var l := 0
			while not q.terminata and l < 30:
				await q.turno()
				q._controlla_fine()
				l += 1
			print("%s (%s) partita %d esito %s/%s turni %d presenze %d" % [aid, sid, i, st.vittoria, st.sconfitta, st.turno, st.presenze_sull_isola(sid)])
	Dati.applica_aspetti()
	quit()
