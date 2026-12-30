extends SceneTree
## Partite con sole IA nello scenario Custodire le Coste (Branch & Claw).
func _initialize() -> void:
	Dati.carica()
	var vinte := 0
	for i in 6:
		var spiriti := ["river_surges_in_sunlight", "lightning_s_swift_strike"] if i % 2 else ["vital_strength_of_the_earth"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"].slice(0, spiriti.size()), 900 + i, {"scenario": "dimenticati", "espansioni": ["bc"]})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		var st := p.s()
		var pr := 0
		var coste := 0
		var coperte := 0
		for k in st.terre_di_gioco():
			pr += st.conta(k, "protezione")
			if st.terre[k]["costiera"]:
				coste += 1
				coperte += mini(1, st.conta(k, "protezione"))
		if st.vittoria != "":
			vinte += 1
		print("  reliquie trovate: ", st.reliquie_trovate, " nascoste rimaste ", st.reliquie.size())
		print("dimenticati %d spiriti %d esito %s/%s turni %d terrore %d protezioni %d coste coperte %d/%d" % [i, spiriti.size(), st.vittoria, st.sconfitta, st.turno, st.livello_terrore(), pr, coperte, coste])
	print("vinte ", vinte, "/6")
	quit()
