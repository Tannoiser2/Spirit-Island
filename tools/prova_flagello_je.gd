extends SceneTree
func _initialize() -> void:
	Dati.carica()
	for id in ["all_things_weaken", "invaders_find_the_land_to_their_liking", "power_corrodes_the_spirit", "strong_earth_shatters_slowly", "thriving_communities", "unnatural_proliferation", "untended_land_crumbles"]:
		var p := Partita.new()
		p.prepara(["river_surges_in_sunlight", "thunderspeaker"], ["A", "B"], 5, {"espansioni": ["je"], "carta_flagello": id})
		var st := p.s()
		st.flagello_carta = 1
		p.m.aggiungi_flagello("A5")
		var c1 := st.carta_flagello
		st.flagello_carta = 1
		p.m.aggiungi_flagello("A4")
		await p._effetti_isola_flagellata()
		print(id, " girata ", st.isola_flagellata, " carta ora ", st.carta_flagello, " (prima ", c1, ") riserva ", st.flagello_carta, " sconfitta '", st.sconfitta, "' paura/carta ", st.paura_per_carta)
	quit()
