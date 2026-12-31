class_name Decisori
extends RefCounted
## Decisori per i posti: Umano (interfaccia) e IA "visibile" (aspetta le animazioni,
## così chi guarda segue la partita). Hanno gli stessi metodi chiamati da Partita.


class Umano:
	extends RefCounted
	var g   # nodo Gioco

	func _init(gioco) -> void:
		g = gioco

	func scegli_crescita(_p, sid, opzioni):
		await g.attendi_animazioni()
		return await g.chiedi_crescita(sid, opzioni)

	func scegli_presenza(_p, sid, origini, terre):
		await g.attendi_animazioni()
		return await g.chiedi_presenza(sid, origini, terre)

	func scegli_tipo_carta(_p, sid):
		await g.attendi_animazioni()
		return await g.chiedi_tipo_carta(sid)

	func scegli_tra_carte(_p, sid, carte):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, carte, "Scegli il Potere da tenere")

	## Il Destino si Compie: scelta dei Poteri del Destino e guadagno dal Destino.
	func scegli_per_destino(_p, sid, carte, gia):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, carte, "Il tuo Destino: tieni un Potere (%d di 10 scelti)" % (gia.size() + 1))

	func scegli_dal_destino(_p, sid, carte):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, carte, "Prendi un Potere dal tuo Destino")

	func scegli_carta_da_dimenticare(p, sid):
		await g.attendi_animazioni()
		var sp: Dictionary = p.s().spiriti[sid]
		return await g.chiedi_carta(sid, sp["mano"] + sp["scarti"], "Scegli un Potere da dimenticare")

	func scegli_protezione(p, sid, terre):
		await g.attendi_animazioni()
		var testi: Array = terre.map(func(k): return "Disegno di Protezione in %s (%d Energia)" % [g._nome_bersaglio(k), p.costo_protezione(k)])
		testi.append("Non ora")
		var i: int = await g.chiedi_tra_testi(sid, "Custodire le Coste: giochi una carta coperta?", testi)
		return terre[i] if i < terre.size() else ""

	func scegli_fiamma(p, sid, terre):
		await g.attendi_animazioni()
		var testi: Array = terre.map(func(k): return "Rituale in %s" % g._nome_bersaglio(k))
		testi.append("Non ora")
		var i: int = await g.chiedi_tra_testi(sid, "Rituale della Fiamma Distruttrice: Dimentichi una carta di Fuoco?", testi)
		return terre[i] if i < terre.size() else ""

	func scegli_carta_di_fuoco(_p, sid, carte):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, carte, "Scegli la carta di Fuoco da dimenticare")

	func scegli_carta_coperta(p, sid):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, p.s().spiriti[sid]["mano"], "Scegli la carta da giocare coperta")

	func scegli_spigolo(p, sid, opzioni):
		await g.attendi_animazioni()
		var st = p.s()
		var testi: Array = opzioni.map(func(o): return "%s tra %s (%d Energia)" % [String(o[0]).capitalize(), ScenariFF.descrivi_spigolo(st, st.spigoli[int(o[1])]), int(o[2])])
		testi.append("Non ora")
		return await g.chiedi_tra_testi(sid, "Invocazione Elementale: metti un segnalino Elemento su uno spigolo?", testi)

	func scegli_vie(_p, sid, coppie):
		await g.attendi_animazioni()
		var testi: Array = coppie.map(func(c): return "Collega %s e %s" % [g._nome_bersaglio(c[1]), g._nome_bersaglio(c[2])])
		testi.append("Lascia le vie come sono")
		return await g.chiedi_tra_testi(sid, "Aprire le Vie: quali due tue terre diventano adiacenti?", testi)

	func scegli_carta_da_scartare(p, sid):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, p.s().spiriti[sid]["mano"], "Scegli una carta Potere da scartare")

	func scegli_carta_da_recuperare(p, sid):
		await g.attendi_animazioni()
		return await g.chiedi_carta(sid, p.s().spiriti[sid]["scarti"], "Scegli la carta da recuperare")

	func scegli_carte_da_giocare(_p, sid):
		await g.attendi_animazioni()
		return await g.chiedi_carte_da_giocare(sid)

	func scegli_potere(_p, sid, disp):
		await g.attendi_animazioni()
		return await g.chiedi_potere(sid, disp)

	func scegli_bersaglio(_p, sid, voce, bersagli):
		await g.attendi_animazioni()
		return await g.chiedi_bersaglio(sid, voce, bersagli)

	func scegli_opzione(p, sid, voce, b, n):
		await g.attendi_animazioni()
		return await g.chiedi_opzione(sid, p.dati_potere(sid, voce), n)

	func scegli_tra_testi(_p, sid, titolo, testi):
		await g.attendi_animazioni()
		return await g.chiedi_tra_testi(sid, titolo, testi)

	## Spingi / Raduna / terra di una carta Paura: tocca una delle terre illuminate.
	func scegli_terra(_p, sid, terre, testo):
		await g.attendi_animazioni()
		return await g.chiedi_terra(sid, terre, testo)


class IaVisibile:
	extends RefCounted
	var g
	var ia: Ia

	func _init(gioco, forza: int) -> void:
		g = gioco
		ia = Ia.new(forza)

	func _pausa():
		await g.attendi_animazioni()
		await g.get_tree().create_timer(0.25 / maxf(0.1, g.tavolo.velocita)).timeout

	func scegli_crescita(p, sid, opzioni):
		await _pausa()
		return ia.scegli_crescita(p, sid, opzioni)

	func scegli_presenza(p, sid, origini, terre):
		await _pausa()
		return ia.scegli_presenza(p, sid, origini, terre)

	func pianifica(p, sid):
		ia.pianifica(p, sid)

	func scegli_tipo_carta(p, sid):
		return ia.scegli_tipo_carta(p, sid)

	func scegli_tra_carte(p, sid, carte):
		return ia.scegli_tra_carte(p, sid, carte)

	func scegli_carta_da_dimenticare(p, sid):
		return ia.scegli_carta_da_dimenticare(p, sid)

	func scegli_carta_da_recuperare(p, sid):
		return ia.scegli_carta_da_recuperare(p, sid)

	func scegli_carta_da_scartare(p, sid):
		return ia.scegli_carta_da_scartare(p, sid)

	func scegli_protezione(p, sid, terre):
		await _pausa()
		return ia.scegli_protezione(p, sid, terre)

	func scegli_carta_coperta(p, sid):
		return ia.scegli_carta_coperta(p, sid)

	func scegli_fiamma(p, sid, terre):
		await _pausa()
		return ia.scegli_fiamma(p, sid, terre)

	func scegli_carta_di_fuoco(p, sid, carte):
		return ia.scegli_carta_di_fuoco(p, sid, carte)

	func scegli_carte_da_giocare(p, sid):
		await _pausa()
		return ia.scegli_carte_da_giocare(p, sid)

	func scegli_potere(p, sid, disp):
		await _pausa()
		return ia.scegli_potere(p, sid, disp)

	func scegli_bersaglio(p, sid, voce, bersagli):
		return ia.scegli_bersaglio(p, sid, voce, bersagli)

	func scegli_opzione(p, sid, voce, b, n):
		return ia.scegli_opzione(p, sid, voce, b, n)
