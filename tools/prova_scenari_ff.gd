extends SceneTree
## Scenari di Feather & Flame: Il Grande Fiume, Furto Spregevole, Invocazione Elementale (partite con sole IA).
func _initialize() -> void:
	Dati.carica()
	var spiriti := ["river_surges_in_sunlight", "thunderspeaker", "lightning_s_swift_strike", "vital_strength_of_the_earth"]
	for scen in ["fiume", "furto", "invocazione"]:
		for i in 4:
			var n := 1 + i % 3
			var spl: Array = spiriti.slice(0, n)
			var q := Partita.new()
			q.prepara(spl, ["A", "B", "C", "D"].slice(0, n), 900 + i, {"espansioni": ["ff", "bc"], "scenario": scen})
			for x in spl:
				q.decisori[x] = Ia.new(2)
			var st := q.s()
			var extra := ""
			if scen == "invocazione":
				extra = "spigoli %d" % st.spigoli.size()
			var l := 0
			while not q.terminata and l < 30:
				await q.turno()
				q._controlla_fine()
				l += 1
			match scen:
				"fiume": extra = "fuggiti %d" % st.fiume_fuggiti
				"furto": extra = "ladri in gioco %d riserva %d" % [st.pezzi.values().filter(func(x): return x["tipo"] == "ladro").size(), st.ladri_riserva.size()]
				"invocazione": extra += " segnalini %s" % str(st.elementi_spigoli.values())
			print("%s %d spiriti %d esito %s/%s turni %d %s" % [scen, i, n, st.vittoria, st.sconfitta, st.turno, extra])
	quit()
