extends SceneTree
## Partite con sole IA contro la Francia a ogni livello, con Branch & Claw attivo.
func _initialize() -> void:
	Dati.carica()
	for lv in [0, 1, 2, 3, 4, 5, 6]:
		var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], 700 + lv, {"avversario": "francia", "livello": lv, "espansioni": ["bc"]})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(1)
		var paura := p.s().mazzo_paura.size()
		print("  mazzo eventi: ", p.s().mazzo_eventi.slice(0, 5))
		p.m.evento_applicato.connect(func(e): if e.tipo == Evento.Tipo.MESSAGGIO and e.dati.get("carta", "") == Eventi.RIVOLTA: print("  RIVOLTA turno ", p.s().turno, ": ", e.dati.get("corpo","").left(50)))
		var villaggi0 := 0
		for k in p.s().terre_di_gioco():
			villaggi0 += p.s().conta(k, "villaggio")
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		var st := p.s()
		print("francia %d paura %d villaggi iniziali %d esito %s/%s turni %d flagello in attesa %d" % [lv, paura, villaggi0, st.vittoria, st.sconfitta, st.turno, st.flagello_francia])
	quit()
