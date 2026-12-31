extends SceneTree
## Partite con sole IA contro gli Avversari di Jagged Earth (Asburgo, Russia) a ogni livello.
func _initialize() -> void:
	Dati.carica()
	for av in ["asburgo", "russia"]:
		for lv in [0, 1, 2, 3, 4, 5, 6]:
			var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
			var p := Partita.new()
			p.prepara(spiriti, ["A", "B"], 800 + lv, {"avversario": av, "livello": lv, "espansioni": ["je", "bc"]})
			for sid in spiriti:
				p.decisori[sid] = Ia.new(1)
			var st := p.s()
			var paura := st.mazzo_paura.size()
			var mazzo := st.mazzo_invasori.size()
			var limite := 0
			while not p.terminata and limite < 30:
				await p.turno()
				p._controlla_fine()
				limite += 1
			print("%s %d paura %d mazzo %d esito %s/%s turni %d irreparabili %d bestie_scheda %d" % [av, lv, paura, mazzo, st.vittoria, st.sconfitta, st.turno, st.danni_irreparabili, st.bestie_scheda])
	quit()
