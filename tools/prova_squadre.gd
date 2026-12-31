extends SceneTree
## IA in squadra: partite con 2-4 Spiriti scelti a caso (base ed espansioni). Uso: -- partite forza spiriti [tematica]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 6
	var forza := int(args[1]) if args.size() > 1 else 3
	var k := int(args[2]) if args.size() > 2 else 2
	var tem := args.size() > 3 and args[3] == "t"
	Dati.carica()
	if args.size() > 5 and args[5] != "":
		Ia.imposta_pesi(JSON.parse_string(args[5]))
	var esp: Array = [] if args.size() > 4 and args[4] == "base" else ["bc", "je", "ni"]
	var tutti: Array = Dati.spiriti.keys().filter(func(s): return Dati.spiriti[s].get("espansione", "") in ([""] if esp.is_empty() else ["", "bc", "je", "ni", "ff", "hz"]))
	var vinte := 0
	var cause := {}
	for i in n:
		seed(900 + i)
		tutti.shuffle()
		var sp: Array = tutti.slice(0, k)
		var isole: Array = Disposizione.TEMATICHE[k] if tem else ["A", "B", "C", "D"].slice(0, k)
		var p := Partita.new()
		p.prepara(sp, isole, 900 + i, {"espansioni": esp + ([] if esp.is_empty() else ["ff", "hz"])})
		for s in sp:
			p.decisori[s] = Ia.new(forza)
		var l := 0
		var girata := -1
		var traccia: Array = []
		while not p.terminata and l < 20:
			await p.turno()
			p._controlla_fine()
			if girata < 0 and p.s().isola_flagellata:
				girata = p.s().turno
			traccia.append("%d/%d" % [p.s().flagello_totale(), p.s().pezzi.values().filter(func(x): return x["tipo"] == "flagello").size()])
			l += 1
		var st := p.s()
		if st.vittoria != "":
			vinte += 1
		var c: String = st.vittoria if st.vittoria != "" else st.sconfitta
		cause[c] = cause.get(c, 0) + 1
		print("%s: %s turni %d  carta %s girata al turno %d  flagello carta/isola %s" % [sp, c, st.turno, st.carta_flagello, girata, " ".join(traccia)])
	print("VINTE %d / %d  %s" % [vinte, n, cause])
	quit()
