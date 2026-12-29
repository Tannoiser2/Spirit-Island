extends SceneTree
## Confronto: Spirito che non gioca carte (solo Crescita) contro la IA.
class Nulla:
	extends Ia
	func scegli_carte_da_giocare(_p, _sid): return []
	func scegli_potere(_p, _sid, _d): return null

func _initialize() -> void:
	Dati.carica()
	var spiriti := Dati.spiriti.keys()
	for tipo in ["nulla", "ia3"]:
		var turni := 0
		var vinte := 0
		var casc := 0
		for i in 8:
			var sid: String = spiriti[i % spiriti.size()]
			var p := Partita.new()
			p.prepara([sid], ["ABCD"[i % 4]], 1000 + i)
			p.decisori[sid] = Nulla.new(3) if tipo == "nulla" else Ia.new(3)
			var n := 0
			while not p.terminata and n < 30:
				await p.turno()
				p._controlla_fine()
				n += 1
			turni += p.s().turno
			if p.s().vittoria != "": vinte += 1
			for ev in p.m.registro:
				if ev["tipo"] == "EFFETTO" and ev["dati"]["nome"] == "cascata_flagello": casc += 1
		print(tipo, " turni medi ", turni / 8.0, " vittorie ", vinte, " cascate ", casc)
	quit()
