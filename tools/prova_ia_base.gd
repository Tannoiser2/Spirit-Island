extends SceneTree
## Calibrazione dell'IA: partite con sole IA, argomenti: espansioni separate da virgola (o «base»), numero partite, forza.
func _initialize() -> void:
	Dati.carica()
	var args := OS.get_cmdline_user_args()
	var esp: Array = [] if args.size() == 0 or args[0] == "base" else Array(args[0].split(","))
	var n := int(args[1]) if args.size() > 1 else 6
	var forza := int(args[2]) if args.size() > 2 else 2
	if args.size() > 3:
		Ia._carica_pesi()
		Ia.imposta_pesi(JSON.parse_string(args[3]))
	var vinte := 0
	for i in n:
		var spiriti := ["river_surges_in_sunlight", "lightning_s_swift_strike"]
		var p := Partita.new()
		p.prepara(spiriti, ["A", "B"], (int(args[4]) if args.size() > 4 else 1200) + i, {"espansioni": esp})
		for sid in spiriti:
			p.decisori[sid] = Ia.new(forza)
		var st := p.s()
		var l := 0
		while not p.terminata and l < 30:
			await p.turno()
			p._controlla_fine()
			l += 1
		if st.vittoria != "":
			vinte += 1
		print("partita %d: %s/%s turni %d flagello_carta %d paura %d carte_paura %d" % [i, st.vittoria, st.sconfitta, st.turno, st.flagello_carta, st.paura, st.paura_usate.size()])
	print("vinte %d su %d" % [vinte, n])
	quit()
