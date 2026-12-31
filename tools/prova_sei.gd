extends SceneTree
## Jagged Earth: partite a 5 e 6 Spiriti (plance A-F), adiacenze fra plance e sovrapposizioni.
func _initialize() -> void:
	Dati.carica()
	var tutti := ["river_surges_in_sunlight", "lightning_s_swift_strike", "vital_strength_of_the_earth", "shadows_flicker_like_flame", "thunderspeaker", "ocean_s_hungry_grasp"]
	for n in [5, 6]:
		var spiriti := tutti.slice(0, n)
		var isole := ["A", "B", "C", "D", "E", "F"].slice(0, n)
		var p := Partita.new()
		p.prepara(spiriti, isole, 1000 + n, {"espansioni": ["je"]})
		var st := p.s()
		# terre di plance diverse confinanti
		var tra := 0
		for k in st.terre_di_gioco():
			for a in st.terre[k]["adiacenti"]:
				if st.terre[a]["isola"] != st.terre[k]["isola"]:
					tra += 1
		print("%d plance: confini fra plance %d" % [n, tra / 2])
		var xfs := Disposizione.trasformazioni(n)
		for i in n:
			for j in range(i + 1, n):
				for t in Dati.isole[isole[i]]["terre"]:
					if int(t["n"]) == 0:
						continue
					var pa := Disposizione.poligono(Dati.isole, isole[i], int(t["n"]), xfs[i])
					for u in Dati.isole[isole[j]]["terre"]:
						if int(u["n"]) == 0:
							continue
						var pb := Disposizione.poligono(Dati.isole, isole[j], int(u["n"]), xfs[j])
						var inter := Geometry2D.intersect_polygons(pa, pb)
						var area := 0.0
						for q in inter:
							var aa := 0.0
							for z in q.size():
								aa += q[z].cross(q[(z + 1) % q.size()])
							area += abs(aa) / 2.0
						if area > 0.002:
							print("  sovrapposte %s%d e %s%d: %.4f" % [isole[i], int(t["n"]), isole[j], int(u["n"]), area])
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		print("%d spiriti: esito %s/%s turni %d" % [n, st.vittoria, st.sconfitta, st.turno])
	quit()
