extends SceneTree
func _init():
	var t := Tutorial.new()
	var g := t.prepara()
	var i := 0
	for p in Tutorial.PASSI:
		var at: Dictionary = g.s["attesa"]
		if at.is_empty() or at["chi"] != p["chi"] or at["tipo"] != p["tipo"]:
			print("PASSO %d (%s) atteso %s/%s ma in attesa %s/%s" % [i, p["titolo"], p["chi"], p["tipo"], at.get("chi",""), at.get("tipo","")])
			break
		var e := g.esegui(p["chi"], p["cmd"])
		if e != "":
			print("PASSO %d (%s) ERRORE: %s" % [i, p["titolo"], e])
			break
		i += 1
	print("passi eseguiti: ", i, "/", Tutorial.PASSI.size(), " ballata ", g.s["ballata"], " favore ", g.s["favore"], " attesa ", g.s["attesa"].get("tipo",""))
	for l in g.s["log"].slice(-60):
		print(l["t"])
	quit()
