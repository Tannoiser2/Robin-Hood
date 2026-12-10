class_name W
extends RefCounted
## Piccoli componenti dell'interfaccia su pergamena.

static func tasto(t: String, cb: Callable, principale := false, colore := Color(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_override("font", Tema.font("grassetto"))
	b.add_theme_font_size_override("font_size", 16)
	Tema.stile_tasto_carta(b, principale, colore)
	b.pressed.connect(cb)
	return b

static func interruttore(t: String, acceso: bool, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.toggle_mode = true
	b.button_pressed = acceso
	b.custom_minimum_size = Vector2(0, 36)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", Tema.font("grassetto"))
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("normal", Tema.box(Tema.PAPER, Tema.PAPER_EDGE, 1, 6, 8))
	b.add_theme_stylebox_override("hover", Tema.box(Tema.PAPER_DARK, Tema.ORO, 1, 6, 8))
	b.add_theme_stylebox_override("pressed", Tema.box(Tema.VERDE_SCURO, Tema.ORO, 2, 6, 8))
	b.add_theme_stylebox_override("hover_pressed", Tema.box(Tema.VERDE_SCURO.lightened(0.1), Tema.ORO, 2, 6, 8))
	b.add_theme_color_override("font_color", Tema.INK)
	b.add_theme_color_override("font_hover_color", Tema.INK)
	b.add_theme_color_override("font_pressed_color", Tema.PAPER)
	b.add_theme_color_override("font_hover_pressed_color", Tema.PAPER)
	b.toggled.connect(func(v): cb.call(v))
	return b

## Contatore [-] n [+]
static func contatore(t: String, v: int, mn: int, mx: int, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var l := Tema.etichetta(t, 15, Tema.INK)
	l.custom_minimum_size = Vector2(150, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	var meno := Button.new()
	meno.text = "-"
	meno.custom_minimum_size = Vector2(40, 36)
	Tema.stile_tasto_carta(meno)
	var val := Tema.etichetta(str(v), 18, Tema.INK, "grassetto")
	val.custom_minimum_size = Vector2(34, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var piu := Button.new()
	piu.text = "+"
	piu.custom_minimum_size = Vector2(40, 36)
	Tema.stile_tasto_carta(piu)
	meno.disabled = v <= mn
	piu.disabled = v >= mx
	meno.pressed.connect(func(): cb.call(maxi(mn, v - 1)))
	piu.pressed.connect(func(): cb.call(mini(mx, v + 1)))
	h.add_child(meno)
	h.add_child(val)
	h.add_child(piu)
	return h

static func titoletto(t: String) -> Label:
	var l := Tema.etichetta(t, 19, Tema.WAX, "sc")
	l.custom_minimum_size = Vector2(200, 0)
	return l

static func riga() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

static func griglia(col: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = col
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g
