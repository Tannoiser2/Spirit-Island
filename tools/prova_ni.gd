extends SceneTree
## Nature Incarnate: Asburgo minerario a ogni livello, ogni Evento, ogni carta Flagello, ogni carta Paura
## e ogni Potere Maggiore in partite con sole IA.
func _partita(seme: int, opz: Dictionary) -> Partita:
	var spiriti := ["river_surges_in_sunlight", "keeper_of_the_forbidden_wilds"]
	var p := Partita.new()
	var o := {"espansioni": ["ni", "bc", "je"]}
	o.merge(opz, true)
	p.prepara(spiriti, ["A", "B"], seme, o)
	for sid in spiriti:
		p.decisori[sid] = Ia.new(1)
	return p


func _gioca(p: Partita, turni: int) -> void:
	for t in turni:
		if p.terminata:
			break
		await p.turno()
		p._controlla_fine()


func _initialize() -> void:
	Dati.carica()
	var quale: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "tutto"
	if quale in ["tutto", "avv"]:
		for lv in [0, 1, 2, 3, 4, 5, 6]:
			var p := _partita(700 + lv, {"avversario": "miniere", "livello": lv})
			var st := p.s()
			var mazzo := str(st.mazzo_invasori)
			await _gioca(p, 30)
			print("miniere %d paura %s mazzo %s esito %s/%s turni %d" % [lv, str(st.soglie_terrore), mazzo, st.vittoria, st.sconfitta, st.turno])
	if quale in ["tutto", "eventi"]:
		var n := 0
		for id in EventiNI.EVENTI.keys():
			var p := _partita(900 + n, {})
			var st := p.s()
			await _gioca(p, 2)
			if n % 2 == 1:
				st.isola_flagellata = true
			st.mazzo_eventi.erase(id)
			st.mazzo_eventi.push_front(id)
			await _gioca(p, 2)
			print("evento %s ok, esito %s/%s turno %d" % [id, st.vittoria, st.sconfitta, st.turno])
			n += 1
	if quale in ["tutto", "flagello"]:
		var n := 0
		for id in Stato.CARTE_FLAGELLO:
			if Stato.CARTE_FLAGELLO[id]["esp"] != "ni":
				continue
			var p := _partita(950 + n, {"carta_flagello": id})
			var st := p.s()
			await _gioca(p, 1)
			st.flagello_carta = 1
			p.m.aggiungi_flagello(st.terre_di_gioco()[3])
			await _gioca(p, 3)
			print("flagello %s girata=%s esito %s/%s turno %d carta=%s" % [id, st.isola_flagellata, st.vittoria, st.sconfitta, st.turno, st.carta_flagello])
			n += 1
	if quale in ["tutto", "paura"]:
		for c in Dati.paura:
			if c.get("espansione", "") != "ni":
				continue
			for l in [1, 2, 3]:
				var p := _partita(980 + l, {})
				var st := p.s()
				await _gioca(p, 3)
				await p.risolvi_paura(c["id"], l)
				await _gioca(p, 1)
				print("paura %s livello %d ok, esito %s/%s" % [c["id"], l, st.vittoria, st.sconfitta])
	if quale in ["tutto", "maggiori"]:
		var n := 0
		for c in Dati.poteri.values():
			if c.get("espansione", "") != "ni" or c["tipo"] != "maggiore":
				continue
			var p := _partita(1000 + n, {})
			var st := p.s()
			await _gioca(p, 2)
			for sid in st.ordine_spiriti:
				st.spiriti[sid]["mano"].append(c["id"])
				st.spiriti[sid]["energia"] = 12
			await _gioca(p, 3)
			var usata := false
			for sid in st.ordine_spiriti:
				usata = usata or c["id"] in st.spiriti[sid]["giocate"] or c["id"] in st.spiriti[sid]["scarti"]
			print("maggiore %s usata=%s esito %s/%s" % [c["id"], usata, st.vittoria, st.sconfitta])
			n += 1
	quit()
