extends SceneTree
func _init():
	var g := Gioco.new()
	g.nuova(7)
	var ia := IA.new()
	for i in 12:
		var at: Dictionary = g.s["attesa"]
		var chi: String = at["chi"]
		var t0 := Time.get_ticks_msec()
		var cmd := ia.decidi(g, chi)
		print(at["tipo"], " ", chi, " ms=", Time.get_ticks_msec() - t0, " ", JSON.stringify(cmd).left(150))
		print("  err=", g.esegui(chi, cmd))
	quit()
