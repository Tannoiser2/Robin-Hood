extends SceneTree
## Partite automatiche IA contro IA: controlla che si arrivi sempre in fondo senza errori.
func _init():
	var n := int(OS.get_environment("PARTITE")) if OS.get_environment("PARTITE") != "" else 4
	var vinte := {"rh": 0, "sh": 0}
	var ia := IA.new()
	var t0 := Time.get_ticks_msec()
	for k in n:
		var g := Gioco.new()
		g.nuova(1000 + k)
		var mosse := 0
		var errori := 0
		while not g.finita() and mosse < 600:
			var at: Dictionary = g.s["attesa"]
			if at.is_empty():
				g.avanza()
				continue
			var chi: String = at["chi"]
			var cmd := ia.decidi(g, chi)
			var err := g.esegui(chi, cmd)
			if err != "":
				errori += 1
				print("ERRORE [%s %s]: %s  cmd=%s" % [chi, at["tipo"], err, cmd])
				# ripiego: primo candidato valido
				var ok := false
				for c in ia.candidati(g, chi, 2):
					if g.esegui(chi, c) == "":
						ok = true
						break
				if not ok:
					print("BLOCCATO: ", at)
					break
			mosse += 1
		if g.finita():
			vinte[g.s["fine"]["v"]] += 1
		print("partita %d: %s, favore %d, ballata %d, mosse %d, errori %d — %s" % [k, g.s["fine"].get("v", "?"), g.s["favore"], g.s["ballata"], mosse, errori, g.s["fine"].get("motivo", "")])
	print("vittorie ", vinte, " tempo medio s ", (Time.get_ticks_msec() - t0) / 1000.0 / n)
	quit()
