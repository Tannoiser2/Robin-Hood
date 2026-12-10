extends SceneTree
## Gioca partite intere passando dall'interfaccia: a ogni decisione costruisce il pannello del
## lato di turno (2D e 3D alternati) e poi manda la mossa dell'IA. Serve un display (xvfb-run).
func _init():
	call_deferred("_via")

func _via():
	var m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var ia := IA.new()
	var tipi := {}
	for k in 2:
		m._nuova({"rh": "locale", "sh": "locale"}, 500 + k)
		var n := 0
		while not m.g.finita() and n < 400:
			var at: Dictionary = m.g.s["attesa"]
			if at.is_empty():
				break
			m.ultimo_chi = at["chi"]
			if n % 7 == 0:
				m._cambia_vista()
			m._costruisci_pannello()
			# simula qualche tocco sulla mappa
			for id in ["shire", "remston", "nottingham"]:
				m._spazio_toccato(id)
			m._costruisci_pannello()
			await process_frame
			tipi[at["tipo"]] = int(tipi.get(at["tipo"], 0)) + 1
			m.sel = {}
			m.picker = {}
			m.manda(ia.decidi(m.g, at["chi"]))
			n += 1
		print("partita ", k, " finita: ", m.g.finita(), " mosse ", n)
	print("tipi di decisione visti: ", tipi)
	m._replay()
	await create_timer(2).timeout
	Regolamento.apri(m)
	await process_frame
	quit()
