class_name Gioco
extends RefCounted
## Motore delle regole di «Un'Impresa di Robin Hood» (A Gest of Robin Hood, GMT 2024).
##
## Tutto lo stato sta in un dizionario serializzabile (s): si salva, si manda su Firebase e si
## ricarica senza perdere nulla. Il gioco avanza da solo finché serve una decisione di un giocatore:
## allora s.attesa dice chi deve decidere e che cosa; il giocatore (umano, IA o telefono) risponde
## con esegui(chi, comando). I comandi sono dizionari JSON.
##
## Lati: "rh" = Robin Hood (Allegra Compagnia, verde), "sh" = Sceriffo (Scagnozzi, argento).
## Favore Reale: intero da -7 (7 Ordine) a +7 (7 Giustizia), senza lo zero.

const RH := "rh"
const SH := "sh"
const DADO_BIANCO := [-2, -1, -1, 0, 1, 2]
const DADO_VERDE := [-1, -1, 0, 1, 2, 3]
const CARRI := {"tal": "Tallage", "tri": "Tributi", "tra": "Trappola"}
const ORDINE_BOX := ["singolo", "evento", "pd"]
const NOMI_BOX := {"singolo": "Piano Singolo", "evento": "Evento", "pd": "Piani e Azioni"}
const PIANI_RH := ["recluta", "furtivo", "rapina"]
const PIANI_SH := ["assolda", "pattuglia", "cattura"]
const NOMI_PIANI := {"recluta": "Reclutare", "furtivo": "Muovere Furtivamente", "rapina": "Rapina",
	"assolda": "Reclutare", "pattuglia": "Pattugliare", "cattura": "Catturare"}
const GESTA_RH := ["voltagabbana", "donare", "spavalderia", "ispirare"]
const GESTA_SH := ["cavalcata", "confisca", "disperdere"]
const NOMI_GESTA := {"voltagabbana": "Voltagabbana", "donare": "Donare", "spavalderia": "Spavalderia",
	"ispirare": "Ispirare", "cavalcata": "Cavalcata", "confisca": "Confisca", "disperdere": "Disperdere"}
const FORTUNE := [1, 3, 8, 14, 16]

static var _carte: Dictionary = {}
static var _viaggiatori: Dictionary = {}

var s: Dictionary = {}
## Registro delle cose accadute dall'ultima chiamata (per animazioni): [{tipo, ...}]
var eventi: Array = []

# =============================================================================
# Dati delle carte
# =============================================================================

static func carica_carte() -> void:
	if not _carte.is_empty():
		return
	var f := FileAccess.open("res://assets/dati/carte.json", FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	for c in d["eventi"]:
		_carte[int(c["id"])] = c
	for c in d["viaggiatori"]:
		_viaggiatori[int(c["id"])] = c

static func carta(id: int) -> Dictionary:
	carica_carte()
	return _carte.get(id, {})

static func viaggiatore(id: int) -> Dictionary:
	carica_carte()
	return _viaggiatori.get(id, {})

static func altro(chi: String) -> String:
	return SH if chi == RH else RH

static func nome_lato(chi: String) -> String:
	return "Robin Hood" if chi == RH else "Lo Sceriffo"

# =============================================================================
# Nuova partita
# =============================================================================

func nuova(seme: int = -1, posa_rh := {}) -> void:
	carica_carte()
	if seme < 0:
		seme = randi() % 2000000000
	s = {
		"v": 1, "seme": seme, "seq": 0,
		"sp": {}, "rh": {"dove": "disp", "nasc": true},
		"disp": {"mm": 10, "acc": 5, "sc": 18, "carri": ["tal", "tal", "tri", "tri", "tra", "tra"]},
		"prigione": 0, "usati": [],
		"soldi": {"rh": 5, "sh": 9}, "favore": -1,
		"primo": RH, "mazzo": [], "giocate": [], "carta": 0,
		"viagg": {"mazzo": [], "scarti": [], "vittime": [], "fuori": [], "parte": [11, 12]},
		"ponte": [], "quercia": false,
		"ballata": 1, "turno": {}, "fase": "piazzamento",
		"coda": [], "attesa": {}, "log": [], "fine": {}, "casuale": false,
	}
	for id in Mappa.SPAZI + [Mappa.OLLERTON]:
		s["sp"][id] = {"h": 0, "r": 0, "sc": 0, "acc": 0, "carri": [], "st": ""}
	# Piazzamento iniziale (2.1)
	_metti_sc("nottingham", 2)
	for c in ["blyth", "mansfield", "bingham"]:
		_metti_sc(c, 1)
	for c in ["blyth", "mansfield", "bingham", "retford", "tuxford", "newark"]:
		s["sp"][c]["st"] = "sub"
	s["sp"]["remston"]["st"] = "riv"
	s["sp"]["shire"]["acc"] = 1
	s["disp"]["acc"] -= 1
	_costruisci_mazzo()
	var tv := []
	for i in range(1, 11):
		tv.append(i)
	s["viagg"]["mazzo"] = _mescola(tv)
	_log("", "Inizia la partita. Robin Hood dispone la sua banda nelle Foreste e a Remston.")
	# Robin Hood dispone 4 pezzi (RH + 3) fra Shire Wood, Southwell Forest e Remston.
	s["attesa"] = {"chi": RH, "tipo": "piazzamento", "testo": "Disponi Robin Hood e tre Allegri Compari fra Shire Wood, Southwell Forest e Remston."}
	if not posa_rh.is_empty():
		esegui(RH, posa_rh)

func _costruisci_mazzo() -> void:
	var regolari := []
	for i in range(1, 30):
		if not i in FORTUNE:
			regolari.append(i)
	regolari = _mescola(regolari)
	var fort := _mescola(FORTUNE.duplicate())
	var mazzo := []
	var fondi := [30, 31, 32]
	for b in range(3):
		var quattro := []
		for k in range(4):
			quattro.append(regolari.pop_back())
		quattro.append(fort.pop_back())
		quattro = _mescola(quattro)
		var due := [regolari.pop_back(), regolari.pop_back()]
		mazzo += due + quattro + [fondi[b]]
	s["mazzo"] = mazzo

# =============================================================================
# Casualità deterministica (salvabile)
# =============================================================================

func _caso(n: int) -> int:
	s["seme"] = (int(s["seme"]) * 1103515245 + 12345) % 2147483648
	s["casuale"] = true
	return int(s["seme"] / 65536) % n

func _mescola(a: Array) -> Array:
	var b := a.duplicate()
	for i in range(b.size() - 1, 0, -1):
		var j := _caso(i + 1)
		var t = b[i]
		b[i] = b[j]
		b[j] = t
	return b

# =============================================================================
# Lettura dello stato
# =============================================================================

func sp(id: String) -> Dictionary:
	return s["sp"][id]

func rh_in(id: String) -> bool:
	return s["rh"]["dove"] == id

func rh_sulla_mappa() -> bool:
	return s["rh"]["dove"] in Mappa.SPAZI

func rh_nascosto_in(id: String) -> bool:
	return rh_in(id) and s["rh"]["nasc"]

func rh_rivelato_in(id: String) -> bool:
	return rh_in(id) and not s["rh"]["nasc"]

## Allegri Compari nello spazio, Robin Hood compreso.
func mm(id: String) -> int:
	var d: Dictionary = s["sp"][id]
	return int(d["h"]) + int(d["r"]) + (1 if rh_in(id) else 0)

## Pezzi Nascosti (Robin Hood compreso se Nascosto).
func nascosti(id: String) -> int:
	return int(s["sp"][id]["h"]) + (1 if rh_nascosto_in(id) else 0)

func rivelati(id: String) -> int:
	return int(s["sp"][id]["r"]) + (1 if rh_rivelato_in(id) else 0)

func sc(id: String) -> int:
	return int(s["sp"][id]["sc"])

func is_sub(id: String) -> bool:
	return id == Mappa.NOTT or (Mappa.is_comune(id) and s["sp"][id]["st"] == "sub")

func is_riv(id: String) -> bool:
	return Mappa.is_comune(id) and s["sp"][id]["st"] == "riv"

func is_pas(id: String) -> bool:
	return Mappa.is_comune(id) and s["sp"][id]["st"] == "pas"

## Sottomesso per Rapina e Cattura (Passivo conta come Sottomesso).
func sub_per_rapina(id: String) -> bool:
	return is_sub(id) or is_pas(id)

func comuni_sottomessi() -> int:
	var n := 0
	for c in Mappa.COMUNI:
		if s["sp"][c]["st"] == "sub":
			n += 1
	return n

func comuni_in_rivolta() -> int:
	var n := 0
	for c in Mappa.COMUNI:
		if s["sp"][c]["st"] == "riv":
			n += 1
	return n

func capienza_acc(id: String) -> int:
	if id == Mappa.NOTT:
		return 0
	return 1

func adiac(a: String, b: String, per_rh: bool) -> bool:
	return Mappa.adiacenti(a, b, s["ponte"], s["quercia"], per_rh)

func vicini(a: String, per_rh: bool) -> Array:
	return Mappa.vicini(a, s["ponte"], s["quercia"], per_rh)

func carta_corrente() -> Dictionary:
	return carta(int(s["carta"]))

func favore_testo(f: int = 999) -> String:
	if f == 999:
		f = int(s["favore"])
	return ("Giustizia %d" % f) if f > 0 else ("Ordine %d" % (-f))

func finita() -> bool:
	return not s["fine"].is_empty()

func copia() -> Gioco:
	var g := Gioco.new()
	g.s = s.duplicate(true)
	return g

# =============================================================================
# Modifiche elementari
# =============================================================================

func _log(chi: String, t: String) -> void:
	s["log"].append({"c": chi, "t": t})
	if s["log"].size() > 400:
		s["log"] = s["log"].slice(s["log"].size() - 400)

func _ev(d: Dictionary) -> void:
	eventi.append(d)

func _sposta_favore(n: int, motivo: String = "") -> void:
	if n == 0:
		return
	var f := int(s["favore"])
	var idx := f + 6 if f > 0 else f + 7
	idx = clampi(idx + n, 0, 13)
	var nf := idx - 6 if idx >= 7 else idx - 7
	s["favore"] = nf
	var verso := "Giustizia" if n > 0 else "Ordine"
	var t := "Favore Reale: %d pass%s verso %s, ora %s" % [absi(n), "o" if absi(n) == 1 else "i", verso, favore_testo(nf)]
	if motivo != "":
		t += " (" + motivo + ")"
	_log("", t)
	_ev({"tipo": "favore", "n": n})

func _soldi(chi: String, n: int) -> void:
	s["soldi"][chi] = maxi(0, int(s["soldi"][chi]) + n)

func _metti_sc(id: String, n: int) -> int:
	var k := mini(n, int(s["disp"]["sc"]))
	s["disp"]["sc"] -= k
	s["sp"][id]["sc"] += k
	return k

func _togli_sc(id: String, n: int) -> int:
	var k := mini(n, sc(id))
	s["sp"][id]["sc"] -= k
	s["disp"]["sc"] += k
	return k

func _metti_mm(id: String, n: int, nascosti_ := true) -> int:
	var k := mini(n, int(s["disp"]["mm"]))
	s["disp"]["mm"] -= k
	s["sp"][id]["h" if nascosti_ else "r"] += k
	return k

## Toglie n Allegri Compari (non Robin Hood) da uno spazio, prima i Rivelati. Ritorna [rivelati, nascosti] tolti.
func _togli_mm(id: String, n: int, prima_rivelati := true) -> Array:
	var d: Dictionary = s["sp"][id]
	var tr := 0
	var th := 0
	for i in n:
		if prima_rivelati and d["r"] > 0:
			d["r"] -= 1
			tr += 1
		elif d["h"] > 0:
			d["h"] -= 1
			th += 1
		elif d["r"] > 0:
			d["r"] -= 1
			tr += 1
	return [tr, th]

func _imposta(id: String, st: String) -> bool:
	if not Mappa.is_comune(id):
		return false
	if s["sp"][id]["st"] == "pas" or s["sp"][id]["st"] == st:
		return false
	s["sp"][id]["st"] = st
	_log("", "%s ora è %s." % [Mappa.nome(id), "Sottomesso" if st == "sub" else "In Rivolta"])
	_ev({"tipo": "stato", "sp": id, "st": st})
	return true

func _rivela_rh() -> void:
	if rh_sulla_mappa() and s["rh"]["nasc"]:
		s["rh"]["nasc"] = false
		_log(RH, "Robin Hood si rivela a %s!" % Mappa.nome(s["rh"]["dove"]))
		_ev({"tipo": "rivela_rh", "sp": s["rh"]["dove"]})

func _rh_in_prigione(motivo := "") -> void:
	var era: String = s["rh"]["dove"]
	if era == "fuori":
		return
	s["rh"]["dove"] = "prigione"
	s["rh"]["nasc"] = false
	_log(SH, "Robin Hood è catturato e finisce in Prigione!" + ((" (" + motivo + ")") if motivo != "" else ""))
	_ev({"tipo": "cattura_rh", "da": era})
	_sposta_favore(-1, "Robin Hood in Prigione")

## Rivela n pezzi Nascosti a caso (lo Sceriffo non sa quale sia Robin Hood).
func _rivela_a_caso(id: String, n: int) -> int:
	var fatti := 0
	for i in n:
		var h := int(s["sp"][id]["h"])
		var tot := h + (1 if rh_nascosto_in(id) else 0)
		if tot <= 0:
			break
		var k := _caso(tot)
		if k < h:
			s["sp"][id]["h"] -= 1
			s["sp"][id]["r"] += 1
		else:
			_rivela_rh()
		fatti += 1
	return fatti

## Toglie un pezzo Nascosto a caso (può essere Robin Hood). Ritorna "rh" oppure "mm" oppure "".
func _togli_nascosto_a_caso(id: String) -> String:
	var h := int(s["sp"][id]["h"])
	var tot := h + (1 if rh_nascosto_in(id) else 0)
	if tot <= 0:
		return ""
	if _caso(tot) < h:
		s["sp"][id]["h"] -= 1
		return "mm"
	return "rh"

func _metti_acc(id: String, motivo := "") -> bool:
	if int(s["disp"]["acc"]) <= 0:
		return false
	s["disp"]["acc"] -= 1
	s["sp"][id]["acc"] += 1
	_log(RH, "Nuovo Accampamento a %s." % Mappa.nome(id))
	_ev({"tipo": "acc", "sp": id})
	_sposta_favore(1, motivo if motivo != "" else "Accampamento")
	return true

func _togli_acc(id: String, motivo := "") -> void:
	if int(s["sp"][id]["acc"]) <= 0:
		return
	s["sp"][id]["acc"] -= 1
	s["disp"]["acc"] += 1
	_log(SH, "Accampamento distrutto a %s." % Mappa.nome(id))
	_ev({"tipo": "togli_acc", "sp": id})
	_sposta_favore(-1, motivo if motivo != "" else "Accampamento rimosso")

# =============================================================================
# Ciclo del gioco
# =============================================================================

func _prima(passi: Array) -> void:
	var c: Array = s["coda"]
	for i in range(passi.size() - 1, -1, -1):
		c.push_front(passi[i])

func avanza() -> void:
	var guardia := 0
	while s["attesa"].is_empty() and s["fine"].is_empty():
		guardia += 1
		if guardia > 500:
			push_error("ciclo senza fine")
			return
		if s["coda"].is_empty():
			s["coda"].append({"k": "pesca"})
		var p: Dictionary = s["coda"].pop_front()
		_passo(p)

func _passo(p: Dictionary) -> void:
	match p["k"]:
		"pesca":
			_pesca()
		"carri":
			_passo_carri(p)
		"turno":
			s["turno"] = {"box": {}, "fatti": 0}
			_prima([{"k": "scegli", "ord": 0}, {"k": "scegli", "ord": 1}, {"k": "fine_turno"}])
		"scegli":
			var chi: String = s["primo"] if int(p["ord"]) == 0 else altro(s["primo"])
			var liberi := []
			for b in ORDINE_BOX:
				if not s["turno"]["box"].has(b):
					liberi.append(b)
			s["fase"] = "turno"
			s["attesa"] = {"chi": chi, "tipo": "azione", "box": liberi, "ord": p["ord"],
				"testo": ("%s è %s Disponibile: scegli cosa fare con l'Evento." % [nome_lato(chi), "Primo" if int(p["ord"]) == 0 else "Secondo"])}
		"fine_turno":
			var primo := ""
			for b in ORDINE_BOX:
				if s["turno"]["box"].has(b):
					primo = s["turno"]["box"][b]
					break
			if primo != "":
				s["primo"] = primo
			_log("", "Fine turno: %s sarà Primo Disponibile." % nome_lato(s["primo"]))
		"piano":
			_attesa_piano(p)
		"gesta":
			_attesa_gesta(p)
		"rapina":
			_passo_rapina(p)
		"evento":
			_attesa_evento(p)
		"ev":
			_passo_evento(p)
		"ri":
			_passo_ispezione(p)
		_:
			push_error("passo sconosciuto " + str(p))

func _pesca() -> void:
	if s["mazzo"].is_empty():
		_fine_partita_favore("Mazzo finito")
		return
	if int(s["carta"]) > 0:
		s["giocate"].append(s["carta"])
	var id := int(s["mazzo"].pop_front())
	s["carta"] = id
	var c := carta(id)
	s["seq"] += 1
	_log("", "— Carta: #%d %s —" % [id, c["titolo"]])
	_ev({"tipo": "carta", "id": id})
	var passi := [{"k": "carri", "n": int(c["carri"])}]
	match c["tipo"]:
		"fortuna":
			passi.append({"k": "ev", "id": id, "f": 0})
		"ispezione":
			passi.append({"k": "ri", "f": "disordini"})
		"ritorno":
			passi.append({"k": "ri", "f": "disordini", "ultima": true})
		_:
			passi.append({"k": "turno"})
	_prima(passi)

# =============================================================================
# Carri
# =============================================================================

func carri_sulla_mappa() -> Array:
	var r := []
	for id in Mappa.SPAZI:
		var l: Array = s["sp"][id]["carri"]
		for i in l.size():
			r.append({"sp": id, "i": i})
	return r

func _passo_carri(p: Dictionary) -> void:
	var n := mini(int(p["n"]), carri_sulla_mappa().size())
	if n <= 0:
		return
	s["fase"] = "carri"
	s["attesa"] = {"chi": SH, "tipo": "carri", "n": n, "passi": int(p.get("passi", 1)),
		"testo": "Muovi %d Carr%s di uno spazio verso Nottingham (puoi portare uno Scagnozzo con ciascuno)." % [n, "o" if n == 1 else "i"]}

## Muove un Carro di un passo lungo la Strada; ritorna il nuovo spazio.
func _muovi_carro(da: String, i: int, scorta: bool) -> String:
	var l: Array = s["sp"][da]["carri"]
	var c: Dictionary = l[i]
	l.remove_at(i)
	var a: String = Mappa.STRADA[da]
	if scorta and sc(da) > 0:
		s["sp"][da]["sc"] -= 1
		s["sp"][a]["sc"] += 1
	_ev({"tipo": "carro", "da": da, "a": a, "scorta": scorta})
	if a == Mappa.NOTT:
		_carro_arrivato(c)
	else:
		s["sp"][a]["carri"].append(c)
		_log(SH, "Un Carro avanza da %s a %s%s." % [Mappa.nome(da), Mappa.nome(a), " con la scorta" if scorta else ""])
	return a

func _carro_arrivato(c: Dictionary) -> void:
	var t: String = c["t"]
	s["usati"].append(t)
	match t:
		"tal":
			_soldi(SH, 5)
			_log(SH, "Un Carro Tallage arriva a Nottingham: +5 Scellini allo Sceriffo.")
			_sposta_favore(-1, "Carro Tallage")
		"tri":
			_soldi(SH, 2)
			_log(SH, "Un Carro dei Tributi arriva a Nottingham: +2 Scellini allo Sceriffo.")
			_sposta_favore(-2, "Carro dei Tributi")
		"tra":
			_soldi(SH, 2)
			_log(SH, "Un Carro Trappola arriva a Nottingham: +2 Scellini allo Sceriffo.")
			_sposta_favore(-1, "Carro Trappola")

func _cmd_carri(cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var mosse: Array = cmd.get("mosse", [])
	var n := int(at["n"])
	if mosse.size() != n:
		return "Devi muovere %d Carri." % n
	# ogni carro una volta: (spazio, indice) distinti
	var visti := {}
	for m in mosse:
		var k := "%s/%d" % [m["sp"], int(m["i"])]
		if visti.has(k):
			return "Ogni Carro può muovere una sola volta."
		visti[k] = true
		if not s["sp"].has(m["sp"]) or int(m["i"]) >= s["sp"][m["sp"]]["carri"].size():
			return "Carro inesistente."
	# esegui partendo dagli indici più alti per non spostare gli altri
	var ord := mosse.duplicate()
	ord.sort_custom(func(a, b): return int(a["i"]) > int(b["i"]))
	var passi := int(at.get("passi", 1))
	for m in ord:
		var dove: String = m["sp"]
		var idx := int(m["i"])
		var sco := bool(m.get("scorta", false))
		for k in passi:
			var a := _muovi_carro(dove, idx, sco)
			if a == Mappa.NOTT:
				break
			dove = a
			idx = s["sp"][a]["carri"].size() - 1
			sco = false
	s["attesa"] = {}
	return ""

# =============================================================================
# Comandi
# =============================================================================

## Esegue la decisione del giocatore 'chi'. Ritorna "" se va bene, altrimenti il motivo del rifiuto.
func esegui(chi: String, cmd: Dictionary) -> String:
	eventi.clear()
	var at: Dictionary = s["attesa"]
	if at.is_empty():
		return "Nessuna decisione in attesa."
	if at["chi"] != chi:
		return "Non tocca a te."
	var err := ""
	match at["tipo"]:
		"piazzamento":
			err = _cmd_piazzamento(cmd)
		"carri":
			err = _cmd_carri(cmd)
		"azione":
			err = _cmd_azione(chi, cmd)
		"piano":
			err = _cmd_piano(chi, cmd)
		"gesta":
			err = _cmd_gesta(chi, cmd)
		"viaggiatore":
			err = _cmd_viaggiatore(cmd)
		"evento":
			err = _cmd_evento(chi, cmd)
		"ev_scelta":
			err = _cmd_ev_scelta(chi, cmd)
		"rischiera_sh":
			err = _cmd_rischiera_sh(cmd)
		"rischiera_rh":
			err = _cmd_rischiera_rh(cmd)
		_:
			err = "Decisione sconosciuta."
	if err == "":
		avanza()
	return err

func _cmd_piazzamento(cmd: Dictionary) -> String:
	# cmd: {"pos": {"shire": n, "southwell": n, "remston": n}, "rh": "shire"}
	var pos: Dictionary = cmd.get("pos", {})
	var tot := 0
	for k in pos:
		if not k in ["shire", "southwell", "remston"]:
			return "Solo Shire Wood, Southwell Forest e Remston."
		tot += int(pos[k])
	var rhp: String = cmd.get("rh", "")
	if not rhp in ["shire", "southwell", "remston"]:
		return "Scegli dove mettere Robin Hood."
	if tot != 3:
		return "Devi disporre esattamente tre Allegri Compari oltre a Robin Hood."
	for k in pos:
		_metti_mm(k, int(pos[k]))
	s["rh"] = {"dove": rhp, "nasc": true}
	_log(RH, "La banda è pronta, Nascosta nei boschi e a Remston.")
	s["attesa"] = {}
	s["fase"] = "gioco"
	return ""

func _cmd_azione(chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var op: String = cmd.get("op", "")
	var box: String = cmd.get("box", op)
	if not box in at["box"]:
		return "Quella casella è già occupata."
	if op == "passa":
		var g := 1 if chi == RH else (ORDINE_BOX.find(box) + 1)
		_soldi(chi, g)
		s["turno"]["box"][box] = chi
		_log(chi, "%s passa (%s): +%d Scellin%s." % [nome_lato(chi), NOMI_BOX[box], g, "o" if g == 1 else "i"])
		s["attesa"] = {}
		return ""
	if op == "evento":
		if not evento_giocabile(chi):
			return "L'Evento non avrebbe effetto per te."
		s["turno"]["box"]["evento"] = chi
		_log(chi, "%s esegue l'Evento." % nome_lato(chi))
		s["attesa"] = {}
		_prima([{"k": "evento", "id": int(s["carta"]), "lato": "u" if chi == RH else "s", "chi": chi}])
		return ""
	if op == "singolo" or op == "pd":
		if not ha_piano_possibile(chi, op == "singolo"):
			return "Non hai nessun Piano possibile."
		s["turno"]["box"][op] = chi
		_log(chi, "%s sceglie %s." % [nome_lato(chi), NOMI_BOX[op]])
		s["attesa"] = {}
		var passi := [{"k": "piano", "chi": chi, "max": 1 if op == "singolo" else 3}]
		if op == "pd":
			passi.append({"k": "gesta", "chi": chi})
		_prima(passi)
		return ""
	return "Scelta non valida."

# =============================================================================
# Piani
# =============================================================================

func _attesa_piano(p: Dictionary) -> void:
	var chi: String = p["chi"]
	var piani: Array = p.get("piani", PIANI_RH if chi == RH else PIANI_SH)
	# togli i piani impossibili
	var ok := []
	for pi in piani:
		if not spazi_piano(chi, pi, p).is_empty():
			ok.append(pi)
	if ok.is_empty():
		_log(chi, "%s non ha Piani possibili." % nome_lato(chi))
		return
	var at := p.duplicate()
	at["tipo"] = "piano"
	at["piani"] = ok
	at.erase("k")
	if not at.has("testo"):
		at["testo"] = "Scegli un Piano e fino a %d spazi." % int(p.get("max", 3)) if int(p.get("max", 3)) > 1 else "Scegli un Piano in un solo spazio."
	s["fase"] = "piano"
	s["attesa"] = at

func costo_piano(pi: String) -> int:
	match pi:
		"recluta", "furtivo":
			return 1
		"assolda", "pattuglia":
			return 2
	return 0

## Spazi in cui il Piano può essere svolto (per Furtivo: origini; per Pattuglia: destinazioni).
func spazi_piano(chi: String, pi: String, opz: Dictionary = {}) -> Array:
	var r := []
	var fissi: Array = opz.get("spazi_ammessi", [])
	for id in Mappa.SPAZI:
		if not fissi.is_empty() and not id in fissi:
			continue
		var ok := false
		match pi:
			"recluta":
				ok = not is_sub(id) and id != Mappa.NOTT and (int(s["disp"]["mm"]) > 0 or (_puo_acc(id) and int(s["sp"][id]["h"]) + int(s["sp"][id]["r"]) > 0) or (int(s["sp"][id]["acc"]) > 0 and rivelati(id) > 0))
			"furtivo":
				ok = mm(id) > 0
			"rapina":
				ok = nascosti(id) > 0 or rh_rivelato_in(id)
			"assolda":
				ok = (id == Mappa.NOTT and int(s["disp"]["sc"]) > 0) or (Mappa.is_comune(id) and s["sp"][id]["st"] == "sub" and int(s["disp"]["sc"]) > 0) or (is_riv(id) and sc(id) > mm(id))
			"pattuglia":
				ok = true
			"cattura":
				ok = sc(id) > 0 and (rivelati(id) > 0 or (int(s["sp"][id]["acc"]) > 0 and mm(id) == 0))
		if ok:
			r.append(id)
	if pi in ["recluta", "furtivo", "assolda", "pattuglia"] and not opz.get("gratis", false):
		if int(s["soldi"][chi]) < costo_piano(pi):
			return []
	return r

func _puo_acc(id: String) -> bool:
	return int(s["disp"]["acc"]) > 0 and int(s["sp"][id]["acc"]) < capienza_acc(id) and id != Mappa.NOTT

func ha_piano_possibile(chi: String, _singolo: bool) -> bool:
	for pi in (PIANI_RH if chi == RH else PIANI_SH):
		if not spazi_piano(chi, pi).is_empty():
			return true
	return false

func _cmd_piano(chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	if cmd.get("salta", false):
		if not at.get("opz", false):
			return "Questo Piano è obbligatorio."
		s["attesa"] = {}
		_log(chi, "%s rinuncia." % nome_lato(chi))
		return ""
	var pi: String = cmd.get("piano", "")
	if not pi in at["piani"]:
		return "Piano non ammesso."
	var gratis := bool(at.get("gratis", false))
	var mx := int(at.get("max", 3))
	var ammessi := spazi_piano(chi, pi, at)
	var det: Dictionary = cmd.get("det", {})
	var spazi: Array = cmd.get("spazi", [])
	if pi == "furtivo":
		spazi = []
		for m in det.get("mosse", []):
			if not m["da"] in spazi:
				spazi.append(m["da"])
	elif pi == "pattuglia":
		for m in det.get("mosse", []):
			if not m["a"] in spazi:
				spazi.append(m["a"])
	if spazi.is_empty():
		return "Scegli almeno uno spazio."
	if spazi.size() > mx:
		return "Al massimo %d spazi." % mx
	var visti := {}
	for id in spazi:
		if visti.has(id):
			return "Ogni spazio una sola volta."
		visti[id] = true
		if not id in ammessi:
			return "%s non è un bersaglio valido." % Mappa.nome(id)
	var costo := 0 if gratis else costo_piano(pi) * spazi.size()
	if int(s["soldi"][chi]) < costo:
		return "Non hai abbastanza Scellini (servono %d)." % costo
	var err := ""
	match pi:
		"recluta":
			err = _piano_recluta(spazi, det)
		"furtivo":
			err = _piano_furtivo(det.get("mosse", []), mx)
		"rapina":
			err = _piano_rapina(spazi, det, int(at.get("bonus", 0)))
		"assolda":
			err = _piano_assolda(spazi)
		"pattuglia":
			err = _piano_pattuglia(spazi, det.get("mosse", []), bool(at.get("rivela_tutti", false)))
		"cattura":
			err = _piano_cattura(spazi)
	if err != "":
		return err
	_soldi(chi, -costo)
	s["attesa"] = {}
	return ""

func _piano_recluta(spazi: Array, det: Dictionary) -> String:
	# controlli
	for id in spazi:
		var scelta: String = det.get(id, "mm")
		var d: Dictionary = s["sp"][id]
		if scelta == "campo" and (not _puo_acc(id) or int(d["h"]) + int(d["r"]) <= 0):
			return "A %s non si può porre un Accampamento." % Mappa.nome(id)
		if scelta == "nascondi" and int(d["acc"]) <= 0:
			return "A %s non c'è un Accampamento." % Mappa.nome(id)
	_log(RH, "Robin Hood Recluta a %s." % ", ".join(spazi.map(func(x): return Mappa.nome(x))))
	for id in spazi:
		var scelta: String = det.get(id, "mm")
		var d: Dictionary = s["sp"][id]
		match scelta:
			"campo":
				_togli_mm(id, 1, true)
				s["disp"]["mm"] += 1
				_metti_acc(id)
			"nascondi":
				d["h"] += d["r"]
				d["r"] = 0
				if rh_in(id):
					s["rh"]["nasc"] = true
				_log(RH, "Tutta la banda a %s torna Nascosta." % Mappa.nome(id))
			_:
				var k := _metti_mm(id, 2 if int(d["acc"]) > 0 else 1)
				_log(RH, "%d Allegr%s Compar%s a %s." % [k, "o" if k == 1 else "i", "e" if k == 1 else "i", Mappa.nome(id)])
				_ev({"tipo": "mm", "sp": id, "n": k})
	return ""

func _piano_furtivo(mosse: Array, mx: int) -> String:
	# Ogni mossa: {da, a, n (Allegri Compari comuni), rh: bool}
	var orig := {}
	var usa_rh := false
	for m in mosse:
		var da: String = m["da"]
		var a: String = m["a"]
		if not adiac(da, a, true) or a == Mappa.OLLERTON:
			return "%s non è adiacente a %s." % [Mappa.nome(a), Mappa.nome(da)]
		orig[da] = int(orig.get(da, 0)) + int(m.get("n", 0))
		if m.get("rh", false):
			if not rh_in(da) or usa_rh:
				return "Robin Hood non è a %s." % Mappa.nome(da)
			usa_rh = true
		if int(m.get("n", 0)) < 0 or (int(m.get("n", 0)) == 0 and not m.get("rh", false)):
			return "Mossa vuota."
	if orig.size() > mx:
		return "Al massimo %d spazi di origine." % mx
	for da in orig:
		if int(orig[da]) > int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]):
			return "A %s non ci sono abbastanza Allegri Compari." % Mappa.nome(da)
	# togli
	var entrano := {}
	for m in mosse:
		_togli_mm(m["da"], int(m.get("n", 0)), true)
		entrano[m["a"]] = int(entrano.get(m["a"], 0)) + int(m.get("n", 0)) + (1 if m.get("rh", false) else 0)
	var rh_a := ""
	for m in mosse:
		if m.get("rh", false):
			rh_a = m["a"]
	# metti
	var tot := 0
	for a in entrano:
		var n := int(entrano[a])
		tot += n
		var riv := is_sub(a) and n + sc(a) > 3
		var comuni := n - (1 if rh_a == a else 0)
		s["sp"][a]["r" if riv else "h"] += comuni
		if rh_a == a:
			s["rh"]["dove"] = a
			s["rh"]["nasc"] = not riv
		_ev({"tipo": "mm", "sp": a, "n": n})
		if riv:
			_log(RH, "%d Allegri Compari entrano a %s ma vengono Rivelati (troppi Scagnozzi)." % [n, Mappa.nome(a)])
	_log(RH, "Robin Hood Muove Furtivamente %d pezz%s da %s." % [tot, "o" if tot == 1 else "i", ", ".join(orig.keys().map(func(x): return Mappa.nome(x)))])
	for m in mosse:
		_ev({"tipo": "muovi", "chi": "mm", "da": m["da"], "a": m["a"], "n": int(m.get("n", 0)) + (1 if m.get("rh", false) else 0)})
	return ""

func _piano_rapina(spazi: Array, det: Dictionary, bonus: int) -> String:
	var passi := []
	for id in spazi:
		var r: Dictionary = det.get(id, {})
		var b: String = r.get("b", "viaggiatore")
		var riv := int(r.get("rivela", 1))
		var con_rh := bool(r.get("rh", false))
		if con_rh and not rh_in(id):
			return "Robin Hood non è a %s." % Mappa.nome(id)
		if riv > int(s["sp"][id]["h"]):
			return "A %s non ci sono %d Allegri Compari Nascosti." % [Mappa.nome(id), riv]
		if riv < 1 and not con_rh:
			return "A %s devi Rivelare almeno un Allegro Compare." % Mappa.nome(id)
		if b == "tesoro" and id != Mappa.NOTT:
			return "Il Tesoro si Rapina solo a Nottingham."
		if b == "carro" and int(r.get("ci", 0)) >= s["sp"][id]["carri"].size():
			return "A %s non c'è quel Carro." % Mappa.nome(id)
		if b == "viaggiatore" and s["viagg"]["mazzo"].is_empty() and s["viagg"]["scarti"].is_empty():
			return "Non ci sono più Viaggiatori."
		passi.append({"k": "rapina", "sp": id, "b": b, "ci": int(r.get("ci", 0)), "rivela": riv, "rh": con_rh, "bonus": bonus})
	_log(RH, "Robin Hood tenta la Rapina a %s." % ", ".join(spazi.map(func(x): return Mappa.nome(x))))
	_prima(passi)
	return ""

func _passo_rapina(p: Dictionary) -> void:
	var id: String = p["sp"]
	# rivela i partecipanti
	var riv := mini(int(p["rivela"]), int(s["sp"][id]["h"]))
	s["sp"][id]["h"] -= riv
	s["sp"][id]["r"] += riv
	var con_rh := bool(p["rh"]) and rh_in(id)
	if con_rh:
		_rivela_rh()
	p["forza"] = riv + (1 if con_rh else 0)
	p["rivela"] = riv
	p["rh"] = con_rh
	_ev({"tipo": "rapina", "sp": id})
	match p["b"]:
		"viaggiatore":
			if s["viagg"]["mazzo"].is_empty():
				s["viagg"]["mazzo"] = _mescola(s["viagg"]["scarti"])
				s["viagg"]["scarti"] = []
				_log("", "Il mazzo Viaggiatori è finito: si rimescolano gli scarti.")
			if s["viagg"]["mazzo"].is_empty():
				_log(RH, "Nessun Viaggiatore da Rapinare.")
				return
			var tv := int(s["viagg"]["mazzo"].pop_front())
			var c := viaggiatore(tv)
			_log(RH, "Sulla strada per %s passa: %s (Difesa %d)." % [Mappa.nome(id), c["titolo"], int(c["difesa"])])
			_ev({"tipo": "viaggiatore", "id": tv})
			if not c.has("s_testo"):
				# Guy di Gisborne: una sola opzione
				_risolvi_rapina(p, tv, "u")
				return
			s["fase"] = "rapina"
			s["attesa"] = {"chi": RH, "tipo": "viaggiatore", "carta": tv, "ctx": p,
				"testo": "Scegli come Rapinare %s." % c["titolo"]}
		"carro":
			var l: Array = s["sp"][id]["carri"]
			var ci := clampi(int(p["ci"]), 0, l.size() - 1)
			if l.is_empty():
				_log(RH, "Il Carro non c'è più.")
				return
			l[ci]["riv"] = true
			_log(RH, "Il Carro a %s è un Carro %s." % [Mappa.nome(id), CARRI[l[ci]["t"]]])
			_risolvi_rapina(p, 0, "")
		"tesoro":
			_risolvi_rapina(p, 0, "")

func _cmd_viaggiatore(cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var o: String = cmd.get("opz", "u")
	var tv := int(at["carta"])
	var p: Dictionary = at["ctx"]
	if o == "s" and viaggiatore(tv)["tipo"] == "richard":
		if int(s["soldi"][RH]) < 3:
			return "Servono 3 Scellini."
	s["attesa"] = {}
	_risolvi_rapina(p, tv, o)
	return ""

func _difesa(p: Dictionary, tv: int) -> int:
	match p["b"]:
		"viaggiatore":
			return int(viaggiatore(tv)["difesa"])
		"carro":
			var l: Array = s["sp"][p["sp"]]["carri"]
			if l.is_empty():
				return 0
			return 2 if l[clampi(int(p["ci"]), 0, l.size() - 1)]["t"] == "tra" else 0
	return 0

func tira(id: String) -> int:
	var dado: Array = DADO_BIANCO if sub_per_rapina(id) else DADO_VERDE
	if s.has("dadi") and not s["dadi"].is_empty():
		s["casuale"] = true
		return int(s["dadi"].pop_front())
	return int(dado[_caso(6)])

func _cattura_rapinatori(p: Dictionary) -> void:
	var id: String = p["sp"]
	var n := mini(int(p["rivela"]), int(s["sp"][id]["r"]))
	s["sp"][id]["r"] -= n
	s["prigione"] += n
	if n > 0:
		_log(SH, "%d Allegr%s Compar%s in Prigione." % [n, "o" if n == 1 else "i", "e" if n == 1 else "i"])
		_ev({"tipo": "prigione", "sp": id, "n": n})
	if p["rh"] and rh_in(id):
		_rh_in_prigione()

func _risolvi_rapina(p: Dictionary, tv: int, o: String) -> void:
	var id: String = p["sp"]
	var c := viaggiatore(tv) if tv > 0 else {}
	# Richard at the Lea, secondo testo: niente tiro
	if tv > 0 and o == "s" and c["tipo"] == "richard":
		_soldi(RH, -3)
		_imposta("retford", "riv")
		if _puo_acc("retford"):
			_metti_acc("retford", "Richard at the Lea")
		s["viagg"]["fuori"].append(tv)
		_log(RH, "Richard at the Lea presta denaro a Robin Hood: Retford si ribella.")
		return
	var dado := tira(id)
	var forza := int(p["forza"]) + dado + int(p.get("bonus", 0))
	var dif := sc(id) + _difesa(p, tv)
	var ok := forza > dif
	_log(RH, "Tiro di Rapina a %s: %d pezzi %+d dado%s = %d contro %d (Scagnozzi %d + Difesa %d): %s." % [
		Mappa.nome(id), int(p["forza"]), dado, (" %+d" % int(p["bonus"])) if int(p.get("bonus", 0)) else "",
		forza, dif, sc(id), _difesa(p, tv), "SUCCESSO" if ok else "fallimento"])
	_ev({"tipo": "dado", "sp": id, "v": dado, "ok": ok, "bianco": sub_per_rapina(id)})
	match p["b"]:
		"tesoro":
			if ok:
				var k := mini(2, int(s["soldi"][SH]))
				_soldi(SH, -k)
				_soldi(RH, k)
				_log(RH, "Robin Hood svuota il Tesoro dello Sceriffo: %d Scellini." % k)
				_sposta_favore(1, "Rapina al Tesoro")
		"carro":
			var l: Array = s["sp"][id]["carri"]
			var ci := clampi(int(p["ci"]), 0, l.size() - 1)
			var t: String = l[ci]["t"]
			if ok:
				l.remove_at(ci)
				s["usati"].append(t)
				var g := 5 if t == "tal" else 2
				_soldi(RH, g)
				_log(RH, "Carro %s Rapinato: +%d Scellini a Robin Hood." % [CARRI[t], g])
				_ev({"tipo": "carro_rapinato", "sp": id})
				if t == "tri":
					_sposta_favore(1, "Tributi Rapinati")
			elif t == "tra":
				_log(SH, "Era una Trappola! I rapinatori sono catturati.")
				_cattura_rapinatori(p)
		"viaggiatore":
			_esito_viaggiatore(p, tv, o, ok)

func _esito_viaggiatore(p: Dictionary, tv: int, o: String, ok: bool) -> void:
	var id: String = p["sp"]
	var c := viaggiatore(tv)
	var dest := "scarti"
	match c["tipo"]:
		"mercante":
			if o == "u":
				if ok: _soldi(RH, 2)
			else:
				if ok:
					_soldi(RH, 4)
					dest = "vittime"
				else:
					_soldi(SH, 2)
		"cavaliere":
			if o == "u":
				if ok: _soldi(RH, 3)
			else:
				if ok:
					_soldi(RH, 5)
					dest = "vittime"
				else:
					_cattura_rapinatori(p)
		"richard":
			if ok: _soldi(RH, 2)
		"monaco":
			if o == "u":
				if ok: _soldi(RH, 1)
			else:
				if ok:
					_soldi(RH, 3)
					dest = "vittime"
				else:
					_imposta(id, "sub")
		"vasaio":
			if o == "u":
				if ok: _soldi(RH, 3)
			else:
				if ok:
					var dove := _spazio_vicino_nottingham(id)
					s["rh"] = {"dove": dove, "nasc": false}
					var k := mini(2, int(s["soldi"][SH]))
					_soldi(SH, -k)
					_soldi(RH, k)
					_log(RH, "Travestito da vasaio, Robin Hood si presenta a %s." % Mappa.nome(dove))
					_sposta_favore(1, "Il Vasaio")
					dest = "vittime"
				else:
					_rh_in_prigione("Il Vasaio")
		"mugnaio":
			if o == "u":
				if ok: _soldi(RH, 2)
			else:
				if ok:
					_soldi(RH, 1)
					_metti_mm(id, 1)
					dest = "vittime"
				else:
					_metti_sc(id, 1)
		"vescovo":
			if o == "u":
				if ok: _soldi(RH, 3)
			else:
				if ok:
					_soldi(RH, 6)
					dest = "vittime"
				else:
					_soldi(SH, 3)
					_imposta(id, "sub")
		"guy":
			if ok:
				dest = "fuori"
				_log(RH, "Guy di Gisborne è sconfitto e lascia la contea!")
			else:
				_cattura_rapinatori(p)
	s["viagg"][dest].append(tv)

func _spazio_vicino_nottingham(preferito: String) -> String:
	if adiac(preferito, Mappa.NOTT, true):
		return preferito
	return "shire"

func _piano_assolda(spazi: Array) -> String:
	_log(SH, "Lo Sceriffo Recluta a %s." % ", ".join(spazi.map(func(x): return Mappa.nome(x))))
	for id in spazi:
		if id == Mappa.NOTT:
			var k := _metti_sc(id, 4)
			_ev({"tipo": "sc", "sp": id, "n": k})
		elif is_riv(id):
			_imposta(id, "sub")
		else:
			var k := _metti_sc(id, 2)
			_ev({"tipo": "sc", "sp": id, "n": k})
	return ""

func _piano_pattuglia(dest: Array, mosse: Array, rivela_tutti: bool) -> String:
	var parte := {}
	for m in mosse:
		if not m["a"] in dest:
			return "Destinazione non scelta."
		if not adiac(m["da"], m["a"], false):
			return "%s non è adiacente a %s." % [Mappa.nome(m["da"]), Mappa.nome(m["a"])]
		parte[m["da"]] = int(parte.get(m["da"], 0)) + int(m["n"])
	for da in parte:
		if int(parte[da]) > sc(da):
			return "A %s non ci sono abbastanza Scagnozzi." % Mappa.nome(da)
	for m in mosse:
		s["sp"][m["da"]]["sc"] -= int(m["n"])
	for m in mosse:
		s["sp"][m["a"]]["sc"] += int(m["n"])
		_ev({"tipo": "muovi", "chi": "sc", "da": m["da"], "a": m["a"], "n": int(m["n"])})
	_log(SH, "Lo Sceriffo Pattuglia a %s." % ", ".join(dest.map(func(x): return Mappa.nome(x))))
	for a in dest:
		var n := sc(a)
		if Mappa.is_foresta(a):
			n = n / 2
		if rivela_tutti and sc(a) > 0:
			n = 99
		var k := _rivela_a_caso(a, n)
		if k > 0:
			_log(SH, "A %s vengono Rivelati %d pezz%s." % [Mappa.nome(a), k, "o" if k == 1 else "i"])
			_ev({"tipo": "rivela", "sp": a, "n": k})
	return ""

func _piano_cattura(spazi: Array) -> String:
	_log(SH, "Lo Sceriffo Cattura a %s." % ", ".join(spazi.map(func(x): return Mappa.nome(x))))
	for id in spazi:
		_cattura_in(id)
	return ""

func _cattura_in(id: String) -> void:
	var n := sc(id)
	if is_riv(id):
		n = n / 2
	var d: Dictionary = s["sp"][id]
	var presi := 0
	while n > 0 and d["r"] > 0:
		d["r"] -= 1
		s["prigione"] += 1
		presi += 1
		n -= 1
	if presi > 0:
		_log(SH, "A %s %d Allegr%s Compar%s finisc%s in Prigione." % [Mappa.nome(id), presi, "o" if presi == 1 else "i", "e" if presi == 1 else "i", "e" if presi == 1 else "ono"])
		_ev({"tipo": "prigione", "sp": id, "n": presi})
	if n > 0 and rh_rivelato_in(id):
		_rh_in_prigione()
		n -= 1
	while n > 0 and d["acc"] > 0 and mm(id) == 0:
		_togli_acc(id)
		n -= 1

# =============================================================================
# Gesta (Azioni)
# =============================================================================

func _attesa_gesta(p: Dictionary) -> void:
	var chi: String = p["chi"]
	var ammesse: Array = p.get("ammesse", GESTA_RH if chi == RH else GESTA_SH)
	var ok := []
	for g in ammesse:
		if gesta_possibile(chi, g, p):
			ok.append(g)
	if ok.is_empty():
		return
	var at := p.duplicate()
	at.erase("k")
	at["tipo"] = "gesta"
	at["ammesse"] = ok
	if not at.has("testo"):
		at["testo"] = "Puoi aggiungere un'Azione (facoltativa)."
	s["fase"] = "gesta"
	s["attesa"] = at

func costo_gesta(g: String, opz: Dictionary = {}) -> int:
	if opz.get("gratis", false):
		return 0
	match g:
		"voltagabbana":
			return 1
		"donare":
			return int(opz.get("costo", 2))
		"disperdere":
			return 3
	return 0

func spazi_gesta(chi: String, g: String, opz: Dictionary = {}) -> Array:
	var r := []
	var qualsiasi := bool(opz.get("qualsiasi_mm", false))
	for id in Mappa.SPAZI:
		var ok := false
		match g:
			"voltagabbana":
				ok = is_riv(id) and mm(id) > 0 and sc(id) > 0
			"donare":
				if opz.get("ignora_sc", false):
					ok = is_sub(id) and Mappa.is_comune(id) and mm(id) > 0
				else:
					ok = is_sub(id) and Mappa.is_comune(id) and mm(id) > 0 and mm(id) >= sc(id)
			"spavalderia":
				if qualsiasi:
					ok = int(s["sp"][id]["h"]) + int(s["sp"][id]["r"]) > 0
				else:
					ok = rh_in(id)
			"ispirare":
				if qualsiasi:
					ok = Mappa.is_comune(id) and not is_pas(id) and int(s["sp"][id]["h"]) > 0
				else:
					ok = Mappa.is_comune(id) and not is_pas(id) and rh_nascosto_in(id)
			"cavalcata":
				ok = Mappa.is_comune(id) and sc(Mappa.NOTT) > 0
			"confisca":
				ok = Mappa.is_comune(id) and sc(id) > 0 and not s["disp"]["carri"].is_empty() and (s["sp"][id]["st"] == "sub" or opz.get("anche_non_sub", false))
			"disperdere":
				ok = Mappa.is_comune(id) and sc(id) > 0 and (mm(id) > 0 or int(s["sp"][id]["acc"]) > 0)
		if ok:
			r.append(id)
	return r

func gesta_possibile(chi: String, g: String, opz: Dictionary = {}) -> bool:
	if int(s["soldi"][chi]) < costo_gesta(g, opz):
		return false
	if g == "spavalderia" and not opz.get("qualsiasi_mm", false) and s["rh"]["dove"] == "prigione":
		return true
	return not spazi_gesta(chi, g, opz).is_empty()

func _cmd_gesta(chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var g: String = cmd.get("g", "nessuna")
	if g == "nessuna" or g == "":
		s["attesa"] = {}
		return ""
	if not g in at["ammesse"]:
		return "Azione non ammessa."
	var spazi := spazi_gesta(chi, g, at)
	var err := ""
	match g:
		"voltagabbana":
			var id: String = cmd.get("sp", "")
			if not id in spazi:
				return "Spazio non valido."
			_soldi(RH, -costo_gesta(g, at))
			_togli_sc(id, 1)
			_metti_mm(id, 1)
			_log(RH, "Voltagabbana a %s: uno Scagnozzo passa con Robin Hood." % Mappa.nome(id))
			_ev({"tipo": "voltagabbana", "sp": id})
		"donare":
			var l: Array = cmd.get("spazi", [])
			var mx := int(at.get("max_donare", 2))
			if l.is_empty() or l.size() > mx:
				return "Scegli da 1 a %d Comuni." % mx
			var c := costo_gesta(g, at) * l.size()
			if int(s["soldi"][RH]) < c:
				return "Servono %d Scellini." % c
			for id in l:
				if not id in spazi:
					return "%s non è valido." % Mappa.nome(id)
			_soldi(RH, -c)
			_log(RH, "Robin Hood Dona ai poveri a %s." % ", ".join(l.map(func(x): return Mappa.nome(x))))
			for id in l:
				_imposta(id, "riv")
		"spavalderia":
			err = _gesta_spavalderia(cmd, at)
		"ispirare":
			var id: String = cmd.get("sp", "")
			if not id in spazi:
				return "Spazio non valido."
			if at.get("qualsiasi_mm", false):
				s["sp"][id]["h"] -= 1
				s["sp"][id]["r"] += 1
			else:
				_rivela_rh()
			_log(RH, "A %s un Allegro Compare Ispira i contadini." % Mappa.nome(id) if at.get("qualsiasi_mm", false) else "Robin Hood Ispira i contadini di %s." % Mappa.nome(id))
			if is_sub(id):
				_imposta(id, "riv")
			else:
				_sposta_favore(1, "Ispirare")
		"cavalcata":
			var id: String = cmd.get("sp", "")
			var n := clampi(int(cmd.get("n", 4)), 1, mini(4, sc(Mappa.NOTT)))
			if not id in spazi:
				return "Spazio non valido."
			s["sp"][Mappa.NOTT]["sc"] -= n
			s["sp"][id]["sc"] += n
			_log(SH, "Cavalcata: %d Scagnozzi da Nottingham a %s." % [n, Mappa.nome(id)])
			_ev({"tipo": "muovi", "chi": "sc", "da": Mappa.NOTT, "a": id, "n": n})
		"confisca":
			var l: Array = cmd.get("conf", [])
			var mx := 2
			if l.is_empty() or l.size() > mx:
				return "Scegli 1 o 2 Comuni."
			var disp: Array = s["disp"]["carri"].duplicate()
			for e in l:
				if not e["sp"] in spazi:
					return "%s non è valido." % Mappa.nome(e["sp"])
				if not e["t"] in disp:
					return "Non hai un Carro di quel tipo."
				disp.erase(e["t"])
			for e in l:
				s["disp"]["carri"].erase(e["t"])
				s["sp"][e["sp"]]["carri"].append({"t": e["t"], "riv": false})
				_log(SH, "Confisca a %s: un Carro parte verso Nottingham." % Mappa.nome(e["sp"]))
				_ev({"tipo": "nuovo_carro", "sp": e["sp"]})
				_imposta(e["sp"], "riv")
		"disperdere":
			var id: String = cmd.get("sp", "")
			if not id in spazi:
				return "Spazio non valido."
			_soldi(SH, -costo_gesta(g, at))
			_log(SH, "Lo Sceriffo Disperde la gente di %s." % Mappa.nome(id))
			_disperdi(id, 2)
			_imposta(id, "riv")
	if err != "":
		return err
	s["attesa"] = {}
	return ""

func _disperdi(id: String, n: int) -> void:
	var d: Dictionary = s["sp"][id]
	for i in n:
		if d["r"] > 0:
			d["r"] -= 1
			s["disp"]["mm"] += 1
		elif rh_rivelato_in(id):
			s["rh"] = {"dove": "disp", "nasc": true}
			_log(SH, "Robin Hood è costretto alla fuga.")
		elif nascosti(id) > 0:
			if _togli_nascosto_a_caso(id) == "rh":
				s["rh"] = {"dove": "disp", "nasc": true}
				_log(SH, "Robin Hood è costretto alla fuga.")
			else:
				s["disp"]["mm"] += 1
		elif d["acc"] > 0:
			_togli_acc(id)
	_ev({"tipo": "disperdi", "sp": id})

func _gesta_spavalderia(cmd: Dictionary, at: Dictionary) -> String:
	if not at.get("qualsiasi_mm", false) and s["rh"]["dove"] == "prigione":
		var a: String = cmd.get("rh_a", "")
		if not (a == Mappa.NOTT or adiac(a, Mappa.NOTT, true)):
			return "Robin Hood evade a Nottingham o in uno spazio adiacente."
		s["rh"] = {"dove": a, "nasc": false}
		_log(RH, "Robin Hood evade dalla Prigione e ricompare a %s!" % Mappa.nome(a))
		_ev({"tipo": "evasione", "a": a})
		return ""
	var da: String = cmd.get("da", s["rh"]["dove"])
	var a: String = cmd.get("rh_a", "")
	if not adiac(da, a, true):
		return "Destinazione non adiacente."
	var comp_a: String = cmd.get("comp_a", "")
	if at.get("qualsiasi_mm", false):
		if int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]) <= 0:
			return "Nessun Allegro Compare lì."
		var altri := int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]) - 1 + (1 if rh_in(da) else 0)
		if comp_a != "" and (altri <= 0 or not adiac(da, comp_a, true)):
			return "Il compagno non può muovere lì."
		_togli_mm(da, 1, true)
		s["sp"][a]["h"] += 1
		if comp_a != "":
			if int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]) > 0:
				_togli_mm(da, 1, true)
				s["sp"][comp_a]["h"] += 1
			else:
				s["rh"] = {"dove": comp_a, "nasc": true}
	else:
		if not rh_in(da):
			return "Robin Hood non è lì."
		if comp_a != "":
			if int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]) <= 0 or not adiac(da, comp_a, true):
				return "Il compagno non può muovere lì."
			_togli_mm(da, 1, true)
			s["sp"][comp_a]["h"] += 1
		s["rh"] = {"dove": a, "nasc": true}
	_log(RH, "Spavalderia! Due figure sfrecciano via da %s." % Mappa.nome(da) if comp_a != "" else "Spavalderia! Una figura sfreccia via da %s." % Mappa.nome(da))
	_ev({"tipo": "muovi", "chi": "mm", "da": da, "a": a, "n": 1})
	if comp_a != "":
		_ev({"tipo": "muovi", "chi": "mm", "da": da, "a": comp_a, "n": 1})
	return ""

# =============================================================================
# Ispezione Reale
# =============================================================================

func _passo_ispezione(p: Dictionary) -> void:
	var f: String = p["f"]
	s["fase"] = "ispezione"
	s["ri_fase"] = f
	match f:
		"disordini":
			var n := comuni_sottomessi()
			_log("", "=== Ispezione Reale: Fase dei Disordini (%d Comuni Sottomessi) ===" % n)
			_ev({"tipo": "ispezione", "f": f})
			if n >= 5:
				_sposta_favore(-1, "5+ Comuni Sottomessi")
			elif n >= 3:
				_sposta_favore(1, "3-4 Comuni Sottomessi")
			elif n >= 1:
				_sposta_favore(2, "1-2 Comuni Sottomessi")
			else:
				_sposta_favore(3, "nessun Comune Sottomesso")
			var fv := int(s["favore"])
			if fv >= 5:
				_fine("rh", "La Giustizia trionfa: Favore Reale a Giustizia %d." % fv)
				return
			if fv <= -5:
				_fine("sh", "L'Ordine regna: Favore Reale a Ordine %d." % (-fv))
				return
			if p.get("ultima", false):
				_fine_partita_favore("Re Riccardo è tornato dalle Crociate")
				return
			_prima([{"k": "ri", "f": "furbizia"}])
		"furbizia":
			var n := int(s["sp"]["shire"]["acc"]) + int(s["sp"]["southwell"]["acc"]) + int(s["sp"]["ollerton"]["acc"])
			_soldi(RH, n)
			_log(RH, "Fase della Furbizia: Robin Hood riceve %d Scellin%s dagli Accampamenti nelle Foreste." % [n, "o" if n == 1 else "i"])
			_ev({"tipo": "ispezione", "f": f})
			_prima([
				{"k": "piano", "chi": RH, "max": 1, "piani": ["rapina"], "opz": true, "testo": "Furbizia: puoi tentare una Rapina in un solo spazio."},
				{"k": "gesta", "chi": RH, "ammesse": ["donare"], "max_donare": 2, "testo": "Furbizia: puoi Donare in sino a due Comuni."},
				{"k": "ri", "f": "prigione"},
			])
		"prigione":
			if s["rh"]["dove"] == "prigione":
				s["rh"] = {"dove": "disp", "nasc": true}
				_log(RH, "Robin Hood esce di Prigione.")
			var k := int(s["prigione"]) / 2
			s["prigione"] -= k
			s["disp"]["mm"] += k
			if k > 0:
				_log(RH, "%d Allegr%s Compar%s esc%s di Prigione." % [k, "o" if k == 1 else "i", "e" if k == 1 else "i", "e" if k == 1 else "ono"])
			_prima([{"k": "ri", "f": "governo"}])
		"governo":
			var n := comuni_sottomessi() + 1
			_soldi(SH, n)
			_log(SH, "Fase del Governo: lo Sceriffo riscuote %d Scellini dagli spazi Sottomessi." % n)
			_ev({"tipo": "ispezione", "f": f})
			for c in Mappa.COMUNI:
				if is_riv(c) and sc(c) > 1:
					var k := _togli_sc(c, sc(c) / 2)
					_log(SH, "%s: %d Scagnozz%s abbandon%s il Comune In Rivolta." % [Mappa.nome(c), k, "o" if k == 1 else "i", "a" if k == 1 else "ano"])
			for c in Mappa.COMUNI:
				if is_riv(c) and sc(c) > mm(c):
					_imposta(c, "sub")
			_prima([{"k": "ri", "f": "rischiera_sh"}])
		"rischiera_sh":
			_ev({"tipo": "ispezione", "f": "rischiera"})
			s["attesa"] = {"chi": SH, "tipo": "rischiera_sh", "testo": "Rischieramento: sposta gli Scagnozzi dai Comuni In Rivolta e dalle Foreste in spazi Sottomessi; gli altri possono tornare a Nottingham."}
			_prima([{"k": "ri", "f": "rischiera_rh"}])
		"rischiera_rh":
			for id in Mappa.SPAZI:
				s["sp"][id]["h"] += s["sp"][id]["r"]
				s["sp"][id]["r"] = 0
			if rh_sulla_mappa():
				s["rh"]["nasc"] = true
			s["attesa"] = {"chi": RH, "tipo": "rischiera_rh", "testo": "Rischieramento: la banda deve lasciare gli spazi Sottomessi per le Foreste o i Comuni con un Accampamento."}
			_prima([{"k": "ri", "f": "reset"}])
		"reset":
			s["viagg"]["mazzo"] = _mescola(s["viagg"]["mazzo"] + s["viagg"]["scarti"])
			s["viagg"]["scarti"] = []
			s["primo"] = RH
			s["ballata"] += 1
			s.erase("ri_fase")
			_log("", "=== Fase di Ripristino: inizia la Ballata %d ===" % int(s["ballata"]))
			_ev({"tipo": "ispezione", "f": f})

## Spazi Sottomessi in cui gli Scagnozzi possono rischierarsi.
func rischieramento_sh_obbligati() -> Array:
	var r := []
	for id in Mappa.SPAZI:
		if sc(id) > 0 and (is_riv(id) or Mappa.is_foresta(id)):
			r.append(id)
	return r

func _cmd_rischiera_sh(cmd: Dictionary) -> String:
	# cmd: {mosse: [{da, a, n}]}
	var mosse: Array = cmd.get("mosse", [])
	var resto := {}
	for id in Mappa.SPAZI:
		resto[id] = sc(id)
	for m in mosse:
		var da: String = m["da"]
		var a: String = m["a"]
		var n := int(m["n"])
		if n <= 0:
			continue
		if not is_sub(a):
			return "Gli Scagnozzi si rischierano solo in spazi Sottomessi."
		var obbl := is_riv(da) or Mappa.is_foresta(da)
		if not obbl and a != Mappa.NOTT:
			return "Da %s gli Scagnozzi possono solo tornare a Nottingham." % Mappa.nome(da)
		resto[da] -= n
		if resto[da] < 0:
			return "A %s non ci sono abbastanza Scagnozzi." % Mappa.nome(da)
	for id in Mappa.SPAZI:
		if (is_riv(id) or Mappa.is_foresta(id)) and resto[id] > 0:
			return "Devi spostare tutti gli Scagnozzi da %s." % Mappa.nome(id)
	for m in mosse:
		if int(m["n"]) > 0:
			s["sp"][m["da"]]["sc"] -= int(m["n"])
			s["sp"][m["a"]]["sc"] += int(m["n"])
			_ev({"tipo": "muovi", "chi": "sc", "da": m["da"], "a": m["a"], "n": int(m["n"])})
	s["disp"]["carri"] += s["usati"]
	s["usati"] = []
	_log(SH, "Lo Sceriffo rischiera i suoi Scagnozzi; i Carri Usati tornano Disponibili.")
	s["attesa"] = {}
	return ""

## Spazi dove la banda può rischierarsi: Foreste e Comuni con un Accampamento.
func rifugi_rh() -> Array:
	var r := []
	for id in Mappa.SPAZI:
		if Mappa.is_foresta(id) or (Mappa.is_comune(id) and int(s["sp"][id]["acc"]) > 0):
			r.append(id)
	return r

func _cmd_rischiera_rh(cmd: Dictionary) -> String:
	# cmd: {mosse: [{da, a, n, rh}], rh_foresta: id, scambio: id}
	var mosse: Array = cmd.get("mosse", [])
	var rif := rifugi_rh()
	var resto := {}
	for id in Mappa.SPAZI:
		resto[id] = int(s["sp"][id]["h"])
	var rh_dove: String = s["rh"]["dove"]
	var rh_mosso := ""
	for m in mosse:
		var n := int(m.get("n", 0))
		if not m["a"] in rif:
			return "La banda si rischiera solo in Foreste o Comuni con Accampamento."
		resto[m["da"]] -= n
		if resto[m["da"]] < 0:
			return "Non ci sono abbastanza Allegri Compari a %s." % Mappa.nome(m["da"])
		if m.get("rh", false):
			if rh_dove != m["da"]:
				return "Robin Hood non è lì."
			rh_mosso = m["a"]
	for id in Mappa.SPAZI:
		if is_sub(id) and (resto[id] > 0 or (rh_dove == id and rh_mosso == "")):
			return "Devi lasciare %s, che è Sottomesso." % Mappa.nome(id)
	var rf: String = cmd.get("rh_foresta", "")
	if rh_dove == "disp" and not rf in Mappa.FORESTE:
		return "Metti Robin Hood in una Foresta."
	for m in mosse:
		var n := int(m.get("n", 0))
		s["sp"][m["da"]]["h"] -= n
		s["sp"][m["a"]]["h"] += n
		if n > 0:
			_ev({"tipo": "muovi", "chi": "mm", "da": m["da"], "a": m["a"], "n": n})
	if rh_mosso != "":
		s["rh"]["dove"] = rh_mosso
	if rh_dove == "disp":
		s["rh"] = {"dove": rf, "nasc": true}
	# scambio segreto
	var sw: String = cmd.get("scambio", "")
	if sw != "" and rh_sulla_mappa() and sw != s["rh"]["dove"] and int(s["sp"][sw]["h"]) > 0:
		var vecchio: String = s["rh"]["dove"]
		s["sp"][sw]["h"] -= 1
		s["sp"][vecchio]["h"] += 1
		s["rh"]["dove"] = sw
	_log(RH, "La banda si rischiera, tutta Nascosta: dov'è Robin Hood?")
	s["attesa"] = {}
	return ""

# =============================================================================
# Fine partita
# =============================================================================

func _fine(chi: String, motivo: String) -> void:
	s["fine"] = {"v": chi, "motivo": motivo}
	s["attesa"] = {}
	s["fase"] = "fine"
	_log(chi, "VITTORIA di %s! %s" % ["Robin Hood" if chi == RH else "lo Sceriffo", motivo])
	_ev({"tipo": "fine", "v": chi})

func _fine_partita_favore(motivo: String) -> void:
	var fv := int(s["favore"])
	if fv > 0:
		_fine("rh", "%s e nomina Robin Hood giusto governatore del Nottinghamshire (Giustizia %d)." % [motivo, fv])
	else:
		_fine("sh", "%s e premia il fedele Sceriffo per l'ordine mantenuto (Ordine %d)." % [motivo, -fv])

# =============================================================================
# Eventi
# =============================================================================

## Il giocatore ha almeno un modo di eseguire il proprio lato dell'Evento corrente?
func evento_giocabile(chi: String) -> bool:
	var id := int(s["carta"])
	var lato := "u" if chi == RH else "s"
	return not campi_evento(id, lato).has("impossibile")

## Moduli dei parametri degli Eventi: ritorna {campi: [...]} o {impossibile: true}.
## Tipi di campo: spazio (opzioni), numero (min,max), prendi (opzioni, max: quanti pezzi da più spazi), si_no, confine, carro.
func campi_evento(id: int, lato: String) -> Dictionary:
	var c: Array = []
	match "%d%s" % [id, lato]:
		"2u", "2s", "4s", "7s":
			pass
		"4u":
			var o := _spazi(func(x): return int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0 and not rh_in(x))
			if o.is_empty() or s["rh"]["dove"] == "fuori":
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Allegro Compare da scambiare con Robin Hood"})
		"5u":
			if not (rh_sulla_mappa() and s["rh"]["nasc"]):
				return {"impossibile": true}
		"5s":
			var o := _spazi(func(x): return is_riv(x) and rivelati(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune In Rivolta da Sottomettere"})
		"6u":
			var o := _spazi(func(x): return Mappa.is_comune(x) and rivelati(x) > 0)
			if o.is_empty():
				o = _spazi(func(x): return Mappa.is_comune(x) and mm(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune in cui Nascondere la banda"})
		"6s":
			if not rh_sulla_mappa():
				return {"impossibile": true}
		"7u":
			var o := _spazi(func(x): return Mappa.is_comune(x) and sc(x) == 0 and s["sp"][x]["st"] == "sub")
			if o.is_empty():
				o = _spazi(func(x): return Mappa.is_comune(x) and sc(x) == 0 and not is_pas(x))
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune senza Scagnozzi da porre In Rivolta"})
		"9u":
			if not (rh_sulla_mappa() and s["rh"]["nasc"] and Mappa.is_comune(s["rh"]["dove"]) and _puo_acc(s["rh"]["dove"])):
				return {"impossibile": true}
		"9s":
			if not rh_sulla_mappa():
				return {"impossibile": true}
		"10u":
			var o := _spazi(func(x): return adiac(x, Mappa.NOTT, true) and int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0)
			if o.is_empty() and not (rh_sulla_mappa() and adiac(s["rh"]["dove"], Mappa.NOTT, true)):
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "prendi", "opzioni": o, "max": 4, "rh": rh_sulla_mappa() and adiac(s["rh"]["dove"], Mappa.NOTT, true), "testo": "Allegri Compari da portare a Nottingham"})
		"10s":
			var o := _spazi(func(x): return Mappa.is_comune(x) and sc(x) > 0)
			if o.is_empty() or s["disp"]["carri"].is_empty():
				return {"impossibile": true}
			c.append({"k": "spazi", "tipo": "spazi", "opzioni": o, "max": mini(2, s["disp"]["carri"].size()), "testo": "Comuni in cui Confiscare"})
			c.append({"k": "tipi", "tipo": "carri", "testo": "Tipo dei Carri"})
		"11u":
			if int(s["prigione"]) <= 0 and s["rh"]["dove"] != "prigione":
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": vicini(Mappa.NOTT, true), "testo": "Spazio adiacente a Nottingham"})
		"11s":
			var o := _spazi(func(x): return mm(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Spazio in cui Rivelare e Catturare"})
		"12u":
			var o := _spazi(func(x): return Mappa.lungo_fiume(x) and int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) + (1 if rh_in(x) else 0) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "spazio", "opzioni": o, "testo": "Da quale spazio lungo un Fiume"})
			c.append({"k": "a", "tipo": "spazio", "opzioni": _spazi(func(x): return Mappa.lungo_fiume(x)), "testo": "A quale spazio lungo un Fiume"})
			c.append({"k": "n", "tipo": "numero", "min": 0, "max": 10, "testo": "Quanti Allegri Compari"})
			c.append({"k": "rh", "tipo": "si_no", "testo": "Con Robin Hood (se è lì)"})
		"12s":
			if not s["ponte"].is_empty():
				return {"impossibile": true}
			c.append({"k": "confine", "tipo": "confine", "opzioni": range(Mappa.FIUMI.size()), "testo": "Confine di Fiume per il Ponte"})
		"13u":
			var o := _spazi(func(x): return not s["sp"][x]["carri"].is_empty())
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "a", "tipo": "spazio", "opzioni": o, "testo": "Spazio con un Carro"})
			c.append({"k": "da", "tipo": "prendi", "opzioni": _spazi(func(x): return int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0), "max": 10, "rh": rh_sulla_mappa(), "testo": "Allegri Compari da muovere"})
		"13s":
			var o := _spazi(func(x): return Mappa.is_foresta(x) and nascosti(x) > 0)
			if o.is_empty():
				o = _spazi(func(x): return Mappa.is_foresta(x))
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Foresta"})
		"15u":
			if int(s["disp"]["acc"]) <= 0:
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": Mappa.FORESTE.duplicate(), "testo": "Foresta per il nuovo Accampamento"})
		"15s", "18s":
			pass
		"17u":
			if not (rh_sulla_mappa() and s["rh"]["nasc"]):
				return {"impossibile": true}
			var o := _spazi(func(x): return Mappa.is_comune(x) and adiac(x, s["rh"]["dove"], true) and not is_pas(x))
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune adiacente da porre In Rivolta"})
		"17s":
			if not rh_sulla_mappa():
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "prendi", "opzioni": _spazi(func(x): return sc(x) > 0 and x != s["rh"]["dove"]), "max": 2, "testo": "Scagnozzi da portare da Robin Hood"})
		"18u":
			var o := _spazi(func(x): return nascosti(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Spazio"})
			c.append({"k": "n", "tipo": "numero", "min": 0, "max": 11, "testo": "Quanti Allegri Compari Rivelare"})
		"19u":
			if int(s["prigione"]) < 2:
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": vicini(Mappa.NOTT, true), "testo": "Spazio adiacente a Nottingham"})
		"19s":
			if int(s["prigione"]) <= 0:
				return {"impossibile": true}
			c.append({"k": "n", "tipo": "numero", "min": 0, "max": int(s["prigione"]), "testo": "Quanti Allegri Compari liberare"})
		"20u":
			if int(s["disp"]["acc"]) <= 0 or int(s["sp"]["ollerton"]["acc"]) > 0:
				return {"impossibile": true}
		"20s":
			var o := _spazi(func(x): return Mappa.is_foresta(x) and int(s["sp"][x]["acc"]) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Foresta con l'Accampamento da distruggere"})
		"21u":
			if not (rh_sulla_mappa() and s["rh"]["nasc"]):
				return {"impossibile": true}
			var rd: String = s["rh"]["dove"]
			c.append({"k": "da", "tipo": "prendi", "opzioni": _spazi(func(x): return adiac(x, rd, true) and int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0), "max": 3, "testo": "Allegri Compari da chiamare col corno"})
		"21s":
			var n: int = (s["viagg"]["vittime"].size() + 1) / 2
			if n <= 0 or int(s["disp"]["sc"]) <= 0:
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "prendi", "opzioni": Mappa.COMUNI.duplicate(), "max": n, "nuovi": true, "testo": "Dove porre gli Scagnozzi"})
		"22u":
			pass
		"22s":
			var o := _spazi(func(x): return not s["sp"][x]["carri"].is_empty())
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Carro da muovere di 2 spazi"})
		"23u":
			var o := _spazi(func(x): return Mappa.is_comune(x) and is_sub(x) and mm(x) > 0)
			if o.is_empty() or int(s["soldi"][RH]) < 1:
				return {"impossibile": true}
			c.append({"k": "spazi", "tipo": "spazi", "opzioni": o, "max": mini(3, int(s["soldi"][RH])), "testo": "Comuni in cui Donare (1 Scellino l'uno)"})
		"23s":
			var o := _spazi(func(x): return sc(x) > 0 and nascosti(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Spazio da perquisire"})
		"24u":
			pass
		"24s":
			var o := _spazi(func(x): return not s["sp"][x]["carri"].is_empty())
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "carro", "tipo": "spazio", "opzioni": o, "testo": "Carro da togliere"})
			c.append({"k": "sp", "tipo": "spazio", "opzioni": _spazi(func(x): return Mappa.is_comune(x) and not is_pas(x) and not is_sub(x)), "testo": "Comune da porre Sottomesso"})
		"25u":
			var o := _spazi(func(x): return Mappa.is_comune(x) and s["sp"][x]["st"] == "sub")
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune che diventa Passivo"})
		"25s":
			var o := _spazi(func(x): return is_riv(x))
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune In Rivolta da Sottomettere"})
		"26u":
			var o := _spazi(func(x): return sc(x) > 0)
			if o.is_empty() or int(s["soldi"][RH]) < 1:
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Scagnozzo da corrompere"})
		"26s":
			var o := _spazi(func(x): return int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0)
			if o.is_empty() or int(s["soldi"][SH]) < 2:
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Spazio"})
			c.append({"k": "n", "tipo": "numero", "min": 1, "max": 2, "testo": "Quanti Allegri Compari"})
		"27u":
			var o := _spazi(func(x): return Mappa.is_comune(x) and sc(x) > 0 and vicini(x, true).any(func(v): return nascosti(v) > 0))
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Comune in cui entra l'Allegro Compare"})
			c.append({"k": "da", "tipo": "spazio", "opzioni": _spazi(func(x): return nascosti(x) > 0 and o.any(func(y): return adiac(x, y, true))), "testo": "Da quale spazio adiacente"})
		"27s":
			var tot := 0
			for x in Mappa.SPAZI:
				tot += int(s["sp"][x]["r"])
			if tot <= 0:
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "prendi", "opzioni": _spazi(func(x): return int(s["sp"][x]["r"]) > 0), "max": 2, "testo": "Allegri Compari Rivelati da impiccare"})
		"28u":
			if sc(Mappa.NOTT) <= 0:
				return {"impossibile": true}
			c.append({"k": "n", "tipo": "numero", "min": 1, "max": mini(2, sc(Mappa.NOTT)), "testo": "Quanti Scagnozzi sostituire"})
		"28s":
			var o := _spazi(func(x): return adiac(x, Mappa.NOTT, false) and mm(x) > 0)
			if o.is_empty():
				return {"impossibile": true}
			c.append({"k": "da", "tipo": "prendi", "opzioni": o, "max": 2, "testo": "Allegri Compari da cacciare"})
		"29u":
			var o := _spazi(func(x): return mm(x) > 0)
			if o.is_empty() or int(s["soldi"][RH]) < 1:
				return {"impossibile": true}
			c.append({"k": "sp", "tipo": "spazio", "opzioni": o, "testo": "Spazio delle nozze"})
			c.append({"k": "n", "tipo": "numero", "min": 0, "max": 2, "testo": "Scagnozzi da togliere dal gioco"})
		"29s":
			c.append({"k": "sp", "tipo": "spazio", "opzioni": Mappa.COMUNI.duplicate(), "testo": "Comune per i nuovi Scagnozzi"})
			c.append({"k": "n", "tipo": "numero", "min": 0, "max": 2, "testo": "Quanti Scagnozzi"})
		_:
			return {"impossibile": true}
	return {"campi": c}

func _spazi(f: Callable) -> Array:
	var r := []
	for x in Mappa.SPAZI:
		if f.call(x):
			r.append(x)
	return r

func _attesa_evento(p: Dictionary) -> void:
	var id := int(p["id"])
	var lato: String = p["lato"]
	var ce := campi_evento(id, lato)
	var c := carta(id)
	s["fase"] = "evento"
	if ce.has("impossibile"):
		_log(p["chi"], "L'Evento non ha effetto.")
		return
	s["attesa"] = {"chi": p["chi"], "tipo": "evento", "id": id, "lato": lato, "campi": ce["campi"],
		"testo": "%s: %s" % [c.get(lato + "_titolo", c["titolo"]), c.get(lato + "_testo", "")]}

func _cmd_evento(chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var id := int(at["id"])
	var lato: String = at["lato"]
	var p: Dictionary = cmd.get("p", {})
	# controllo dei campi semplici
	for f in at["campi"]:
		var v = p.get(f["k"])
		match f["tipo"]:
			"spazio":
				if not v in f["opzioni"]:
					return "Scegli: %s." % f["testo"]
			"spazi":
				if not v is Array or v.is_empty() or v.size() > int(f["max"]):
					return "Scegli da 1 a %d spazi." % int(f["max"])
				for x in v:
					if not x in f["opzioni"]:
						return "%s non è valido." % Mappa.nome(x)
			"numero":
				if v == null or int(v) < int(f["min"]) or int(v) > int(f["max"]):
					return "Numero non valido."
			"prendi":
				if not v is Dictionary:
					return "Scegli i pezzi."
				var tot := 0
				for x in v:
					if not x in f["opzioni"]:
						return "%s non è valido." % Mappa.nome(x)
					tot += int(v[x])
				if p.get("rh", false):
					tot += 1
				if tot > int(f["max"]):
					return "Al massimo %d." % int(f["max"])
	var err := _applica_evento(chi, id, lato, p)
	if err != "":
		return err
	s["attesa"] = {}
	return ""

func _applica_evento(chi: String, id: int, lato: String, p: Dictionary) -> String:
	var c := carta(id)
	_log(chi, "Evento «%s»: %s." % [c["titolo"], c.get(lato + "_titolo", "")])
	match "%d%s" % [id, lato]:
		"2u":
			s["viagg"]["mazzo"].append(11)
			s["viagg"]["parte"].erase(11)
			_togli_viaggiatore("cavaliere", "fuori")
			s["viagg"]["mazzo"] = _mescola(s["viagg"]["mazzo"])
			_log(RH, "Il Vescovo di Hereford si mette in viaggio; un Cavaliere lascia la contea.")
		"2s":
			_soldi(SH, 2)
			_togli_viaggiatore("monaco", "vittime")
		"4u":
			var x: String = p["sp"]
			var vecchio: String = s["rh"]["dove"]
			_togli_mm(x, 1, false)
			if vecchio in Mappa.SPAZI:
				s["sp"][vecchio]["r"] += 1
			elif vecchio == "prigione":
				s["prigione"] += 1
			else:
				s["disp"]["mm"] += 1
			s["rh"] = {"dove": x, "nasc": true}
			_log(RH, "Un sosia prende il posto di Robin Hood!")
		"4s":
			s["viagg"]["mazzo"].append(12)
			s["viagg"]["parte"].erase(12)
			_togli_viaggiatore("monaco", "fuori")
			s["viagg"]["mazzo"] = _mescola(s["viagg"]["mazzo"])
			_log(SH, "Guy di Gisborne pattuglia le strade.")
		"5u":
			var x: String = s["rh"]["dove"]
			_rivela_rh()
			_metti_mm(x, 1)
			_soldi(RH, 2)
		"5s":
			_imposta(p["sp"], "sub")
		"6u":
			var x: String = p["sp"]
			s["sp"][x]["h"] += s["sp"][x]["r"]
			s["sp"][x]["r"] = 0
			if rh_in(x):
				s["rh"]["nasc"] = true
			_sposta_favore(1, "Prioressa di Kirklees")
		"6s":
			var x: String = s["rh"]["dove"]
			s["rh"] = {"dove": "disp", "nasc": true}
			_log(SH, "Robin Hood, avvelenato, si ritira da %s." % Mappa.nome(x))
			if int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0:
				_togli_mm(x, 1, true)
				s["disp"]["mm"] += 1
		"7u":
			_imposta(p["sp"], "riv")
			_sposta_favore(1, "Rivolta degli Yeomen")
		"7s":
			if comuni_sottomessi() > comuni_in_rivolta():
				_sposta_favore(-1, "Rivolta soppressa")
		"9u":
			var x: String = s["rh"]["dove"]
			_rivela_rh()
			_metti_acc(x, "Bandito Sociale")
			_soldi(RH, 2)
		"9s":
			var x: String = s["rh"]["dove"]
			_rivela_rh()
			_imposta(x, "sub")
		"10u":
			var tot := 0
			for x in p["da"]:
				var n := int(p["da"][x])
				_togli_mm(x, n, true)
				s["sp"][Mappa.NOTT]["h"] += n
				tot += n
				_ev({"tipo": "muovi", "chi": "mm", "da": x, "a": Mappa.NOTT, "n": n})
			if p.get("rh", false) and rh_sulla_mappa() and adiac(s["rh"]["dove"], Mappa.NOTT, true):
				s["rh"] = {"dove": Mappa.NOTT, "nasc": true}
				tot += 1
			_log(RH, "%d Allegri Compari si confondono tra gli esattori a Nottingham." % tot)
			_prima([{"k": "piano", "chi": RH, "max": 1, "piani": ["rapina"], "gratis": true, "opz": true, "spazi_ammessi": [Mappa.NOTT], "testo": "Puoi tentare una Rapina a Nottingham."}])
		"10s":
			var tipi: Array = p.get("tipi", [])
			var i := 0
			for x in p["spazi"]:
				var t: String = tipi[i] if i < tipi.size() else ""
				if not t in s["disp"]["carri"]:
					if s["disp"]["carri"].is_empty():
						break
					t = s["disp"]["carri"][0]
				s["disp"]["carri"].erase(t)
				s["sp"][x]["carri"].append({"t": t, "riv": false})
				_ev({"tipo": "nuovo_carro", "sp": x})
				_imposta(x, "riv")
				i += 1
		"11u":
			var x: String = p["sp"]
			var n := int(s["prigione"])
			s["prigione"] = 0
			s["sp"][x]["r"] += n
			if s["rh"]["dove"] == "prigione":
				s["rh"] = {"dove": x, "nasc": false}
			_log(RH, "La Grande Fuga: i prigionieri evadono verso %s." % Mappa.nome(x))
			_ev({"tipo": "evasione", "a": x})
		"11s":
			var x: String = p["sp"]
			s["sp"][x]["r"] += s["sp"][x]["h"]
			s["sp"][x]["h"] = 0
			_rivela_rh() if rh_in(x) else null
			if sc(x) > 0:
				_cattura_in(x)
		"12u":
			var da: String = p["da"]
			var a: String = p["a"]
			if da == a or not Mappa.lungo_fiume(a):
				return "Scegli due spazi diversi lungo un Fiume."
			var n := mini(int(p.get("n", 0)), int(s["sp"][da]["h"]) + int(s["sp"][da]["r"]))
			_togli_mm(da, n, true)
			s["sp"][a]["h"] += n
			if p.get("rh", false) and rh_in(da):
				s["rh"] = {"dove": a, "nasc": true}
				n += 1
			_ev({"tipo": "muovi", "chi": "mm", "da": da, "a": a, "n": n})
			_log(RH, "%d pezzi risalgono il fiume in barca fino a %s." % [n, Mappa.nome(a)])
		"12s":
			s["ponte"] = Mappa.FIUMI[int(p["confine"])].duplicate()
			_log(SH, "Un nuovo Ponte unisce %s e %s." % [Mappa.nome(s["ponte"][0]), Mappa.nome(s["ponte"][1])])
			_sposta_favore(-1, "Barche e Ponti")
		"13u":
			var a: String = p["a"]
			var tot := 0
			for x in p["da"]:
				if x == a:
					continue
				var n := int(p["da"][x])
				_togli_mm(x, n, true)
				s["sp"][a]["h"] += n
				tot += n
				_ev({"tipo": "muovi", "chi": "mm", "da": x, "a": a, "n": n})
			if p.get("rh", false) and rh_sulla_mappa():
				s["rh"] = {"dove": a, "nasc": true}
			s["sp"][a]["h"] += s["sp"][a]["r"]
			s["sp"][a]["r"] = 0
			if rh_in(a):
				s["rh"]["nasc"] = true
			_prima([{"k": "piano", "chi": RH, "max": 1, "piani": ["rapina"], "gratis": true, "opz": false, "spazi_ammessi": [a], "testo": "Imboscata: tenta la Rapina."}])
		"13s":
			var x: String = p["sp"]
			s["sp"][x]["r"] += s["sp"][x]["h"]
			s["sp"][x]["h"] = 0
			if rh_in(x):
				_rivela_rh()
			_sposta_favore(-1, "Imboscata scoperta")
		"15u":
			s["disp"]["acc"] -= 1
			s["sp"][p["sp"]]["acc"] += 1
			_log(RH, "Will Scarlet costruisce un Accampamento a %s." % Mappa.nome(p["sp"]))
			_ev({"tipo": "acc", "sp": p["sp"]})
			_sposta_favore(1, "Will Scarlet")
		"15s":
			_rivela_rh()
			_prima([{"k": "piano", "chi": SH, "max": 1, "piani": ["pattuglia"], "gratis": true, "opz": true, "testo": "Pattuglia Singola gratuita."}])
		"17u":
			_rivela_rh()
			_imposta(p["sp"], "riv")
			_sposta_favore(1, "Il Cappello Rosso")
		"17s":
			_rivela_rh()
			var dest: String = s["rh"]["dove"]
			for x in p["da"]:
				var n := mini(int(p["da"][x]), sc(x))
				s["sp"][x]["sc"] -= n
				s["sp"][dest]["sc"] += n
				_ev({"tipo": "muovi", "chi": "sc", "da": x, "a": dest, "n": n})
		"18u":
			var x: String = p["sp"]
			var n := mini(int(p["n"]), int(s["sp"][x]["h"]))
			s["sp"][x]["h"] -= n
			s["sp"][x]["r"] += n
			_soldi(RH, n)
			_sposta_favore(1, "Allan-a-Dale")
		"18s":
			_prima([{"k": "piano", "chi": SH, "max": 1, "piani": ["pattuglia"], "gratis": true, "opz": true, "rivela_tutti": true, "testo": "Pattuglia Singola gratuita: Rivela tutti se c'è uno Scagnozzo."}])
		"19u":
			var k := int(s["prigione"]) / 2
			s["prigione"] -= k
			s["sp"][p["sp"]]["r"] += k
			_ev({"tipo": "evasione", "a": p["sp"]})
		"19s":
			var k := mini(int(p["n"]), int(s["prigione"]))
			s["prigione"] -= k
			s["disp"]["mm"] += k
			if k >= 2:
				_sposta_favore(-(k / 2), "Perdono Reale")
		"20u":
			s["disp"]["acc"] -= 1
			s["sp"]["ollerton"]["acc"] += 1
			s["quercia"] = true
			_log(RH, "Un Accampamento sorge sotto la Grande Quercia sulla Collina di Ollerton.")
			_ev({"tipo": "acc", "sp": "ollerton"})
			_sposta_favore(1, "La Grande Quercia")
		"20s":
			_togli_acc(p["sp"], "Accampamento distrutto")
		"21u":
			var rd: String = s["rh"]["dove"]
			_rivela_rh()
			var tot := 0
			for x in p["da"]:
				var n := mini(int(p["da"][x]), int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]))
				_togli_mm(x, n, true)
				s["sp"][rd]["h"] += n
				tot += n
				_ev({"tipo": "muovi", "chi": "mm", "da": x, "a": rd, "n": n})
			_prima([{"k": "piano", "chi": RH, "max": 1, "piani": ["rapina"], "gratis": true, "opz": true, "spazi_ammessi": [rd], "testo": "Il Corno di Robin: puoi tentare una Rapina."}])
		"21s":
			var posti := []
			for x in p["da"]:
				var k := _metti_sc(x, int(p["da"][x]))
				if k > 0:
					posti.append(x)
					_ev({"tipo": "sc", "sp": x, "n": k})
			if not posti.is_empty():
				_prima([{"k": "piano", "chi": SH, "max": 1, "piani": ["cattura"], "gratis": true, "opz": true, "spazi_ammessi": posti, "testo": "Puoi Catturare in un Comune dove hai posto uno Scagnozzo."}])
		"22u":
			_prima([
				{"k": "piano", "chi": RH, "max": 1, "piani": ["furtivo"], "gratis": true, "opz": true, "testo": "Movimento Furtivo Singolo gratuito."},
				{"k": "piano", "chi": RH, "max": 3, "piani": ["rapina"], "gratis": true, "opz": true, "bonus": 1, "testo": "Rapina in sino a 3 spazi, +1 a ogni tiro."},
			])
		"22s":
			s["coda"].push_front({"k": "carri", "n": 1, "passi": 2})
			s["attesa_carro_spazio"] = p["sp"]
		"23u":
			var l: Array = p["spazi"]
			_soldi(RH, -l.size())
			for x in l:
				_imposta(x, "riv")
		"23s":
			var x: String = p["sp"]
			s["sp"][x]["r"] += s["sp"][x]["h"]
			s["sp"][x]["h"] = 0
			if rh_in(x):
				_rivela_rh()
		"24u":
			_prima([
				{"k": "piano", "chi": RH, "max": 1, "gratis": true, "opz": true, "testo": "Piano Singolo gratuito."},
				{"k": "gesta", "chi": RH, "ammesse": ["spavalderia", "ispirare"], "qualsiasi_mm": true, "testo": "Spavalderia o Ispirare con un qualsiasi Allegro Compare."},
			])
		"24s":
			var x: String = p["carro"]
			var t = s["sp"][x]["carri"].pop_back()
			s["usati"].append(t["t"])
			var cm: String = p["sp"]
			s["sp"][cm]["st"] = "sub"
			_log(SH, "%s ora è Sottomesso." % Mappa.nome(cm))
			_ev({"tipo": "stato", "sp": cm, "st": "sub"})
			var n := int(s["sp"][cm]["h"]) + int(s["sp"][cm]["r"])
			if n > 0 or rh_in(cm):
				var verso: String = p.get("verso", "")
				if verso == "" or not adiac(cm, verso, true):
					verso = vicini(cm, true)[0]
				s["sp"][verso]["h"] += s["sp"][cm]["h"]
				s["sp"][verso]["r"] += s["sp"][cm]["r"]
				s["sp"][cm]["h"] = 0
				s["sp"][cm]["r"] = 0
				if rh_in(cm):
					s["rh"]["dove"] = verso
				_ev({"tipo": "muovi", "chi": "mm", "da": cm, "a": verso, "n": n})
		"25u":
			s["sp"][p["sp"]]["st"] = "pas"
			_log(RH, "%s diventa Passivo per sempre." % Mappa.nome(p["sp"]))
			_ev({"tipo": "stato", "sp": p["sp"], "st": "pas"})
		"25s":
			_imposta(p["sp"], "sub")
		"26u":
			_soldi(RH, -1)
			_togli_sc(p["sp"], 1)
			_metti_mm(p["sp"], 1)
		"26s":
			var x: String = p["sp"]
			_soldi(SH, -2)
			var n := mini(int(p["n"]), int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]))
			_togli_mm(x, n, true)
			s["disp"]["mm"] += n
			_metti_sc(x, n)
		"27u":
			var x: String = p["sp"]
			var da: String = p["da"]
			if not adiac(x, da, true):
				return "Lo spazio di partenza deve essere adiacente."
			if int(s["sp"][da]["h"]) > 0:
				s["sp"][da]["h"] -= 1
				s["sp"][x]["h"] += 1
			elif rh_nascosto_in(da):
				s["rh"]["dove"] = x
			else:
				return "Nessun Allegro Compare Nascosto lì."
			_ev({"tipo": "muovi", "chi": "mm", "da": da, "a": x, "n": 1})
			var n := sc(x)
			s["sp"][x]["sc"] = 0
			s["sp"][Mappa.NOTT]["sc"] += n
			_ev({"tipo": "muovi", "chi": "sc", "da": x, "a": Mappa.NOTT, "n": n})
		"27s":
			var tot := 0
			for x in p["da"]:
				var n := mini(int(p["da"][x]), int(s["sp"][x]["r"]))
				s["sp"][x]["r"] -= n
				s["prigione"] += n
				tot += n
				_ev({"tipo": "prigione", "sp": x, "n": n})
			_log(SH, "%d Allegri Compari portati alla forca... in Prigione." % tot)
		"28u":
			var n := mini(int(p["n"]), sc(Mappa.NOTT))
			_togli_sc(Mappa.NOTT, n)
			_metti_mm(Mappa.NOTT, n)
		"28s":
			for x in p["da"]:
				var n := int(p["da"][x])
				for i in n:
					if int(s["sp"][x]["r"]) > 0:
						s["sp"][x]["r"] -= 1
						s["disp"]["mm"] += 1
					elif rh_rivelato_in(x):
						s["rh"] = {"dove": "disp", "nasc": true}
					elif nascosti(x) > 0:
						if _togli_nascosto_a_caso(x) == "rh":
							s["rh"] = {"dove": "disp", "nasc": true}
						else:
							s["disp"]["mm"] += 1
		"29u":
			var x: String = p["sp"]
			_soldi(RH, -1)
			if int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0:
				_togli_mm(x, 1, true)
			elif rh_in(x):
				s["rh"] = {"dove": "fuori", "nasc": false}
				_log(RH, "Robin Hood si sposa e vive felice e contento, lontano dalla contea!")
			var n := mini(int(p.get("n", 0)), sc(x))
			s["sp"][x]["sc"] -= n
			_sposta_favore(1, "Racconto di due Amanti")
		"29s":
			_soldi(SH, 2)
			var k := _metti_sc(p["sp"], int(p.get("n", 2)))
			_ev({"tipo": "sc", "sp": p["sp"], "n": k})
	return ""

## Sposta un Viaggiatore di un certo tipo dal mazzo (o dagli scarti) a 'dest' ("fuori" o "vittime").
func _togli_viaggiatore(tipo: String, dest: String) -> bool:
	for mz in ["mazzo", "scarti"]:
		var l: Array = s["viagg"][mz]
		for i in l.size():
			if viaggiatore(int(l[i]))["tipo"] == tipo:
				var id = l[i]
				l.remove_at(i)
				s["viagg"][dest].append(id)
				return true
	return false

# --- Eventi Fortuna (con decisioni di entrambi) -------------------------------

func _passo_evento(p: Dictionary) -> void:
	var id := int(p["id"])
	var f := int(p["f"])
	s["fase"] = "evento"
	var c := carta(id)
	if f == 0:
		_log("", "Evento Fortuna: «%s»." % c["titolo"])
	match id:
		1:
			if f == 0:
				var mx := comuni_sottomessi()
				var tot := 0
				for x in Mappa.SPAZI:
					tot += sc(x)
				mx = mini(mx, tot)
				if mx > 0:
					s["attesa"] = {"chi": SH, "tipo": "ev_scelta", "id": 1, "f": 0, "campi": [{"k": "da", "tipo": "prendi", "opzioni": _spazi(func(x): return sc(x) > 0), "max": mx, "testo": "Scagnozzi da riporre (1 Scellino l'uno)"}],
						"testo": "Giorno di Mercato: puoi riporre sino a %d Scagnozzi per 1 Scellino ciascuno." % mx}
				_prima([{"k": "ev", "id": 1, "f": 1}])
			else:
				var g := int(s.get("ev_guadagno", 0)) / 2
				var o := _spazi(func(x): return int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0)
				if g > 0 and not o.is_empty():
					s["attesa"] = {"chi": RH, "tipo": "ev_scelta", "id": 1, "f": 1, "campi": [{"k": "sp", "tipo": "spazio", "opzioni": o, "facoltativo": true, "testo": "Allegro Compare da riporre"}],
						"testo": "Giorno di Mercato: puoi riporre un Allegro Compare per %d Scellin%s." % [g, "o" if g == 1 else "i"]}
		3:
			s["attesa"] = {"chi": SH, "tipo": "ev_scelta", "id": 3, "f": 0, "campi": [{"k": "si", "tipo": "si_no", "testo": "Spostare un Nobile Cavaliere tra le Vittime?"}], "testo": "Regina Eleonora: vuoi spostare un Nobile Cavaliere nel mazzo Vittime?"}
		8:
			if f == 0:
				var o := _spazi(func(x): return is_riv(x) and sc(x) > mm(x))
				if not o.is_empty():
					s["attesa"] = {"chi": SH, "tipo": "ev_scelta", "id": 8, "f": 0, "campi": [{"k": "spazi", "tipo": "spazi", "opzioni": o, "max": 2, "facoltativo": true, "testo": "Comuni In Rivolta in cui Reclutare"}],
						"testo": "Guardiano della Foresta: puoi Reclutare (gratis) in sino a due Comuni In Rivolta."}
				_prima([{"k": "ev", "id": 8, "f": 1}])
			elif f == 1:
				_prima([{"k": "gesta", "chi": RH, "ammesse": ["donare"], "max_donare": 1, "gratis": true, "testo": "Guardiano della Foresta: puoi Donare una volta (gratis)."}, {"k": "ev", "id": 8, "f": 2}])
			else:
				if comuni_sottomessi() >= 5:
					_sposta_favore(-1, "Guardiano della Foresta")
				else:
					_sposta_favore(1, "Guardiano della Foresta")
		14:
			if f == 0:
				s["attesa"] = {"chi": SH, "tipo": "ev_scelta", "id": 14, "f": 0, "campi": [{"k": "si", "tipo": "si_no", "testo": "Portare tutti gli Scagnozzi in spazi Sottomessi?"}], "testo": "Tregua Temporanea: vuoi portare tutti gli Scagnozzi in spazi Sottomessi (+1 Ordine)?"}
				_prima([{"k": "ev", "id": 14, "f": 1}])
			else:
				s["attesa"] = {"chi": RH, "tipo": "ev_scelta", "id": 14, "f": 1, "campi": [{"k": "si", "tipo": "si_no", "testo": "Portare la banda negli Accampamenti e nelle Foreste?"}], "testo": "Tregua Temporanea: vuoi portare tutta la banda in Accampamenti o Foreste, Nascosta (+1 Giustizia)?"}
		16:
			if f == 0:
				var primo: String = s["primo"]
				_prima([{"k": "ev", "id": 16, "f": 1, "chi": primo}, {"k": "ev", "id": 16, "f": 1, "chi": altro(primo)}])
			else:
				var chi: String = p["chi"]
				s["attesa"] = {"chi": chi, "tipo": "ev_scelta", "id": 16, "f": 1, "campi": [], "pioggia": true,
					"testo": "Forti Piogge: puoi effettuare un Piano Singolo oppure ottenere 2 Scellini."}

func _cmd_ev_scelta(chi: String, cmd: Dictionary) -> String:
	var at: Dictionary = s["attesa"]
	var id := int(at["id"])
	var f := int(at["f"])
	var p: Dictionary = cmd.get("p", {})
	match id:
		1:
			if f == 0:
				var mx := comuni_sottomessi()
				var tot := 0
				var da: Dictionary = p.get("da", {})
				for x in da:
					tot += mini(int(da[x]), sc(x))
				if tot > mx:
					return "Al massimo %d." % mx
				for x in da:
					_togli_sc(x, int(da[x]))
				_soldi(SH, tot)
				s["ev_guadagno"] = tot
				_log(SH, "Giorno di Mercato: lo Sceriffo ripone %d Scagnozzi e incassa %d Scellini." % [tot, tot])
			else:
				var x: String = p.get("sp", "")
				if x != "" and int(s["sp"][x]["h"]) + int(s["sp"][x]["r"]) > 0:
					_togli_mm(x, 1, true)
					s["disp"]["mm"] += 1
					var g := int(s.get("ev_guadagno", 0)) / 2
					_soldi(RH, g)
					_log(RH, "Giorno di Mercato: Robin Hood incassa %d Scellin%s." % [g, "o" if g == 1 else "i"])
				s.erase("ev_guadagno")
		3:
			if p.get("si", false):
				if _togli_viaggiatore("cavaliere", "vittime"):
					_log(SH, "Un Nobile Cavaliere finisce tra le Vittime.")
			if s["viagg"]["vittime"].size() >= 4:
				_sposta_favore(-1, "Regina Eleonora")
			else:
				_sposta_favore(1, "Regina Eleonora")
		8:
			var l: Array = p.get("spazi", [])
			for x in l:
				if is_riv(x) and sc(x) > mm(x):
					_imposta(x, "sub")
		14:
			if p.get("si", false):
				if f == 0:
					for x in Mappa.SPAZI:
						if sc(x) > 0 and not is_sub(x):
							var a := _sub_vicino(x)
							var n := sc(x)
							s["sp"][x]["sc"] = 0
							s["sp"][a]["sc"] += n
							_ev({"tipo": "muovi", "chi": "sc", "da": x, "a": a, "n": n})
					_log(SH, "Tregua: gli Scagnozzi si ritirano negli spazi Sottomessi.")
					_sposta_favore(-1, "Tregua Temporanea")
				else:
					var rif := rifugi_rh()
					for x in Mappa.SPAZI:
						if not x in rif:
							var n := int(s["sp"][x]["h"]) + int(s["sp"][x]["r"])
							var a := _rifugio_vicino(x)
							s["sp"][a]["h"] += n
							s["sp"][x]["h"] = 0
							s["sp"][x]["r"] = 0
							if rh_in(x):
								s["rh"]["dove"] = a
							if n > 0:
								_ev({"tipo": "muovi", "chi": "mm", "da": x, "a": a, "n": n})
					for x in Mappa.SPAZI:
						s["sp"][x]["h"] += s["sp"][x]["r"]
						s["sp"][x]["r"] = 0
					if rh_sulla_mappa():
						s["rh"]["nasc"] = true
					_log(RH, "Tregua: la banda si ritira nei rifugi, Nascosta.")
					_sposta_favore(1, "Tregua Temporanea")
		16:
			s["attesa"] = {}
			if cmd.get("op", "soldi") == "piano":
				_prima([{"k": "piano", "chi": chi, "max": 1, "opz": true, "testo": "Forti Piogge: Piano Singolo."}])
			else:
				_soldi(chi, 2)
				_log(chi, "%s si ripara dalla pioggia: +2 Scellini." % nome_lato(chi))
			return ""
	s["attesa"] = {}
	return ""

func _sub_vicino(x: String) -> String:
	for v in vicini(x, false):
		if is_sub(v):
			return v
	return Mappa.NOTT

func _rifugio_vicino(x: String) -> String:
	var rif := rifugi_rh()
	for v in vicini(x, true):
		if v in rif:
			return v
	return "shire"

# =============================================================================
# Viste per giocatore (lo Sceriffo non sa dov'è Robin Hood quando è Nascosto)
# =============================================================================

## Copia dello stato come la vede 'chi'. Per lo Sceriffo Robin Hood Nascosto diventa un Allegro Compare qualunque.
func vista(chi: String) -> Dictionary:
	var v := s.duplicate(true)
	if chi == SH and rh_sulla_mappa() and s["rh"]["nasc"]:
		v["sp"][s["rh"]["dove"]]["h"] += 1
		v["rh"] = {"dove": "nascosto", "nasc": true}
	if chi == SH:
		v["seme"] = 0
	return v
