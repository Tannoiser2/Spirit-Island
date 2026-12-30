extends SceneTree
## Feather & Flame: carte Paura a ogni livello, Poteri unici del Cuore dell'Incendio, partite con sole IA.
func _initialize() -> void:
	Dati.carica()
	var errori := 0
	for id in ["angry_mobs", "communities_in_disarray", "depopulation", "mimic_the_dahan", "spreading_timidity"]:
		for lv in [1, 2, 3]:
			var p := Partita.new()
			p.prepara(["heart_of_the_wildfire", "thunderspeaker"], ["A", "B"], 40 + lv, {"espansioni": ["ff"]})
			for sid in p.s().ordine_spiriti:
				p.decisori[sid] = Ia.new(2)
			var prima := p.s().pezzi.size()
			await p.risolvi_paura(id, lv)
			print("paura %s L%d pezzi %d -> %d" % [id, lv, prima, p.s().pezzi.size()])
	for c in ["asphyxiating_smoke", "flame_s_fury", "flash_fires", "threatening_flames"]:
		var p := Partita.new()
		p.prepara(["heart_of_the_wildfire"], ["A"], 7, {"espansioni": ["ff"]})
		var st := p.s()
		var pot: Dictionary = Dati.poteri[c]
		var b: Array = p.bersagli_validi("heart_of_the_wildfire", pot)
		print("carta %s bersagli %d" % [c, b.size()])
		if not b.is_empty():
			var ef := p.crea_effetti("heart_of_the_wildfire", pot, b[0])
			ef.esegui_carta(pot)
	var vinte := 0
	for i in 6:
		var sp := ["heart_of_the_wildfire"] if i % 2 == 0 else ["heart_of_the_wildfire", "river_surges_in_sunlight"]
		var p := Partita.new()
		p.prepara(sp, ["A", "B"].slice(0, sp.size()), 300 + i, {"espansioni": ["ff", "bc"]})
		for sid in sp:
			p.decisori[sid] = Ia.new(2)
		var st := p.s()
		print("  inizio: presenze cuore %d, flagello isola %d" % [st.terre_di_gioco().reduce(func(a, k): return a + st.presenza_di("heart_of_the_wildfire", k), 0), st.terre_di_gioco().reduce(func(a, k): return a + st.conta(k, "flagello"), 0)])
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		if st.vittoria != "":
			vinte += 1
		print("partita %d spiriti %d esito %s/%s turni %d fuoco tracce %s" % [i, sp.size(), st.vittoria, st.sconfitta, st.turno, str(st.elementi_tracce("heart_of_the_wildfire"))])
	print("vinte ", vinte, "/6")
	quit()
