extends SceneTree
## Fotografie dell'interfaccia (serve un display: xvfb-run). Uso:
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . -s res://tests/schermata.gd -- <scenario> <file.png> [larghezza altezza]
var m
func _init():
	call_deferred("_via")

func _via():
	var a := OS.get_cmdline_user_args()
	var scen: String = a[0] if a.size() > 0 else "partita"
	var out: String = a[1] if a.size() > 1 else "/tmp/s.png"
	if a.size() > 3:
		root.size = Vector2i(int(a[2]), int(a[3]))
		DisplayServer.window_set_size(Vector2i(int(a[2]), int(a[3])))
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await _attendi(20)
	match scen:
		"menu":
			pass
		"partita", "piano", "3d", "evento", "ia":
			m._nuova({"rh": "locale", "sh": "ia"}, 77)
			await _attendi(10)
			m.manda({"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"})
			await _attendi(10)
			if scen == "piano" or scen == "3d":
				m.manda({"op": "pd"})
				await _attendi(5)
				m._spazio_toccato("shire")
				m._spazio_toccato("remston")
				await _attendi(5)
			if scen == "evento":
				m.manda({"op": "evento"})
				await _attendi(5)
			if scen == "3d":
				m._cambia_vista()
			if scen == "ia":
				m.umani = {"rh": "ia", "sh": "ia"}
				m._prossimo()
				await create_timer(20).timeout
		"tutorial":
			m._avvia_tutorial()
			await _attendi(10)
		"tutorial_dev":
			m._avvia_tutorial()
			await _attendi(10)
			m.manda({"pos": {"shire": 2, "southwell": 1, "remston": 0}, "rh": "shire"})
			await _attendi(10)
		"scuola", "scuola_esito":
			Scuola.apri(m)
			await _attendi(10)
			if scen == "scuola_esito":
				m.scuola._scegli(m, 1)
				await _attendi(5)
				m._ricostruisci()
		"consiglio":
			m._nuova({"rh": "locale", "sh": "ia"}, 77)
			await _attendi(10)
			m.manda({"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"})
			await _attendi(10)
			m.manda({"op": "pd"})
			await _attendi(5)
			m.manda({"piano": "recluta", "spazi": ["shire", "remston"], "det": {"shire": "mm", "remston": "mm"}})
			await create_timer(6).timeout
			await _attendi(10)
		"regole":
			Regolamento.apri(m)
		"sceriffo":
			m._nuova({"rh": "ia", "sh": "locale"}, 78)
			await create_timer(4).timeout
	await _attendi(30)
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("salvata ", out, " ", img.get_size())
	quit()

func _attendi(n: int) -> void:
	for i in n:
		await process_frame
