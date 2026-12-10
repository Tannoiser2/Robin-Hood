class_name Disposizione
extends RefCounted
## Dove stanno i pezzi sul tabellone (coordinate 0..1 sull'immagine), uguale per la vista 2D e 3D.
## Ogni elemento: {k: tipo, uv: Vector2, sp: spazio, ...}
## Tipi: mm_h, mm_r, rh_h, rh_r, sc, acc, acc_f, carro (t, riv), stato (st), favore, cil_rh, cil_sh,
##       prigione_mm, prigione_rh, usato, ponte, ri

const PASSO := 0.034

static func calcola(v: Dictionary, mostra_rh: bool) -> Array:
	var r := []
	var rh: Dictionary = v["rh"]
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		var d: Dictionary = v["sp"][id]
		var pezzi := []
		for i in int(d["acc"]):
			pezzi.append({"k": "acc_f" if (Mappa.is_foresta(id) or id == Mappa.OLLERTON) else "acc"})
		var h := int(d["h"])
		var rh_qui: bool = rh.get("dove", "") == id
		if rh_qui and not rh.get("nasc", true):
			pezzi.append({"k": "rh_r"})
		if rh_qui and rh.get("nasc", true):
			if mostra_rh:
				pezzi.append({"k": "rh_h"})
			else:
				h += 1
		for i in h:
			pezzi.append({"k": "mm_h"})
		for i in int(d["r"]):
			pezzi.append({"k": "mm_r"})
		for i in int(d["sc"]):
			pezzi.append({"k": "sc"})
		for i in d["carri"].size():
			var c: Dictionary = d["carri"][i]
			pezzi.append({"k": "carro", "t": c["t"], "riv": c["riv"], "i": i})
		var centro: Vector2 = Mappa.POS[id]["c"]
		var per_riga := 4 if id != Mappa.NOTT else 4
		var n := pezzi.size()
		var righe := int(ceil(n / float(per_riga)))
		for i in n:
			var riga := i / per_riga
			var col := i % per_riga
			var in_riga := mini(per_riga, n - riga * per_riga)
			var off := Vector2((col - (in_riga - 1) / 2.0) * PASSO, (riga - (righe - 1) / 2.0) * PASSO * 0.80)
			var p: Dictionary = pezzi[i]
			p["uv"] = centro + off
			p["sp"] = id
			r.append(p)
		if Mappa.is_comune(id) and d["st"] != "":
			r.append({"k": "stato", "st": d["st"], "uv": Mappa.POS[id]["m"], "sp": id})
	# Favore Reale
	r.append({"k": "favore", "uv": Vector2(Mappa.TRACCIATO_X, Mappa.TRACCIATO_Y[int(v["favore"])])})
	# Iniziativa
	var t: Dictionary = v.get("turno", {})
	var box: Dictionary = t.get("box", {})
	var messi := {}
	for b in box:
		r.append({"k": "cil_" + box[b], "uv": Mappa.INIZIATIVA[b]})
		messi[box[b]] = true
	var primo: String = v["primo"]
	var sec := "sh" if primo == "rh" else "rh"
	if not messi.has(primo):
		r.append({"k": "cil_" + primo, "uv": Mappa.IDONEO["primo"]})
	if not messi.has(sec):
		r.append({"k": "cil_" + sec, "uv": Mappa.IDONEO["secondo"]})
	# Prigione
	var np := int(v["prigione"])
	var tot := np + (1 if rh.get("dove", "") == "prigione" else 0)
	for i in tot:
		var k := "prigione_rh" if (i == 0 and rh.get("dove", "") == "prigione") else "prigione_mm"
		r.append({"k": k, "uv": Mappa.PRIGIONE + Vector2((i % 4 - 1.5) * PASSO, (i / 4) * PASSO * 0.8 + 0.035)})
	# Carri usati
	var u: Array = v["usati"]
	for i in u.size():
		r.append({"k": "usato", "t": u[i], "uv": Mappa.CARRI_USATI + Vector2((i % 3 - 1) * PASSO, (i / 3 - 0.5) * PASSO * 0.8)})
	if v["ponte"].size() == 2:
		var a: Vector2 = Mappa.POS[v["ponte"][0]]["c"]
		var b: Vector2 = Mappa.POS[v["ponte"][1]]["c"]
		r.append({"k": "ponte", "uv": (a + b) / 2.0})
	if v.has("ri_fase"):
		var fasi := ["disordini", "furbizia", "governo", "rischiera_sh", "reset"]
		var f: String = v["ri_fase"]
		var idx := fasi.find(f)
		if f == "prigione":
			idx = 1
		if f == "rischiera_rh":
			idx = 3
		if idx >= 0:
			r.append({"k": "ri", "uv": Mappa.ISPEZIONE[idx]})
	return r

## Lo spazio sotto il punto uv (o "").
static func spazio_in(uv: Vector2) -> String:
	var best := ""
	var bd := 0.075
	for id in Mappa.SPAZI:
		for k in ["c", "m"]:
			var d := uv.distance_to(Mappa.POS[id][k])
			if d < bd:
				bd = d
				best = id
	return best
