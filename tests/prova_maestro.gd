extends SceneTree
## Prova del Maestro: consigli e commenti durante una partita IA contro IA, e lezioni della Scuola.
func _init():
	var ia := IA.new()
	ia.livello = 2
	var g := Gioco.new()
	g.nuova(77)
	var fatti := 0
	var t0 := Time.get_ticks_msec()
	var n := 0
	while not g.finita() and n < 400:
		n += 1
		var at: Dictionary = g.s["attesa"]
		if at.is_empty():
			break
		var chi: String = at["chi"]
		var cmd := ia.decidi(g, chi)
		if fatti < 14 and at["tipo"] in ["azione", "piano", "gesta", "viaggiatore", "carri"] and n % 3 == 0:
			fatti += 1
			var c := Maestro.consiglio(ia, g, chi)
			print("--- %s %s · consiglio: %s" % [chi, at["tipo"], c.get("mossa", "?")])
			for r in c.get("ragioni", []):
				print("    · ", r)
			var cands := ia.candidati(g, chi, 2)
			var altro: Dictionary = cands[-1] if not cands.is_empty() else cmd
			var k := Maestro.commenta(ia, g, chi, altro)
			print("    commento a «%s»: %s" % [Analisi.descrivi(g, chi, altro), k.get("voto", "-")])
			for r in k.get("testo", []):
				print("      > ", r)
		if g.esegui(chi, cmd) != "":
			for c2 in ia.candidati(g, chi, 2):
				if g.esegui(chi, c2) == "":
					break
	print("partita: ", g.s["fine"], " in ", Time.get_ticks_msec() - t0, " ms")
	# probabilità
	assert(absf(Analisi.prob_rapina(3, 2, false) - 4.0 / 6.0) < 0.01)
	assert(absf(Analisi.prob_rapina(3, 4, false) - 2.0 / 6.0) < 0.01)
	assert(absf(Analisi.prob_rapina(4, 4, false) - 3.0 / 6.0) < 0.01)
	assert(absf(Analisi.prob_rapina(1, 1, true) - 2.0 / 6.0) < 0.01)
	# totale = valutazione dell'IA
	var g2 := Gioco.new()
	g2.nuova(5)
	print("valuta == totale: ", is_equal_approx(ia.valuta(g2, "rh"), Analisi.totale(g2)))
	# Scuola
	for L in Scuola.LEZIONI:
		var gs := Scuola.situazione(L["stato"])
		var sub := gs.comuni_sottomessi()
		for o in L["opzioni"]:
			var c := gs.copia()
			Scuola.applica(c, o.get("dopo", {}))
			c.vista("sh")
		print("lezione %s: Sottomessi %d, Ispezione fra %d, favore %d" % [L["titolo"], sub, Analisi.carte_a_ispezione(gs), gs.s["favore"]])
	print("FINE PROVA MAESTRO")
	quit()
