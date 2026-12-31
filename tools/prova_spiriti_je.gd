extends SceneTree
## Spiriti di Jagged Earth: carte uniche e partite con sole IA (da soli e con un compagno).
func _initialize() -> void:
	Dati.carica()
	var lista: Array = OS.get_cmdline_user_args()
	if lista.is_empty():
		lista = Dati.spiriti.keys().filter(func(k): return Dati.spiriti[k].get("espansione", "") == "je")
	for sid in lista:
		for c in Dati.spiriti[sid]["carte_uniche"]:
			var p := Partita.new()
			p.prepara([sid, "thunderspeaker"], ["A", "B"], 9, {"espansioni": ["je", "bc", "hz", "ni"]})
			var pot: Dictionary = Dati.poteri[c]
			var b: Array = p.bersagli_validi(sid, pot)
			if not b.is_empty():
				var ef := p.crea_effetti(sid, pot, b[0])
				ef.esegui_carta(pot)
				if not ef.non_automatizzati.is_empty():
					print("NON AUTOMATIZZATO ", c, ef.non_automatizzati)
			print("carta %s bersagli %d" % [c, b.size()])
		for i in 4:
			var spl: Array = [sid] if i % 2 == 0 else [sid, "river_surges_in_sunlight"]
			var q := Partita.new()
			q.prepara(spl, ["A", "B"].slice(0, spl.size()), 600 + i, {"espansioni": ["je", "bc", "hz", "ni"]})
			for x in spl:
				q.decisori[x] = Ia.new(2)
			var st := q.s()
			var l := 0
			while not q.terminata and l < 30:
				await q.turno()
				q._controlla_fine()
				l += 1
			print("%s partita %d spiriti %d esito %s/%s turni %d presenze %d terre %s" % [sid, i, spl.size(), st.vittoria, st.sconfitta, st.turno, st.presenze_sull_isola(sid), str(st.terre_con_presenza(sid))])
	quit()
