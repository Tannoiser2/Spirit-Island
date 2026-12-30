extends SceneTree
## Partite con sole IA per ogni Avversario (livelli 0, 3, 6) e ogni Scenario: il motore deve reggere.
## Uso: godot --headless --path . --script res://tools/prova_sfide.gd
func _initialize() -> void:
	Dati.carica()
	var prove: Array = []
	for av in ["prussia", "inghilterra", "svezia", "francia"]:
		for lv in [0, 3, 6]:
			prove.append({"avversario": av, "livello": lv})
	for sc in ["blitz", "cuore_isola", "rituali", "insurrezione", "coste", "fiamma", "dimenticati", "invocazione", "furto", "fiume"]:
		prove.append({"scenario": sc})
	var i := 0
	for o in prove:
		var spiriti := ["river_surges_in_sunlight", "thunderspeaker"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 500 + i, o)
		for sid in spiriti:
			p.decisori[sid] = Ia.new(2)
		var mazzo := p.s().mazzo_invasori.size()
		var paura := p.s().mazzo_paura.size()
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		var st := p.s()
		print("%-40s mazzo inv %2d paura %2d  esito %s/%s  turni %d  rituali %d  imm %s" % [str(o), mazzo, paura, st.vittoria, st.sconfitta, st.turno, st.rituali, st.alta_immigrazione])
		i += 1
	quit()
