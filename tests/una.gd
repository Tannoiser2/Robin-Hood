extends SceneTree
func _init():
	var seme := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1003
	var g := Gioco.new()
	g.nuova(seme)
	var ia := IA.new()
	var m := 0
	while not g.finita() and m < 600:
		var at: Dictionary = g.s["attesa"]
		var chi: String = at["chi"]
		var cmd := ia.decidi(g, chi)
		print("   >> ", chi, " ", at["tipo"], " ", JSON.stringify(cmd))
		var e := g.esegui(chi, cmd)
		if e != "": print("ERR ", e)
		m += 1
	for l in g.s["log"]:
		print(("[%s] " % l["c"]) + l["t"])
	quit()
