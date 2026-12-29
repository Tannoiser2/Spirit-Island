extends SceneTree
## Partita a quattro Spiriti su quattro plance (adiacenze fra plance) con sole IA.
func _initialize() -> void:
	Dati.carica()
	var p := Partita.new()
	p.prepara(["thunderspeaker", "vital_strength_of_the_earth", "river_surges_in_sunlight", "shadows_flicker_like_flame"], ["A", "B", "C", "D"], 77)
	for sid in p.s().ordine_spiriti:
		p.decisori[sid] = Ia.new(1)
	var ponti := 0
	for k in p.s().terre.keys():
		for a in p.s().terre[k]["adiacenti"]:
			if a.substr(0, 1) != k.substr(0, 1):
				ponti += 1
	print("adiacenze fra plance: ", ponti / 2, "  ponti", ponti)
	var n := 0
	while not p.terminata and n < 30:
		await p.turno()
		p._controlla_fine()
		n += 1
	print("esito ", p.s().vittoria, p.s().sconfitta, " turni ", p.s().turno, " eventi ", p.m.registro.size())
	quit()
