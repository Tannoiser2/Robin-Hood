class_name IA
extends RefCounted
## Intelligenza artificiale per entrambi i lati.
##
## Per ogni decisione genera le mosse candidate, le prova su una copia della partita (risolvendo le
## proprie sotto-decisioni con la stessa logica, a profondità ridotta) e tiene quella con la
## valutazione migliore. Lo Sceriffo non conosce la posizione di Robin Hood Nascosto: lavora su copie
## in cui Robin Hood è ricollocato a caso fra i pezzi Nascosti (determinizzazione).
##
## La valutazione segue i consigli strategici raccolti in rete (BGA, The Players' Aid, schede dei
## giocatori): Favore Reale prima di tutto; Comuni Sottomessi in vista dell'Ispezione; Accampamenti
## (soprattutto in Foresta) per Robin; Carri vicini a Nottingham e Robin in Prigione per lo Sceriffo;
## Scagnozzi a guardia di Nottingham; niente Allegri Compari Rivelati accanto agli Scagnozzi; valore
## dell'iniziativa (essere Primo Disponibile alla carta successiva).

const RH := "rh"
const SH := "sh"

var livello := 2   ## 1 = facile, 2 = normale, 3 = esperto
var _seme := 12345

func _rnd(n: int) -> int:
	_seme = (_seme * 1103515245 + 12345) % 2147483648
	return int(_seme / 65536) % maxi(1, n)

# =============================================================================
# Ingresso
# =============================================================================

## Sceglie il comando per la decisione in attesa di 'chi'.
func decidi(g: Gioco, chi: String) -> Dictionary:
	_seme = int(g.s.get("seq", 0)) * 7919 + 17
	var base := g
	if chi == SH:
		base = determinizza(g)
	var r := _migliore(base, chi, 0)
	return r.get("cmd", {})

## Copia della partita in cui Robin Hood Nascosto è messo a caso fra i pezzi Nascosti.
func determinizza(g: Gioco) -> Gioco:
	var c := g.copia()
	if not (c.rh_sulla_mappa() and c.s["rh"]["nasc"]):
		return c
	var vero: String = c.s["rh"]["dove"]
	var pesi := []
	var tot := 0
	for id in Mappa.SPAZI:
		var n := c.nascosti(id)
		if n > 0:
			# un po' più probabile nelle Foreste e dove la banda è numerosa
			var w := n * (3 if Mappa.is_foresta(id) else 2)
			pesi.append([id, w])
			tot += w
	var k := _rnd(tot)
	var scelto := vero
	for p in pesi:
		k -= p[1]
		if k < 0:
			scelto = p[0]
			break
	if scelto != vero and int(c.s["sp"][scelto]["h"]) > 0:
		c.s["sp"][scelto]["h"] -= 1
		c.s["sp"][vero]["h"] += 1
		c.s["rh"]["dove"] = scelto
	return c

func _migliore(g: Gioco, chi: String, prof: int) -> Dictionary:
	var cand := candidati(g, chi, prof)
	if cand.is_empty():
		return {}
	if cand.size() == 1 and prof > 0:
		return {"cmd": cand[0], "v": 0.0}
	var best := {}
	var bv := -INF
	var limite := 70 if prof == 0 else 14
	if livello == 3:
		limite = 110 if prof == 0 else 22
	if livello == 1:
		limite = 10 if prof == 0 else 5
	if cand.size() > limite:
		cand = cand.slice(0, limite)
	for cmd in cand:
		var v := _prova(g, chi, cmd, prof)
		if livello == 1:
			v += float(_rnd(1000)) / 100.0
		if v > bv:
			bv = v
			best = {"cmd": cmd, "v": v}
	return best

func _prova(g: Gioco, chi: String, cmd: Dictionary, prof: int) -> float:
	var campioni := 1
	if _casuale(g, cmd):
		campioni = (5 if livello == 3 else 3) if prof == 0 and livello >= 2 else 2
	var somma := 0.0
	for k in campioni:
		var c := g.copia()
		c.s["seme"] = (int(c.s["seme"]) + k * 7777 + 1) % 2147483648
		var err := c.esegui(chi, cmd)
		if err != "":
			return -INF
		var passi := 0
		while not c.finita() and not c.s["attesa"].is_empty() and c.s["attesa"]["chi"] == chi and passi < 6:
			passi += 1
			var sub: Dictionary
			if prof < 1:
				sub = _migliore(c, chi, prof + 1).get("cmd", {})
			else:
				var cc := candidati(c, chi, 2)
				sub = cc[0] if not cc.is_empty() else {}
			if sub.is_empty() or c.esegui(chi, sub) != "":
				break
		somma += valuta(c, chi)
	return somma / campioni

func _casuale(g: Gioco, cmd: Dictionary) -> bool:
	var t: String = g.s["attesa"].get("tipo", "")
	if t == "viaggiatore":
		return true
	if cmd.get("piano", "") in ["rapina", "pattuglia"] or cmd.get("op", "") in ["singolo", "pd"]:
		return true
	return false

# =============================================================================
# Valutazione (positiva = buona per 'chi')
# =============================================================================

func valuta(g: Gioco, chi: String) -> float:
	var v := _valuta_rh(g)
	return v if chi == RH else -v

func _valuta_rh(g: Gioco) -> float:
	var s := g.s
	if not s["fine"].is_empty():
		return 1000.0 if s["fine"]["v"] == RH else -1000.0
	var v := 0.0
	var f := int(s["favore"])
	v += f * 12.0
	if f >= 4:
		v += 8.0
	if f <= -4:
		v -= 8.0
	# proiezione dei Disordini
	var sub := g.comuni_sottomessi()
	var spinta := -1 if sub >= 5 else (1 if sub >= 3 else (2 if sub >= 1 else 3))
	var vic := 0.55 + 0.1 * _vicinanza_ispezione(g)
	v += spinta * 9.0 * vic
	if sub == 5:
		v -= 2.0
	if sub == 4:
		v += 2.0
	# Accampamenti
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		var a := int(s["sp"][id]["acc"])
		if a > 0:
			v += a * (4.5 if (Mappa.is_foresta(id) or id == Mappa.OLLERTON) else 3.5)
			if g.sc(id) > g.mm(id) and id != Mappa.OLLERTON:
				v -= a * 1.5
	# banda
	for id in Mappa.SPAZI:
		var d: Dictionary = s["sp"][id]
		var scg := g.sc(id)
		v += int(d["h"]) * 1.6 + int(d["r"]) * 0.9
		if int(d["r"]) > 0 and scg > 0:
			var div := 2 if g.is_riv(id) else 1
			v -= minf(int(d["r"]), float(scg / div)) * 1.4
		# Comuni In Rivolta tenuti dalla banda
		if g.is_riv(id) and g.mm(id) >= scg:
			v += 1.5
		if g.is_sub(id) and Mappa.is_comune(id):
			if g.mm(id) > 0 and g.mm(id) >= scg:
				v += 1.8
			elif scg > g.mm(id):
				v -= 1.6 + minf(scg - g.mm(id), 2) * 0.4
		# Scagnozzi
		v -= minf(scg, 4) * 0.35
		if id == Mappa.NOTT:
			v -= minf(scg, 3) * 0.4
			if scg == 0:
				v += 2.0
		if g.is_riv(id) and scg > g.mm(id):
			v -= 2.0
		# minaccia di Cattura sui Rivelati vicini
		if g.rivelati(id) > 0 and scg == 0:
			for vv in g.vicini(id, false):
				if g.sc(vv) >= 2:
					v -= 0.5 * g.rivelati(id)
					break
		# Carri
		for c in d["carri"]:
			var passi := Mappa.passi_strada(id)
			var val := 2.5 if c["t"] == "tal" else (3.5 if c["t"] == "tri" else 1.5)
			var minaccia := 1.0 - (0.35 if g.nascosti(id) > 0 else 0.0)
			v -= val * minaccia * (1.0 / (0.6 + passi * 0.5))
	# Robin Hood
	var rd: String = s["rh"]["dove"]
	if rd == "prigione":
		v -= 7.0
	elif rd == "disp":
		v -= 2.5
	elif rd == "fuori":
		v -= 10.0
	elif rd in Mappa.SPAZI:
		if not s["rh"]["nasc"]:
			v -= 1.0
			if g.sc(rd) > 0:
				v -= 3.5
		else:
			v += 1.0
	v -= int(s["prigione"]) * 0.9
	v += int(s["disp"]["mm"]) * 0.25
	# Scellini
	v += _utilita_soldi(int(s["soldi"]["rh"]), 0.75, 9)
	v -= _utilita_soldi(int(s["soldi"]["sh"]), 0.38, 12)
	# iniziativa
	if s["attesa"].get("tipo", "") == "azione":
		pass
	elif s["primo"] == RH:
		v += 1.2
	else:
		v -= 1.2
	# Vittime (Regina Eleonora, Un ladro qualunque)
	v -= s["viagg"]["vittime"].size() * 0.3
	return v

func _utilita_soldi(n: int, peso: float, soglia: int) -> float:
	if n <= soglia:
		return n * peso
	return soglia * peso + (n - soglia) * peso * 0.4

## 0 = lontana, 1 = imminente (carte giocate nella Ballata).
func _vicinanza_ispezione(g: Gioco) -> float:
	var m: Array = g.s["mazzo"]
	for i in m.size():
		if int(m[i]) >= 30:
			return clampf(1.0 - i / 7.0, 0.0, 1.0)
	return 1.0

# =============================================================================
# Candidati
# =============================================================================

func candidati(g: Gioco, chi: String, prof: int) -> Array:
	var at: Dictionary = g.s["attesa"]
	if at.is_empty() or at["chi"] != chi:
		return []
	match at["tipo"]:
		"piazzamento":
			return [
				{"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"},
				{"pos": {"shire": 1, "remston": 2}, "rh": "southwell"},
				{"pos": {"shire": 1, "southwell": 2}, "rh": "remston"},
				{"pos": {"shire": 2, "southwell": 1}, "rh": "southwell"},
			]
		"carri":
			return _cand_carri(g, at)
		"azione":
			return _cand_azione(g, chi, at)
		"piano":
			return _cand_piano(g, chi, at, prof)
		"gesta":
			return _cand_gesta(g, chi, at)
		"viaggiatore":
			var tv := Gioco.viaggiatore(int(at["carta"]))
			var l := [{"opz": "u"}]
			if tv.has("s_testo") and (tv["tipo"] != "richard" or int(g.s["soldi"][RH]) >= 3):
				l.append({"opz": "s"})
			return l
		"evento":
			var l := _cand_evento(g, chi, at["campi"])
			var buoni := []
			for c in l:
				if g.copia().esegui(chi, c) == "":
					buoni.append(c)
			return buoni if not buoni.is_empty() else l
		"ev_scelta":
			if at.get("pioggia", false):
				return [{"op": "soldi"}, {"op": "piano"}]
			var l := _cand_evento(g, chi, at["campi"])
			l.append({"p": {}})
			return l
		"rischiera_sh":
			return _cand_rischiera_sh(g)
		"rischiera_rh":
			return _cand_rischiera_rh(g)
	return []

func _cand_carri(g: Gioco, at: Dictionary) -> Array:
	var carri := g.carri_sulla_mappa()
	var n := int(at["n"])
	# preferisci i carri più vicini a Nottingham e quelli minacciati
	carri.sort_custom(func(a, b): return Mappa.passi_strada(a["sp"]) < Mappa.passi_strada(b["sp"]))
	var r := []
	var combos := []
	if n == 1:
		for c in carri:
			combos.append([c])
	else:
		for i in carri.size():
			for j in range(i + 1, carri.size()):
				combos.append([carri[i], carri[j]])
	for co in combos.slice(0, 8):
		var m1 := []
		var m2 := []
		for c in co:
			m1.append({"sp": c["sp"], "i": c["i"], "scorta": g.sc(c["sp"]) > 0})
			m2.append({"sp": c["sp"], "i": c["i"], "scorta": false})
		r.append({"mosse": m1})
		r.append({"mosse": m2})
	return r

func _cand_azione(g: Gioco, chi: String, at: Dictionary) -> Array:
	var r := []
	var box: Array = at["box"]
	if "evento" in box and g.evento_giocabile(chi):
		r.append({"op": "evento"})
	if "pd" in box and g.ha_piano_possibile(chi, false):
		r.append({"op": "pd"})
	if "singolo" in box and g.ha_piano_possibile(chi, true):
		r.append({"op": "singolo"})
	for b in box:
		r.append({"op": "passa", "box": b})
	return r

# --- Piani -------------------------------------------------------------------

func _cand_piano(g: Gioco, chi: String, at: Dictionary, prof: int) -> Array:
	var r := []
	var mx := int(at.get("max", 3))
	var gratis := bool(at.get("gratis", false))
	for pi in at["piani"]:
		var spazi := g.spazi_piano(chi, pi, at)
		if spazi.is_empty():
			continue
		var costo := 0 if gratis else g.costo_piano(pi)
		var soldi := int(g.s["soldi"][chi])
		var cap := mx
		if costo > 0:
			cap = mini(mx, soldi / costo)
		if cap <= 0:
			continue
		var singoli := _singoli_piano(g, chi, pi, spazi)
		# valuta i singoli e combina i migliori
		var punteggi := []
		for c in singoli:
			var cmd := {"piano": pi, "spazi": c["spazi"], "det": c["det"]}
			var vv := _prova_veloce(g, chi, cmd) if prof == 0 else 0.0
			punteggi.append([vv, c])
		punteggi.sort_custom(func(a, b): return a[0] > b[0])
		var top := punteggi.slice(0, 5 if prof == 0 else 3)
		for t in top:
			r.append({"piano": pi, "spazi": t[1]["spazi"], "det": t[1]["det"]})
		if cap >= 2:
			for i in top.size():
				for j in range(i + 1, top.size()):
					var u = _unisci(pi, top[i][1], top[j][1])
					if u != null:
						r.append(u)
						if cap >= 3:
							for k in range(j + 1, top.size()):
								var u3 = _unisci(pi, u, top[k][1])
								if u3 != null:
									r.append(u3)
	if at.get("opz", false):
		r.append({"salta": true})
	return r

func _prova_veloce(g: Gioco, chi: String, cmd: Dictionary) -> float:
	var c := g.copia()
	if c.esegui(chi, cmd) != "":
		return -INF
	# risolvi subito eventuali scelte di viaggiatore
	var passi := 0
	while not c.finita() and not c.s["attesa"].is_empty() and c.s["attesa"]["chi"] == chi and c.s["attesa"]["tipo"] == "viaggiatore" and passi < 4:
		passi += 1
		c.esegui(chi, {"opz": "u"})
	return valuta(c, chi)

func _unisci(pi: String, a, b):
	if a == null or b == null:
		return null
	var sa: Array = a["spazi"]
	var sb: Array = b["spazi"]
	for x in sb:
		if x in sa:
			return null
	var det: Dictionary = a["det"].duplicate(true)
	if pi in ["furtivo", "pattuglia"]:
		var ma: Array = det.get("mosse", []).duplicate(true)
		# niente doppio uso dello stesso spazio d'origine né di Robin Hood
		for m in b["det"].get("mosse", []):
			for m2 in ma:
				if m2["da"] == m["da"] or (m2.get("rh", false) and m.get("rh", false)):
					return null
				if pi == "pattuglia" and m2["a"] == m["a"]:
					return null
			ma.append(m)
		det["mosse"] = ma
	else:
		for k in b["det"]:
			det[k] = b["det"][k]
	return {"piano": pi, "spazi": sa + sb, "det": det}

## Opzioni a uno spazio per ciascun Piano.
func _singoli_piano(g: Gioco, chi: String, pi: String, spazi: Array) -> Array:
	var r := []
	match pi:
		"recluta":
			for id in spazi:
				var d: Dictionary = g.s["sp"][id]
				if int(d["acc"]) > 0 and g.rivelati(id) > 1:
					r.append({"spazi": [id], "det": {id: "nascondi"}})
				if int(d["acc"]) < g.capienza_acc(id) and int(g.s["disp"]["acc"]) > 0 and int(d["h"]) + int(d["r"]) > 0:
					r.append({"spazi": [id], "det": {id: "campo"}})
				if int(g.s["disp"]["mm"]) > 0:
					r.append({"spazi": [id], "det": {id: "mm"}})
		"furtivo":
			for da in spazi:
				var comuni := int(g.s["sp"][da]["h"]) + int(g.s["sp"][da]["r"])
				var con_rh := g.rh_in(da)
				for a in g.vicini(da, true):
					if comuni > 0:
						r.append({"spazi": [da], "det": {"mosse": [{"da": da, "a": a, "n": comuni, "rh": false}]}})
						if comuni > 1:
							r.append({"spazi": [da], "det": {"mosse": [{"da": da, "a": a, "n": 1, "rh": false}]}})
						if int(g.s["sp"][da]["r"]) > 0 and int(g.s["sp"][da]["r"]) < comuni:
							r.append({"spazi": [da], "det": {"mosse": [{"da": da, "a": a, "n": int(g.s["sp"][da]["r"]), "rh": false}]}})
					if con_rh:
						r.append({"spazi": [da], "det": {"mosse": [{"da": da, "a": a, "n": 0, "rh": true}]}})
						if comuni > 0:
							r.append({"spazi": [da], "det": {"mosse": [{"da": da, "a": a, "n": comuni, "rh": true}]}})
		"rapina":
			for id in spazi:
				var h := int(g.s["sp"][id]["h"])
				var bers := []
				if not g.s["viagg"]["mazzo"].is_empty() or not g.s["viagg"]["scarti"].is_empty():
					bers.append({"b": "viaggiatore", "ci": 0})
				for i in g.s["sp"][id]["carri"].size():
					bers.append({"b": "carro", "ci": i})
				if id == Mappa.NOTT and int(g.s["soldi"][SH]) > 0:
					bers.append({"b": "tesoro", "ci": 0})
				for b in bers:
					if h > 0:
						r.append({"spazi": [id], "det": {id: {"b": b["b"], "ci": b["ci"], "rivela": h, "rh": g.rh_rivelato_in(id)}}})
					if g.rh_in(id):
						r.append({"spazi": [id], "det": {id: {"b": b["b"], "ci": b["ci"], "rivela": h, "rh": true}}})
		"assolda":
			for id in spazi:
				r.append({"spazi": [id], "det": {}})
		"pattuglia":
			for a in spazi:
				var tutti := []
				var lascia := []
				for da in g.vicini(a, false):
					var n := g.sc(da)
					if n > 0:
						tutti.append({"da": da, "a": a, "n": n})
						var resta := 1 if (g.is_sub(da) or (da == Mappa.NOTT)) else 0
						if n - resta > 0:
							lascia.append({"da": da, "a": a, "n": n - resta})
				if g.nascosti(a) > 0 or g.mm(a) > 0:
					r.append({"spazi": [a], "det": {"mosse": lascia}})
					if tutti.size() > 0:
						r.append({"spazi": [a], "det": {"mosse": tutti}})
					if g.sc(a) > 0:
						r.append({"spazi": [a], "det": {"mosse": []}})
		"cattura":
			for id in spazi:
				r.append({"spazi": [id], "det": {}})
	return r

# --- Gesta -------------------------------------------------------------------

func _cand_gesta(g: Gioco, chi: String, at: Dictionary) -> Array:
	var r := [{"g": "nessuna"}]
	for ge in at["ammesse"]:
		var spazi := g.spazi_gesta(chi, ge, at)
		match ge:
			"voltagabbana", "ispirare", "disperdere":
				for id in spazi:
					r.append({"g": ge, "sp": id})
			"donare":
				var mx := int(at.get("max_donare", 2))
				var c := g.costo_gesta(ge, at)
				for id in spazi:
					r.append({"g": ge, "spazi": [id]})
				if mx >= 2 and int(g.s["soldi"][RH]) >= c * 2:
					for i in spazi.size():
						for j in range(i + 1, spazi.size()):
							r.append({"g": ge, "spazi": [spazi[i], spazi[j]]})
			"spavalderia":
				if not at.get("qualsiasi_mm", false) and g.s["rh"]["dove"] == "prigione":
					for a in [Mappa.NOTT] + g.vicini(Mappa.NOTT, true):
						r.append({"g": ge, "rh_a": a})
				else:
					for da in spazi:
						for a in g.vicini(da, true):
							r.append({"g": ge, "da": da, "rh_a": a})
							for b in g.vicini(da, true):
								if b != a:
									r.append({"g": ge, "da": da, "rh_a": a, "comp_a": b})
									break
			"cavalcata":
				var n := mini(4, g.sc(Mappa.NOTT))
				var minimo := mini(n, maxi(0, g.sc(Mappa.NOTT) - 1))
				for id in spazi:
					if minimo > 0:
						r.append({"g": ge, "sp": id, "n": minimo})
					r.append({"g": ge, "sp": id, "n": n})
			"confisca":
				var tipi: Array = g.s["disp"]["carri"]
				var pref := []
				for t in ["tri", "tal", "tra"]:
					if t in tipi:
						pref.append(t)
				for id in spazi:
					for t in pref:
						r.append({"g": ge, "conf": [{"sp": id, "t": t}]})
				if spazi.size() >= 2 and tipi.size() >= 2:
					var t1: String = pref[0]
					var resto: Array = tipi.duplicate()
					resto.erase(t1)
					for i in spazi.size():
						for j in range(i + 1, spazi.size()):
							r.append({"g": ge, "conf": [{"sp": spazi[i], "t": t1}, {"sp": spazi[j], "t": resto[0]}]})
	if r.size() > 40:
		r = r.slice(0, 40)
	return r

# --- Eventi ------------------------------------------------------------------

func _cand_evento(g: Gioco, chi: String, campi: Array) -> Array:
	var r := [{}]
	for f in campi:
		var nuovi := []
		var valori := _valori_campo(g, chi, f)
		for base in r:
			for v in valori:
				var p: Dictionary = base.duplicate(true)
				if f["tipo"] == "prendi" and v is Dictionary and v.has("__rh"):
					var vv: Dictionary = v.duplicate()
					vv.erase("__rh")
					p[f["k"]] = vv
					p["rh"] = true
				else:
					p[f["k"]] = v
				nuovi.append(p)
		r = nuovi
		if r.size() > 60:
			r = r.slice(0, 60)
	var out := []
	for p in r:
		out.append({"p": p})
	return out

func _valori_campo(g: Gioco, chi: String, f: Dictionary) -> Array:
	match f["tipo"]:
		"spazio":
			return f["opzioni"].duplicate()
		"spazi":
			var o: Array = f["opzioni"]
			var mx := int(f["max"])
			var l := []
			for x in o:
				l.append([x])
			if mx >= 2:
				for i in o.size():
					for j in range(i + 1, o.size()):
						l.append([o[i], o[j]])
						if mx >= 3:
							for k in range(j + 1, o.size()):
								l.append([o[i], o[j], o[k]])
			return l.slice(0, 25)
		"numero":
			var a := int(f["min"])
			var b := int(f["max"])
			var l := [b]
			if a != b:
				l.append(a)
			if b - a > 1:
				l.append((a + b) / 2)
			return l
		"si_no":
			return [true, false]
		"confine":
			return f["opzioni"].duplicate()
		"carri":
			var t: Array = g.s["disp"]["carri"]
			var l := []
			if "tri" in t:
				l.append(["tri", "tal" if "tal" in t else t[0]])
			if "tal" in t:
				l.append(["tal", "tri" if "tri" in t else t[0]])
			if l.is_empty():
				l.append(t.duplicate())
			return l
		"prendi":
			var mx := int(f["max"])
			var o: Array = f["opzioni"]
			var l := []
			var nuovi := f.get("nuovi", false)
			for x in o:
				var disp := mx if nuovi else _pezzi_da(g, chi, f, x)
				if disp > 0:
					l.append({x: mini(mx, disp)})
			# distribuisci sui primi due
			if o.size() >= 2 and mx >= 2:
				var d := {}
				var rest := mx
				for x in o:
					var disp := mx if nuovi else _pezzi_da(g, chi, f, x)
					var k := mini(rest, disp)
					if k > 0:
						d[x] = k
						rest -= k
					if rest <= 0:
						break
				if not d.is_empty():
					l.append(d)
			if f.get("rh", false):
				var l2 := []
				for d in l:
					var tot := 0
					for x in d:
						tot += int(d[x])
					if tot < mx:
						var e: Dictionary = d.duplicate()
						e["__rh"] = true
						l2.append(e)
				l += l2
				l.append({"__rh": true})
			if l.is_empty():
				l.append({})
			return l.slice(0, 12)
	return [null]

func _pezzi_da(g: Gioco, chi: String, f: Dictionary, x: String) -> int:
	var t: String = f.get("testo", "")
	if "Scagnozzi" in t:
		return g.sc(x)
	if "Rivelati" in t:
		return int(g.s["sp"][x]["r"])
	if chi == SH:
		return g.mm(x)
	return int(g.s["sp"][x]["h"]) + int(g.s["sp"][x]["r"])

# --- Rischieramento ----------------------------------------------------------

func _cand_rischiera_sh(g: Gioco) -> Array:
	var obbl := g.rischieramento_sh_obbligati()
	var subs := []
	for id in Mappa.SPAZI:
		if g.is_sub(id):
			subs.append(id)
	var r := []
	# A: tutti a Nottingham
	var a := []
	for id in obbl:
		a.append({"da": id, "a": Mappa.NOTT, "n": g.sc(id)})
	r.append({"mosse": a})
	# B: verso il Comune Sottomesso più vicino (o Nottingham)
	var b := []
	for id in obbl:
		var dest := Mappa.NOTT
		for v in g.vicini(id, false):
			if g.is_sub(v) and v != Mappa.NOTT:
				dest = v
				break
		b.append({"da": id, "a": dest, "n": g.sc(id)})
	r.append({"mosse": b})
	# C: verso il Comune Sottomesso più sguarnito, uno alla volta
	var c := []
	var conta := {}
	for id in subs:
		conta[id] = g.sc(id)
	for id in obbl:
		for k in g.sc(id):
			var dest := Mappa.NOTT
			var minimo := 999
			for x in subs:
				if x != Mappa.NOTT and int(conta[x]) < minimo:
					minimo = int(conta[x])
					dest = x
			if minimo >= 3:
				dest = Mappa.NOTT
			conta[dest] = int(conta.get(dest, 0)) + 1
			c.append({"da": id, "a": dest, "n": 1})
	r.append({"mosse": c})
	return r

func _cand_rischiera_rh(g: Gioco) -> Array:
	var rif := g.rifugi_rh()
	var r := []
	for variante in 3:
		var mosse := []
		var rh_dove: String = g.s["rh"]["dove"]
		for id in Mappa.SPAZI:
			var h := int(g.s["sp"][id]["h"])
			var obbl := g.is_sub(id)
			var rh_qui: bool = rh_dove == id
			if not obbl and variante < 2:
				continue
			if not obbl and variante == 2 and id in rif:
				continue
			if h == 0 and not rh_qui:
				continue
			var dest := _rifugio_per(g, id, rif, variante)
			if obbl or variante == 2:
				mosse.append({"da": id, "a": dest, "n": h, "rh": rh_qui})
		var cmd := {"mosse": mosse}
		if rh_dove == "disp":
			cmd["rh_foresta"] = "shire" if variante != 1 else "southwell"
		# scambio segreto: confonde lo Sceriffo
		if variante == 1:
			var cand := []
			for id in Mappa.SPAZI:
				if int(g.s["sp"][id]["h"]) > 0 and id in rif:
					cand.append(id)
			if not cand.is_empty():
				cmd["scambio"] = cand[_rnd(cand.size())]
		r.append(cmd)
	return r

func _rifugio_per(g: Gioco, id: String, rif: Array, variante: int) -> String:
	var migliore := ""
	for v in g.vicini(id, true):
		if v in rif:
			if migliore == "" or (variante == 0 and Mappa.is_comune(v)) or (variante == 1 and Mappa.is_foresta(v)):
				migliore = v
	if migliore == "":
		migliore = "shire" if variante != 1 else "southwell"
	return migliore
