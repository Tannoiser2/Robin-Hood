extends SceneTree
## Prove delle regole: casi mirati, prova di tutti gli Eventi e partite automatiche IA contro IA.
## Uso: godot --headless --path . -s res://tests/prove.gd

var ok := 0
var ko := 0

func verifica(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		ko += 1
		print("FALLITA: ", nome)

func _init():
	call_deferred("_via")

func base(seme := 5) -> Gioco:
	var g := Gioco.new()
	g.nuova(seme, {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"})
	return g

func _via():
	prova_piazzamento()
	prova_favore()
	prova_rapina()
	prova_furtivo()
	prova_pattuglia_cattura()
	prova_assolda()
	prova_spavalderia()
	prova_ispezione()
	prova_eventi()
	prova_partite(int(OS.get_environment("PARTITE")) if OS.get_environment("PARTITE") != "" else 6)
	print("PROVE: %d riuscite, %d fallite" % [ok, ko])
	quit(1 if ko > 0 else 0)

func prova_piazzamento() -> void:
	var g := base()
	var s := g.s
	verifica(g.sc("nottingham") == 2 and g.sc("blyth") == 1 and g.sc("mansfield") == 1 and g.sc("bingham") == 1, "Scagnozzi iniziali")
	verifica(g.comuni_sottomessi() == 6 and g.is_riv("remston"), "stati iniziali")
	verifica(int(s["soldi"]["rh"]) == 5 and int(s["soldi"]["sh"]) == 9, "Scellini iniziali")
	verifica(int(s["favore"]) == -1, "Favore a Ordine 1")
	verifica(s["mazzo"].size() == 23 and int(s["carta"]) > 0, "mazzo di 24 carte")
	var tutte: Array = [s["carta"]] + s["mazzo"]
	verifica(int(tutte[7]) in [30, 31] and int(tutte[15]) in [30, 31] and int(tutte[23]) == 32, "Ispezioni in fondo a ogni Ballata")
	for b in 3:
		var f := 0
		for i in range(b * 8, b * 8 + 7):
			if int(tutte[i]) in Gioco.FORTUNE:
				f += 1
				verifica(i - b * 8 >= 2, "Evento Fortuna non fra le prime due carte")
		verifica(f == 1, "un Evento Fortuna per Ballata")
	verifica(g.mm("shire") == 2 and g.rh_in("shire") and s["rh"]["nasc"], "banda disposta")
	verifica(not 11 in s["viagg"]["mazzo"] and not 12 in s["viagg"]["mazzo"] and s["viagg"]["mazzo"].size() == 10, "Viaggiatori speciali da parte")

func prova_favore() -> void:
	var g := base()
	g._sposta_favore(1)
	verifica(int(g.s["favore"]) == 1, "da Ordine 1 a Giustizia 1 (niente zero)")
	g._sposta_favore(-2)
	verifica(int(g.s["favore"]) == -2, "da Giustizia 1 a Ordine 2")
	g._sposta_favore(20)
	verifica(int(g.s["favore"]) == 7, "limite a 7")

func prova_rapina() -> void:
	# Trappola: fallisce con forza uguale, cattura
	var g := base()
	g.s["sp"]["southwell"]["h"] = 2
	g.s["sp"]["southwell"]["sc"] = 2
	g.s["sp"]["southwell"]["carri"] = [{"t": "tra", "riv": false}]
	g.s["dadi"] = [2]
	g.s["attesa"] = {"chi": "rh", "tipo": "piano", "piani": ["rapina"], "max": 3}
	var e := g.esegui("rh", {"piano": "rapina", "spazi": ["southwell"], "det": {"southwell": {"b": "carro", "ci": 0, "rivela": 2, "rh": false}}})
	verifica(e == "", "rapina eseguita " + e)
	verifica(int(g.s["prigione"]) == 2, "Trappola cattura i rapinatori")
	# Tesoro
	g = base()
	g.s["sp"]["nottingham"]["h"] = 3
	g.s["sp"]["nottingham"]["sc"] = 0
	g.s["dadi"] = [0]
	var f0 := int(g.s["favore"])
	g.s["attesa"] = {"chi": "rh", "tipo": "piano", "piani": ["rapina"], "max": 3}
	g.esegui("rh", {"piano": "rapina", "spazi": ["nottingham"], "det": {"nottingham": {"b": "tesoro", "rivela": 1, "rh": false}}})
	verifica(int(g.s["soldi"]["rh"]) == 7 and int(g.s["soldi"]["sh"]) == 7, "Tesoro: 2 Scellini dallo Sceriffo")
	verifica(int(g.s["favore"]) != f0, "Tesoro: +1 Giustizia")
	# Viaggiatore con scelta
	g = base()
	g.s["viagg"]["mazzo"] = [1] + g.s["viagg"]["mazzo"].filter(func(x): return x != 1)
	g.s["dadi"] = [1]
	g.s["attesa"] = {"chi": "rh", "tipo": "piano", "piani": ["rapina"], "max": 3}
	g.esegui("rh", {"piano": "rapina", "spazi": ["remston"], "det": {"remston": {"b": "viaggiatore", "rivela": 1, "rh": false}}})
	verifica(g.s["attesa"].get("tipo", "") == "viaggiatore", "si sceglie l'opzione del Viaggiatore")
	g.esegui("rh", {"opz": "s"})
	verifica(int(g.s["soldi"]["rh"]) == 9 and 1 in g.s["viagg"]["vittime"], "Mercante spennato: 4 Scellini e Vittima")

func prova_furtivo() -> void:
	var g := base()
	g.s["sp"]["nottingham"]["sc"] = 2
	g.s["sp"]["shire"]["h"] = 3
	g.s["attesa"] = {"chi": "rh", "tipo": "piano", "piani": ["furtivo"], "max": 3}
	var e := g.esegui("rh", {"piano": "furtivo", "det": {"mosse": [{"da": "shire", "a": "nottingham", "n": 2, "rh": false}]}})
	verifica(e == "", "furtivo " + e)
	verifica(int(g.s["sp"]["nottingham"]["r"]) == 2, "2 Compari + 2 Scagnozzi > 3: Rivelati")
	g = base()
	g.s["sp"]["shire"]["r"] = 1
	g.s["attesa"] = {"chi": "rh", "tipo": "piano", "piani": ["furtivo"], "max": 3}
	g.esegui("rh", {"piano": "furtivo", "det": {"mosse": [{"da": "shire", "a": "blyth", "n": 1, "rh": false}]}})
	verifica(int(g.s["sp"]["blyth"]["h"]) == 1 and int(g.s["sp"]["shire"]["r"]) == 0, "si muove prima il Rivelato e diventa Nascosto")
	verifica(int(g.s["soldi"]["rh"]) == 4, "costo 1 per origine")

func prova_pattuglia_cattura() -> void:
	var g := base()
	g.s["sp"]["shire"]["h"] = 4
	g.s["sp"]["nottingham"]["sc"] = 3
	g.s["attesa"] = {"chi": "sh", "tipo": "piano", "piani": ["pattuglia"], "max": 3}
	g.esegui("sh", {"piano": "pattuglia", "spazi": ["shire"], "det": {"mosse": [{"da": "nottingham", "a": "shire", "n": 3}]}})
	verifica(g.rivelati("shire") == 1, "in Foresta un pezzo Rivelato ogni 2 Scagnozzi")
	g.s["attesa"] = {"chi": "sh", "tipo": "piano", "piani": ["cattura"], "max": 3}
	g.esegui("sh", {"piano": "cattura", "spazi": ["shire"]})
	verifica(g.rivelati("shire") == 0, "Cattura in Foresta")
	verifica(int(g.s["sp"]["shire"]["acc"]) == 1, "l'Accampamento resta finché ci sono Compari")
	# Comune In Rivolta: 2 Scagnozzi per pezzo; Accampamento solo senza Compari
	g = base()
	g.s["rh"] = {"dove": "shire", "nasc": true}
	g.s["sp"]["remston"] = {"h": 0, "r": 1, "sc": 3, "acc": 1, "carri": [], "st": "riv"}
	g.s["attesa"] = {"chi": "sh", "tipo": "piano", "piani": ["cattura"], "max": 3}
	var f0 := int(g.s["favore"])
	g.esegui("sh", {"piano": "cattura", "spazi": ["remston"]})
	verifica(int(g.s["sp"]["remston"]["r"]) == 0 and int(g.s["sp"]["remston"]["acc"]) == 1, "3 Scagnozzi In Rivolta tolgono un solo pezzo")
	verifica(int(g.s["favore"]) == f0, "nessun Accampamento rimosso")

func prova_assolda() -> void:
	var g := base()
	g.s["sp"]["remston"]["sc"] = 2
	g.s["attesa"] = {"chi": "sh", "tipo": "piano", "piani": ["assolda"], "max": 3}
	var am := g.spazi_piano("sh", "assolda")
	verifica("remston" in am and not "shire" in am, "Reclutare: In Rivolta solo con più Scagnozzi")
	g.s["sp"]["remston"]["h"] = 2
	verifica(not "remston" in g.spazi_piano("sh", "assolda"), "con 2 Scagnozzi contro 2 Compari no")

func prova_spavalderia() -> void:
	var g := base()
	g.s["rh"] = {"dove": "prigione", "nasc": false}
	g.s["attesa"] = {"chi": "rh", "tipo": "gesta", "ammesse": ["spavalderia"]}
	verifica(g.esegui("rh", {"g": "spavalderia", "rh_a": "remston"}) != "", "evasione solo accanto a Nottingham")
	verifica(g.esegui("rh", {"g": "spavalderia", "rh_a": "mansfield"}) == "", "evasione a Mansfield")
	verifica(g.rh_in("mansfield") and not g.s["rh"]["nasc"], "Robin Hood Rivelato fuori di Prigione")

func prova_ispezione() -> void:
	var g := base()
	g.s["favore"] = 4
	for c in Mappa.COMUNI:
		g.s["sp"][c]["st"] = "riv"
	g.s["coda"] = [{"k": "ri", "f": "disordini"}]
	g.s["attesa"] = {}
	g.avanza()
	verifica(g.finita() and g.s["fine"]["v"] == "rh", "Giustizia 7 con nessun Sottomesso: vince Robin Hood")
	g = base()
	g.s["sp"]["remston"]["sc"] = 5
	g.s["sp"]["remston"]["h"] = 1
	g.s["coda"] = [{"k": "ri", "f": "governo"}]
	g.s["attesa"] = {}
	g.avanza()
	verifica(g.sc("remston") == 3 and g.is_sub("remston"), "Governo: metà Scagnozzi via, poi torna Sottomesso")

## Ogni lato di ogni Evento, con i parametri che propone l'IA, da diverse posizioni.
func prova_eventi() -> void:
	var ia := IA.new()
	var fatti := 0
	for seme in [11, 12, 13]:
		var g0 := base(seme)
		# porta la partita un po' avanti
		var n := 0
		while n < 25 and not g0.finita() and not g0.s["attesa"].is_empty():
			var at: Dictionary = g0.s["attesa"]
			g0.esegui(at["chi"], ia.decidi(g0, at["chi"]))
			n += 1
		for id in range(2, 30):
			if id in Gioco.FORTUNE:
				continue
			for chi in ["rh", "sh"]:
				var g := g0.copia()
				if g.finita():
					continue
				g.s["carta"] = id
				g.s["attesa"] = {}
				g.s["coda"] = [{"k": "evento", "id": id, "lato": "u" if chi == "rh" else "s", "chi": chi}]
				g.avanza()
				if g.s["attesa"].get("tipo", "") != "evento":
					continue
				var cand := ia.candidati(g, chi, 2)
				var riuscito := false
				for c in cand.slice(0, 6):
					var h := g.copia()
					if h.esegui(chi, c) == "":
						riuscito = true
						# risolvi le decisioni che seguono
						var k := 0
						while not h.s["attesa"].is_empty() and k < 6 and not h.finita():
							var at2: Dictionary = h.s["attesa"]
							if at2.get("tipo", "") == "azione":
								break
							h.esegui(at2["chi"], ia.decidi(h, at2["chi"]))
							k += 1
				verifica(riuscito or cand.is_empty(), "Evento %d lato %s eseguibile" % [id, chi])
				fatti += 1
	for id in Gioco.FORTUNE:
		var g := base(21)
		g.s["coda"] = [{"k": "ev", "id": id, "f": 0}]
		g.s["attesa"] = {}
		g.avanza()
		var k := 0
		while not g.s["attesa"].is_empty() and g.s["attesa"]["tipo"] != "azione" and k < 8:
			var at: Dictionary = g.s["attesa"]
			var e := g.esegui(at["chi"], ia.decidi(g, at["chi"]))
			verifica(e == "", "Fortuna %d: %s" % [id, e])
			k += 1
		fatti += 1
	print("Eventi provati: ", fatti)

func prova_partite(n: int) -> void:
	var ia := IA.new()
	var vinte := {"rh": 0, "sh": 0}
	for k in n:
		var g := Gioco.new()
		g.nuova(2000 + k)
		var mosse := 0
		while not g.finita() and mosse < 700:
			var at: Dictionary = g.s["attesa"]
			var chi: String = at["chi"]
			var e := g.esegui(chi, ia.decidi(g, chi))
			if e != "":
				verifica(false, "partita %d: comando IA rifiutato (%s): %s" % [k, at["tipo"], e])
				var fatto := false
				for c in ia.candidati(g, chi, 2):
					if g.esegui(chi, c) == "":
						fatto = true
						break
				if not fatto:
					break
			mosse += 1
		verifica(g.finita(), "partita %d finita" % k)
		if g.finita():
			vinte[g.s["fine"]["v"]] += 1
	print("Partite IA contro IA: ", vinte)
