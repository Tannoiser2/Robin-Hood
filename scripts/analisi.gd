class_name Analisi
extends RefCounted
## Il «maestro»: scompone la valutazione di una posizione in voci comprensibili (le stesse che usa
## l'IA) e spiega a parole perché una mossa migliora o peggiora la situazione, sia sul piano
## tattico (pezzi esposti, probabilità della Rapina) sia strategico (Favore, Disordini all'Ispezione,
## Accampamenti, iniziativa, economia).

const RH := "rh"
const SH := "sh"

## Valutazione dal punto di vista di Robin Hood, voce per voce.
static func componenti(g: Gioco) -> Dictionary:
	var s := g.s
	var c := {"favore": 0.0, "disordini": 0.0, "accampamenti": 0.0, "banda": 0.0, "esposti": 0.0,
		"comuni": 0.0, "scagnozzi": 0.0, "nottingham": 0.0, "minaccia": 0.0, "carri": 0.0,
		"robin": 0.0, "prigione": 0.0, "scellini": 0.0, "iniziativa": 0.0, "vittime": 0.0}
	var f := int(s["favore"])
	c["favore"] = f * 12.0 + (8.0 if f >= 4 else 0.0) - (8.0 if f <= -4 else 0.0)
	var sub := g.comuni_sottomessi()
	var spinta := -1 if sub >= 5 else (1 if sub >= 3 else (2 if sub >= 1 else 3))
	var vic := 0.55 + 0.1 * vicinanza_ispezione(g)
	c["disordini"] = spinta * 9.0 * vic + (-2.0 if sub == 5 else 0.0) + (2.0 if sub == 4 else 0.0)
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		var a := int(s["sp"][id]["acc"])
		if a > 0:
			c["accampamenti"] += a * (4.5 if (Mappa.is_foresta(id) or id == Mappa.OLLERTON) else 3.5)
			if id != Mappa.OLLERTON and g.sc(id) > g.mm(id):
				c["accampamenti"] -= a * 1.5
	for id in Mappa.SPAZI:
		var d: Dictionary = s["sp"][id]
		var scg := g.sc(id)
		c["banda"] += int(d["h"]) * 1.6 + int(d["r"]) * 0.9
		if int(d["r"]) > 0 and scg > 0:
			var div := 2 if g.is_riv(id) else 1
			c["esposti"] -= minf(int(d["r"]), float(scg / div)) * 1.4
		if g.is_riv(id) and g.mm(id) >= scg:
			c["comuni"] += 1.5
		if g.is_sub(id) and Mappa.is_comune(id):
			if g.mm(id) > 0 and g.mm(id) >= scg:
				c["comuni"] += 1.8
			elif scg > g.mm(id):
				c["comuni"] -= 1.6 + minf(scg - g.mm(id), 2) * 0.4
		c["scagnozzi"] -= minf(scg, 4) * 0.35
		if id == Mappa.NOTT:
			c["nottingham"] -= minf(scg, 3) * 0.4
			if scg == 0:
				c["nottingham"] += 2.0
		if g.is_riv(id) and scg > g.mm(id):
			c["comuni"] -= 2.0
		if g.rivelati(id) > 0 and scg == 0:
			for vv in g.vicini(id, false):
				if g.sc(vv) >= 2:
					c["minaccia"] -= 0.5 * g.rivelati(id)
					break
		for cr in d["carri"]:
			var passi := Mappa.passi_strada(id)
			var val := 2.5 if cr["t"] == "tal" else (3.5 if cr["t"] == "tri" else 1.5)
			var minaccia := 1.0 - (0.35 if g.nascosti(id) > 0 else 0.0)
			c["carri"] -= val * minaccia * (1.0 / (0.6 + passi * 0.5))
	var rd: String = s["rh"]["dove"]
	if rd == "prigione":
		c["robin"] -= 7.0
	elif rd == "disp":
		c["robin"] -= 2.5
	elif rd == "fuori":
		c["robin"] -= 10.0
	elif rd in Mappa.SPAZI:
		if not s["rh"]["nasc"]:
			c["robin"] -= 1.0
			if g.sc(rd) > 0:
				c["robin"] -= 3.5
		else:
			c["robin"] += 1.0
	c["prigione"] = -int(s["prigione"]) * 0.9 + int(s["disp"]["mm"]) * 0.25
	c["scellini"] = _soldi(int(s["soldi"]["rh"]), 0.75, 9) - _soldi(int(s["soldi"]["sh"]), 0.38, 12)
	if s["attesa"].get("tipo", "") != "azione":
		c["iniziativa"] = 1.2 if s["primo"] == RH else -1.2
	c["vittime"] = -s["viagg"]["vittime"].size() * 0.3
	return c

static func totale(g: Gioco) -> float:
	if not g.s["fine"].is_empty():
		return 1000.0 if g.s["fine"]["v"] == RH else -1000.0
	var t := 0.0
	var c := componenti(g)
	for k in c:
		t += c[k]
	return t

static func _soldi(n: int, peso: float, soglia: int) -> float:
	if n <= soglia:
		return n * peso
	return soglia * peso + (n - soglia) * peso * 0.4

## 0 = Ispezione lontana, 1 = imminente.
static func vicinanza_ispezione(g: Gioco) -> float:
	var m: Array = g.s["mazzo"]
	for i in m.size():
		if int(m[i]) >= 30:
			return clampf(1.0 - i / 7.0, 0.0, 1.0)
	return 1.0

## Carte che mancano all'Ispezione (informazione pubblica: ogni Ballata ne ha 7 prima dell'Ispezione).
static func carte_a_ispezione(g: Gioco) -> int:
	var n := 0
	for c in g.s["mazzo"]:
		n += 1
		if int(c) >= 30:
			return n
	return n

static func spinta_disordini(sub: int) -> int:
	return -1 if sub >= 5 else (1 if sub >= 3 else (2 if sub >= 1 else 3))

# =============================================================================
# Probabilità
# =============================================================================

## Probabilità che una Rapina riesca: forza + dado > difesa.
static func prob_rapina(forza: int, difesa: int, bianco: bool) -> float:
	var dado: Array = Gioco.DADO_BIANCO if bianco else Gioco.DADO_VERDE
	var ok := 0
	for f in dado:
		if forza + int(f) > difesa:
			ok += 1
	return ok / 6.0

static func percento(p: float) -> String:
	return "%d%%" % int(round(p * 100.0))

# =============================================================================
# Spiegazioni
# =============================================================================

## Perché lo stato 'dopo' è migliore o peggiore di 'prima' per 'chi': frasi concrete, le più importanti prima.
static func spiega(prima: Gioco, dopo: Gioco, chi: String, quante := 4) -> Array:
	var a := componenti(prima)
	var b := componenti(dopo)
	var segno := 1.0 if chi == RH else -1.0
	var voci := []
	for k in a:
		var d: float = (b[k] - a[k]) * segno
		if absf(d) >= 0.6:
			voci.append([k, d])
	voci.sort_custom(func(x, y): return absf(x[1]) > absf(y[1]))
	var r := []
	for v in voci:
		var t := _frase(v[0], (b[v[0]] - a[v[0]]) > 0, prima, dopo, chi)
		if t != "" and not t in r:
			r.append(t)
		if r.size() >= quante:
			break
	if not dopo.s["fine"].is_empty():
		r.push_front("La partita finisce: vince %s." % ("Robin Hood" if dopo.s["fine"]["v"] == RH else "lo Sceriffo"))
	return r

static func _frase(k: String, su: bool, p: Gioco, d: Gioco, chi: String) -> String:
	match k:
		"favore":
			return "Il Favore Reale passa da %s a %s: è il punteggio della partita, e a 5 durante un'Ispezione si vince." % [p.favore_testo(), d.favore_testo()]
		"disordini":
			var s1 := p.comuni_sottomessi()
			var s2 := d.comuni_sottomessi()
			if s1 == s2:
				return ""
			var sp := spinta_disordini(s2)
			var verso := ("%d pass%s verso la Giustizia" % [sp, "o" if sp == 1 else "i"]) if sp > 0 else "1 passo verso l'Ordine"
			return "I Comuni Sottomessi passano da %d a %d: se l'Ispezione arrivasse ora il Favore andrebbe di %s (soglie: 5+ Ordine, 3-4 una Giustizia, 1-2 due, 0 tre). Mancano %d carte all'Ispezione." % [s1, s2, verso, carte_a_ispezione(d)]
		"accampamenti":
			var n1 := _accampamenti(p)
			var n2 := _accampamenti(d)
			if n2 > n1:
				return "Nasce un Accampamento: +1 Giustizia subito, rifugio dove Reclutare 2 Compari alla volta e Nascondere la banda; in Foresta rende 1 Scellino a ogni Ispezione."
			if n2 < n1:
				return "Un Accampamento sparisce: +1 Ordine, e la banda perde un rifugio e una fonte di Scellini."
			return "Gli Accampamenti sono %s: dove gli Scagnozzi superano i Compari un Accampamento rischia di essere distrutto appena resta sguarnito." % ("più sicuri" if su else "più esposti")
		"banda":
			var h1 := _nascosti(p)
			var h2 := _nascosti(d)
			var m1 := _sulla_mappa(p)
			var m2 := _sulla_mappa(d)
			if m2 != m1:
				return "La banda sulla mappa passa da %d a %d pezzi: più Compari significa più Rapine, più Donazioni e più controllo dei Comuni." % [m1, m2]
			if h2 != h1:
				return "I pezzi Nascosti passano da %d a %d: un Compare Nascosto non si può Catturare e può Rapinare; uno Rivelato è un bersaglio." % [h1, h2]
			return ""
		"esposti":
			return "Compari Rivelati accanto agli Scagnozzi: %s. Possono essere Catturati gratis già al prossimo Piano dello Sceriffo." % ("diminuiscono" if su else "aumentano")
		"minaccia":
			return "Compari Rivelati vicino a gruppi di Scagnozzi: una Pattuglia seguita da una Cattura li manderebbe in Prigione."
		"comuni":
			var l := _cambi_comuni(p, d)
			if l.is_empty():
				return ""
			var tt: String = "; ".join(l)
			tt = tt.substr(0, 1).to_upper() + tt.substr(1)
			return "%s. Dove i Compari sono almeno quanti gli Scagnozzi Robin Hood può Donare; dove prevalgono gli Scagnozzi il Comune tende a tornare Sottomesso." % tt
		"scagnozzi":
			return "Gli Scagnozzi sulla mappa passano da %d a %d: sono la forza per Pattugliare, Catturare e difendere Carri e Tesoro." % [_scagnozzi(p), _scagnozzi(d)]
		"nottingham":
			return "Cambia la guarnigione di Nottingham: con pochi Scagnozzi il Tesoro (Difesa 0) è facile da Rapinare, e da lì partono le Cavalcate."
		"carri":
			return "I Carri sono la cassa dello Sceriffo: ogni Carro che arriva a Nottingham dà Scellini e Ordine (i Tributi due Ordine). Più sono vicini a Nottingham e lontani dalla banda, più valgono."
		"robin":
			var r1: String = p.s["rh"]["dove"]
			var r2: String = d.s["rh"]["dove"]
			if r2 == "prigione" and r1 != "prigione":
				return "Robin Hood finisce in Prigione: +1 Ordine e la banda perde il suo capo fino alla prossima Ispezione o a una Spavalderia."
			if r1 == "prigione" and r2 != "prigione":
				return "Robin Hood è libero di nuovo."
			if r2 in Mappa.SPAZI and not d.s["rh"]["nasc"] and d.sc(r2) > 0:
				return "Robin Hood è Rivelato in uno spazio con Scagnozzi: lo Sceriffo può Catturarlo subito (+1 Ordine)."
			if r2 in Mappa.SPAZI and d.s["rh"]["nasc"] and (r1 != r2 or not p.s["rh"]["nasc"]):
				return "Robin Hood torna Nascosto: lo Sceriffo non sa più quale pezzo sia."
			return "Cambia il rischio che corre Robin Hood."
		"prigione":
			return "Cambiano i Compari in Prigione: escono solo a metà a ogni Ispezione, quindi ogni Cattura pesa a lungo."
		"scellini":
			var a1 := int(p.s["soldi"][chi])
			var a2 := int(d.s["soldi"][chi])
			var o1 := int(p.s["soldi"][Gioco.altro(chi)])
			var o2 := int(d.s["soldi"][Gioco.altro(chi)])
			if a1 != a2:
				return "I tuoi Scellini passano da %d a %d: %s" % [a1, a2, "spesi bene se comprano posizione." if a2 < a1 else "una riserva per un turno pieno (Reclutare e Pattugliare costano)."]
			if o1 != o2:
				return "Gli Scellini dell'avversario passano da %d a %d." % [o1, o2]
			return ""
		"iniziativa":
			return "Alla prossima carta sarai %s Disponibile: chi sceglie per primo decide se prendere l'Evento e lascia all'altro solo le caselle rimaste." % ("Primo" if d.s["primo"] == chi else "Secondo")
		"vittime":
			return "Cambia il mazzo delle Vittime: con 4 o più Vittime la Regina Eleonora porta Ordine, e Il Corno di Robin dà più Scagnozzi allo Sceriffo."
	return ""

static func _scagnozzi(g: Gioco) -> int:
	var n := 0
	for id in Mappa.SPAZI:
		n += g.sc(id)
	return n

static func _cambi_comuni(p: Gioco, d: Gioco) -> Array:
	var l := []
	var nomi := {"sub": "Sottomesso", "riv": "In Rivolta", "pas": "Passivo"}
	for c in Mappa.COMUNI:
		var a: String = p.s["sp"][c]["st"]
		var b: String = d.s["sp"][c]["st"]
		if a != b:
			l.append("%s diventa %s" % [Mappa.BREVI[c], nomi.get(b, b)])
		else:
			var ca := signi(p.mm(c) - p.sc(c))
			var cb := signi(d.mm(c) - d.sc(c))
			if ca != cb:
				l.append("a %s %s" % [Mappa.BREVI[c], "ora prevale la banda" if cb > 0 else ("ora prevalgono gli Scagnozzi" if cb < 0 else "le forze sono pari")])
	return l

static func _accampamenti(g: Gioco) -> int:
	var n := 0
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		n += int(g.s["sp"][id]["acc"])
	return n

static func _nascosti(g: Gioco) -> int:
	var n := 0
	for id in Mappa.SPAZI:
		n += g.nascosti(id)
	return n

static func _sulla_mappa(g: Gioco) -> int:
	var n := 0
	for id in Mappa.SPAZI:
		n += g.mm(id)
	return n

# =============================================================================
# Descrizione a parole di un comando
# =============================================================================

static func descrivi(g: Gioco, chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = g.s["attesa"]
	var nm := func(x): return Mappa.BREVI.get(x, x)
	match at.get("tipo", ""):
		"piazzamento":
			var l := []
			for x in cmd.get("pos", {}):
				l.append("%d a %s" % [int(cmd["pos"][x]), nm.call(x)])
			return "Disporre la banda (%s) con Robin Hood a %s" % [", ".join(l), nm.call(cmd.get("rh", ""))]
		"azione":
			match cmd.get("op", ""):
				"passa":
					return "Passare sulla casella %s" % Gioco.NOMI_BOX[cmd.get("box", "")]
				"evento":
					var c := g.carta_corrente()
					return "Eseguire l'Evento «%s»" % c.get(("u" if chi == RH else "s") + "_titolo", "")
				"singolo":
					return "Fare un Piano Singolo"
				"pd":
					return "Fare Piani e Azioni"
		"piano":
			if cmd.get("salta", false):
				return "Rinunciare al Piano"
			var pi: String = cmd.get("piano", "")
			var sp: Array = cmd.get("spazi", [])
			if pi == "furtivo":
				var l := []
				for m in cmd.get("det", {}).get("mosse", []):
					l.append("%s→%s (%d%s)" % [nm.call(m["da"]), nm.call(m["a"]), int(m.get("n", 0)), " + Robin" if m.get("rh", false) else ""])
				return "Muovere Furtivamente: " + ", ".join(l)
			if pi == "pattuglia":
				return "Pattugliare a " + ", ".join(sp.map(nm))
			if pi == "recluta":
				var l := []
				for x in sp:
					var o: String = cmd.get("det", {}).get(x, "mm")
					l.append("%s (%s)" % [nm.call(x), {"mm": "Compari", "campo": "Accampamento", "nascondi": "Nascondi"}[o]])
				return "Reclutare a " + ", ".join(l)
			if pi == "rapina":
				var l := []
				for x in sp:
					var r: Dictionary = cmd.get("det", {}).get(x, {})
					l.append("%s (%s)" % [nm.call(x), {"viaggiatore": "Viaggiatore", "carro": "Carro", "tesoro": "Tesoro"}.get(r.get("b", ""), "")])
				return "Rapinare a " + ", ".join(l)
			return "%s a %s" % [Gioco.NOMI_PIANI.get(pi, pi), ", ".join(sp.map(nm))]
		"gesta":
			var ge: String = cmd.get("g", "nessuna")
			if ge == "nessuna":
				return "Nessuna Azione"
			var dove := ""
			if cmd.has("sp"):
				dove = nm.call(cmd["sp"])
			elif cmd.has("spazi"):
				dove = ", ".join(cmd["spazi"].map(nm))
			elif cmd.has("conf"):
				dove = ", ".join(cmd["conf"].map(func(e): return nm.call(e["sp"])))
			elif cmd.has("rh_a"):
				dove = "verso " + nm.call(cmd["rh_a"])
			return "%s %s" % [Gioco.NOMI_GESTA.get(ge, ge), ("a " + dove) if dove != "" and not dove.begins_with("verso") else dove]
		"viaggiatore":
			var tv := Gioco.viaggiatore(int(at["carta"]))
			return "Scegliere «%s»" % tv.get(cmd.get("opz", "u") + "_titolo", "")
		"carri":
			var l := []
			for m in cmd.get("mosse", []):
				l.append("%s%s" % [nm.call(m["sp"]), " con scorta" if m.get("scorta", false) else ""])
			return "Muovere i Carri da " + ", ".join(l)
	return "La mossa proposta"
