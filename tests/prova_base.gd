extends SceneTree
func _init():
	var g := Gioco.new()
	g.nuova(42, {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"})
	g.avanza()
	print(g.s["attesa"])
	print(g.s["mazzo"])
	quit()
