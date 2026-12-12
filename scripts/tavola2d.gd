class_name Tavola2D
extends Control
## Tabellone in 2D con le pedine originali. Zoom con rotella o pizzico, spostamento trascinando
## (mouse o un dito), tocco su uno spazio per sceglierlo.

signal spazio_toccato(id: String)

var tex_tavola: Texture2D
var tex := {}
var elementi: Array = []
var evidenzia: Array = []      ## spazi validi per la scelta in corso
var scelti: Array = []         ## spazi già scelti
var frecce: Array = []         ## [{da, a, colore, t}]
var lampi: Array = []          ## [{sp, t, colore}]
var zoom := 1.0
var centro := Vector2(0.5, 0.5)   ## punto del tabellone al centro della vista (uv)
var tocco := ToccoMappa.new()
var _trascina := false
var _premuto := Vector2.ZERO
var _mosso := false
var _tempo := 0.0

const ASPETTO := 5100.0 / 6600.0

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	tex_tavola = load("res://assets/img/tabellone.webp")
	for k in ["compare", "robin", "robin_nascosto", "scagnozzo", "accampamento", "accampamento_foresta", "carro_retro",
			"carro_tallage", "carro_tributi", "carro_trappola", "sottomesso", "rivolta", "favore", "sceriffo", "arco",
			"ponte", "ispezione"]:
		tex[k] = load("res://assets/img/pedine/%s.png" % k)

func _process(d: float) -> void:
	_tempo += d
	var vive := false
	for f in frecce:
		f["t"] -= d
		if f["t"] > 0:
			vive = true
	for l in lampi:
		l["t"] -= d
		if l["t"] > 0:
			vive = true
	frecce = frecce.filter(func(f): return f["t"] > 0)
	lampi = lampi.filter(func(l): return l["t"] > 0)
	if vive or not evidenzia.is_empty():
		queue_redraw()

func aggiorna(v: Dictionary, mostra_rh: bool) -> void:
	elementi = Disposizione.calcola(v, mostra_rh)
	queue_redraw()

## Rettangolo del tabellone sullo schermo.
func rett() -> Rect2:
	var h := size.y * zoom
	var w := h * ASPETTO
	if w > size.x * zoom:
		w = size.x * zoom
		h = w / ASPETTO
	var pos := size / 2.0 - Vector2(w, h) * centro
	return Rect2(pos, Vector2(w, h))

func uv_a_schermo(uv: Vector2) -> Vector2:
	var r := rett()
	return r.position + uv * r.size

func schermo_a_uv(p: Vector2) -> Vector2:
	var r := rett()
	return (p - r.position) / r.size

func _limita() -> void:
	zoom = clampf(zoom, 1.0, 4.0)
	var r := rett()
	var mezzo := (size / 2.0) / r.size
	centro.x = clampf(centro.x, minf(mezzo.x, 0.5), maxf(1.0 - mezzo.x, 0.5))
	centro.y = clampf(centro.y, minf(mezzo.y, 0.5), maxf(1.0 - mezzo.y, 0.5))

func zoom_su(p: Vector2, f: float) -> void:
	var uv := schermo_a_uv(p)
	zoom *= f
	_limita()
	var nuovo := schermo_a_uv(p)
	centro += uv - nuovo
	_limita()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		# gesti con le dita (modulo comune ToccoMappa): un dito sposta, due dita pizzicano;
		# dopo un gesto a due dita il dito rimasto non sposta la mappa finché non si staccano tutte
		var g := tocco.evento(e)
		if g["clic"]:
			var id := Disposizione.spazio_in(schermo_a_uv(g["centro"]))
			if id != "":
				spazio_toccato.emit(id)
		if g["zoom"] != 1.0:
			zoom_su(g["centro"], g["zoom"])
		if g["sposta"] != Vector2.ZERO:
			centro -= g["sposta"] / rett().size
			_limita()
			queue_redraw()
		accept_event()
		return
	# il mouse finto generato dal tocco è già gestito qui sopra come tocco
	if ToccoMappa.mouse_finto(e):
		accept_event()
		return
	if e is InputEventMagnifyGesture:
		zoom_su(e.position, e.factor)
		accept_event()
		return
	if e is InputEventPanGesture:
		var r := rett()
		centro += e.delta * 4.0 / r.size
		_limita()
		queue_redraw()
		accept_event()
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			zoom_su(e.position, 1.12)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			zoom_su(e.position, 1.0 / 1.12)
		elif e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if e.pressed:
				_trascina = true
				_mosso = false
				_premuto = e.position
			else:
				_trascina = false
				if not _mosso and e.button_index == MOUSE_BUTTON_LEFT:
					var id := Disposizione.spazio_in(schermo_a_uv(e.position))
					if id != "":
						spazio_toccato.emit(id)
		accept_event()
	elif e is InputEventMouseMotion and _trascina:
		if e.position.distance_to(_premuto) > 8:
			_mosso = true
		if _mosso:
			var r := rett()
			centro -= e.relative / r.size
			_limita()
			queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Tema.BG)
	var r := rett()
	draw_texture_rect(tex_tavola, r, false)
	var W := r.size.x
	var lato := W * 0.032
	# evidenziazioni
	var pulsa := 0.55 + 0.45 * sin(_tempo * 4.0)
	for id in evidenzia:
		var c := uv_a_schermo(Mappa.POS[id]["c"])
		draw_arc(c, W * 0.055, 0, TAU, 48, Color(Tema.ORO_HI.r, Tema.ORO_HI.g, Tema.ORO_HI.b, 0.55 + 0.4 * pulsa), maxf(3.0, W * 0.006))
	for id in scelti:
		var c := uv_a_schermo(Mappa.POS[id]["c"])
		draw_circle(c, W * 0.055, Color(0.94, 0.79, 0.35, 0.28))
		draw_arc(c, W * 0.055, 0, TAU, 48, Tema.ORO_HI, maxf(3.0, W * 0.007))
	for l in lampi:
		var c := uv_a_schermo(Mappa.POS[l["sp"]]["c"])
		var a: float = clampf(l["t"], 0, 1)
		draw_arc(c, W * (0.05 + (1.0 - a) * 0.04), 0, TAU, 40, Color(l["colore"].r, l["colore"].g, l["colore"].b, a), W * 0.008)
	# pedine
	for e in elementi:
		var p := uv_a_schermo(e["uv"])
		match e["k"]:
			"mm_h", "rh_h":
				_ottagono(p, lato * 0.5, Color("2f6e2c"), Color("163916"))
				if e["k"] == "rh_h":
					draw_arc(p, lato * 0.36, 0, TAU, 24, Tema.ORO_HI, maxf(2.0, lato * 0.1))
			"mm_r":
				_tondo_tex(p, lato * 0.52, tex["compare"], true)
			"rh_r":
				_tondo_tex(p, lato * 0.56, tex["robin"], true)
				draw_arc(p, lato * 0.58, 0, TAU, 24, Tema.ORO_HI, maxf(2.0, lato * 0.08))
			"sc":
				var w := lato * 0.42
				var hh := lato * 0.5
				var pts := PackedVector2Array([p + Vector2(-w, hh), p + Vector2(w, hh), p + Vector2(w * 0.35, -hh), p + Vector2(-w * 0.35, -hh)])
				var om := PackedVector2Array()
				for q in pts:
					om.append(q + Vector2(1.5, 2.5))
				draw_colored_polygon(om, Color(0, 0, 0, 0.45))
				draw_colored_polygon(pts, Color("c9d0d4"))
				draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.35, -hh), p + Vector2(w * 0.35, -hh), p + Vector2(w * 0.2, -hh * 0.4), p + Vector2(-w * 0.2, -hh * 0.4)]), Color("eef2f4"))
				pts.append(pts[0])
				draw_polyline(pts, Color("3a4246"), 2.0)
			"acc":
				draw_circle(p + Vector2(1.5, 2), lato * 0.55, Color(0, 0, 0, 0.35))
				draw_circle(p, lato * 0.55, Color("2e7a32"))
				draw_arc(p, lato * 0.55, 0, TAU, 24, Color("173f19"), 2.0)
			"acc_f":
				_tondo_tex(p, lato * 0.55, tex["accampamento_foresta"], true)
			"carro":
				var k := "carro_retro"
				if e["riv"]:
					k = {"tal": "carro_tallage", "tri": "carro_tributi", "tra": "carro_trappola"}[e["t"]]
				_tondo_tex(p, lato * 0.6, tex[k], true)
			"stato":
				var t: Texture2D = tex["sottomesso" if e["st"] == "sub" else "rivolta"]
				var s := Vector2(W * 0.05, W * 0.05)
				if e["st"] == "pas":
					continue
				draw_texture_rect(t, Rect2(p - s / 2, s), false)
			"favore":
				_tondo_tex(p, W * 0.024, tex["favore"], true)
			"cil_rh":
				_tondo_tex(p, W * 0.022, tex["arco"], true)
			"cil_sh":
				_tondo_tex(p, W * 0.022, tex["sceriffo"], true)
			"prigione_mm":
				_tondo_tex(p, lato * 0.5, tex["compare"], true)
			"prigione_rh":
				_tondo_tex(p, lato * 0.55, tex["robin"], true)
			"usato":
				var k: String = {"tal": "carro_tallage", "tri": "carro_tributi", "tra": "carro_trappola"}[e["t"]]
				_tondo_tex(p, lato * 0.55, tex[k], true)
			"ponte":
				_tondo_tex(p, lato * 0.7, tex["ponte"], false)
			"ri":
				_tondo_tex(p, W * 0.022, tex["ispezione"], false)
	# frecce dei movimenti
	for f in frecce:
		var a := uv_a_schermo(Mappa.POS[f["da"]]["c"])
		var b := uv_a_schermo(Mappa.POS[f["a"]]["c"])
		var al: float = clampf(f["t"], 0.0, 1.0)
		var col: Color = f["colore"]
		col.a = al
		_freccia(a, b, col, W * 0.008)

func _ottagono(p: Vector2, r: float, fill: Color, bordo: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var ang := TAU * (i + 0.5) / 8.0
		pts.append(p + Vector2(cos(ang), sin(ang)) * r)
	var ombra := PackedVector2Array()
	for q in pts:
		ombra.append(q + Vector2(1.5, 2.5))
	draw_colored_polygon(ombra, Color(0, 0, 0, 0.4))
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, bordo, 2.0)

func _tondo_tex(p: Vector2, r: float, t: Texture2D, ombra: bool) -> void:
	if ombra:
		draw_circle(p + Vector2(1.5, 2.5), r, Color(0, 0, 0, 0.4))
	draw_texture_rect(t, Rect2(p - Vector2(r, r), Vector2(r, r) * 2), false)

func _freccia(a: Vector2, b: Vector2, c: Color, w: float) -> void:
	var d := (b - a)
	if d.length() < 4:
		return
	var n := d.normalized()
	var fine := b - n * w * 4
	draw_line(a, fine, c, w, true)
	var o := Vector2(-n.y, n.x)
	draw_colored_polygon(PackedVector2Array([b, fine + o * w * 2.2, fine - o * w * 2.2]), c)

func aggiungi_freccia(da: String, a: String, chi: String) -> void:
	if not Mappa.POS.has(da) or not Mappa.POS.has(a):
		return
	frecce.append({"da": da, "a": a, "colore": Tema.VERDE.lightened(0.3) if chi == "mm" else Color("dfe6ea"), "t": 2.2})

func lampo(sp: String, colore: Color) -> void:
	if Mappa.POS.has(sp):
		lampi.append({"sp": sp, "colore": colore, "t": 1.4})
