class_name Evento
extends RefCounted
## Evento primitivo: l'unico modo in cui lo stato di gioco cambia.
## La vista 3D anima ogni evento; il replay rigioca la stessa sequenza.

enum Tipo {
	AGGIUNGI,   # dati: id, tipo, terra, [da], [spirito]
	RIMUOVI,    # dati: id   (tolto senza distruzione, es. riportato nella scatola)
	SPOSTA,     # dati: id, da, verso
	DANNO,      # dati: terra, quantita, [bersaglio_id]
	DISTRUGGI,  # dati: id, [causa]
	DIFESA,     # dati: terra, valore
	PAURA,      # dati: quantita, totale
	FLAGELLO,   # dati: carta_rimasti  (flagello preso dalla carta Flagello)
	ENERGIA,    # dati: spirito, quantita, totale
	FASE,       # dati: nome, [terreno]
	EFFETTO,    # dati: nome, terra, [elementi]  (solo visivo: inondazione, fuoco...)
	MESSAGGIO,  # dati: testo
}

var tipo: int
var dati: Dictionary


func _init(t: int, d: Dictionary = {}) -> void:
	tipo = t
	dati = d


func nome_tipo() -> String:
	return Tipo.keys()[tipo]


func a_dizionario() -> Dictionary:
	return {"tipo": nome_tipo(), "dati": dati}
