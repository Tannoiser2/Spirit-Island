extends SceneTree
## Prova delle scelte manuali (Spingi, Raduna, carte Paura): un finto giocatore umano
## sceglie a caso fra le terre proposte; il resto lo decide l'IA.

class FintoUmano extends Ia:
	var chiamate := 0
	var testi := {}
	func scegli_terra(_p, _sid, terre: Array, testo: String) -> String:
		chiamate += 1
		testi[testo.split(":")[0]] = true
		assert(not terre.is_empty())
		return terre[randi() % terre.size()]


func _initialize() -> void:
	Dati.carica()
	var totale := 0
	for i in 8:
		var sid: String = Dati.spiriti.keys()[i]
		var p := Partita.new()
		p.prepara([sid], ["ABCD"[i % 4]], 2000 + i)
		var u := FintoUmano.new(2)
		p.decisori[sid] = u
		var limite := 0
		while not p.terminata and limite < 30:
			await p.turno()
			p._controlla_fine()
			limite += 1
		totale += u.chiamate
		print("%-34s turni %2d  scelte chieste %3d  %s" % [sid, p.s().turno, u.chiamate, u.testi.keys().slice(0, 4)])
	print("scelte totali ", totale)
	quit()
