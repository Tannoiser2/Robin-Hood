extends SceneTree
func _init():
	var ok := true
	for p in ["res://scripts/mappa.gd", "res://scripts/gioco.gd", "res://scripts/ia.gd"] + Array(OS.get_cmdline_user_args()):
		var s = load(p)
		if s == null:
			print("FALLITO ", p)
			ok = false
	print("COMPILA OK" if ok else "COMPILA KO")
	quit()
