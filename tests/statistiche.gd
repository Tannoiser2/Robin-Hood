extends SceneTree
func _init():
	var ia := IA.new()
	var cont := {}
	var vinte := {"rh": 0, "sh": 0}
	for k in 6:
		var g := Gioco.new()
		g.nuova(3000 + k)
		var m := 0
		while not g.finita() and m < 700:
			var at: Dictionary = g.s["attesa"]
			var chi: String = at["chi"]
			var cmd := ia.decidi(g, chi)
			var key: String = chi + ":" + at["tipo"] + ":" + str(cmd.get("op", cmd.get("piano", cmd.get("g", cmd.get("opz", "")))))
			if at["tipo"] == "azione" and cmd.get("op", "") == "passa":
				key += ":" + str(cmd.get("box"))
			cont[key] = int(cont.get(key, 0)) + 1
			g.esegui(chi, cmd)
			m += 1
		vinte[g.s["fine"].get("v", "rh")] += 1
	var ks := cont.keys()
	ks.sort()
	for k in ks:
		print(k, " ", cont[k])
	print(vinte)
	quit()
