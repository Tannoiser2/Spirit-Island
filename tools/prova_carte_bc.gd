extends SceneTree
## Esegue ogni carta Potere e Paura di Branch & Claw su una terra piena di pezzi: niente errori, niente parti mancanti.
func _initialize() -> void:
	Dati.carica()
	var spiriti := ["keeper_of_the_forbidden_wilds", "sharp_fangs_behind_the_leaves"]
	var mancanti := {}
	var n := 0
	for cid in Dati.poteri:
		var c: Dictionary = Dati.poteri[cid]
		if c.get("espansione", "") != "bc":
			continue
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 11, {"espansioni": ["bc"]})
		var st := p.s()
		var k := "A3"
		for t in ["citta", "villaggio", "villaggio", "esploratore", "esploratore", "dahan", "bestia", "malattia", "selvaggio", "flagello"]:
			p.m.aggiungi(t, k)
		p.m.aggiungi("presenza", k, "", spiriti[0])
		p.m.aggiungi("presenza", k, "", spiriti[0])
		st.spiriti[spiriti[0]]["energia"] = 10
		for e in ["sole", "luna", "fuoco", "aria", "acqua", "terra", "pianta", "animale"]:
			st.spiriti[spiriti[0]]["elementi_extra"][e] = 5
		var ef := Effetti.new(p.m, spiriti[0])
		if c.get("gittata") == null:
			ef.bersaglio_spirito = spiriti[1]
		else:
			ef.terra = k
		ef.esegui_carta(c)
		for x in ef.non_automatizzati:
			mancanti[cid + ":" + str(x)] = true
		n += 1
	for c in Dati.paura:
		if c.get("espansione", "") != "bc":
			continue
		for lv in [1, 2, 3]:
			var p := Partita.new()
			p.prepara(spiriti, ["A", "B"], 12, {"espansioni": ["bc"]})
			for sid in spiriti:
				p.decisori[sid] = Ia.new(1)
			await p.risolvi_paura(c["id"], lv)
		n += 1
	print("carte provate ", n, " parti mancanti ", mancanti.keys())
	quit()
