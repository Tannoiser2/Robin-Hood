class_name Tema
extends RefCounted
## Aspetto dell'interfaccia: tema «ballata di Sherwood».
## Lo schema della schermata (barra in alto, tabellone, carta e registro, pannello azione) è quello
## comune ai giochi COIN della ludoteca; qui cambiano palette, caratteri ed emblemi.
##  - superficie scura: notte nella foresta (verde scurissimo), testo pergamena;
##  - superficie chiara: pergamena delle ballate, inchiostro bruno, ceralacca e oro.

const TITOLO := "Un'Impresa di Robin Hood"
const SOTTOTITOLO := "A Gest of Robin Hood · Nottinghamshire, XII secolo"

const BG := Color("0d1610")
const BAR := Color("09110b")
const BAR_LINE := Color("2c3d2b")
const PAPER := Color("efe3c4")
const PAPER_DARK := Color("e0d0a9")
const PAPER_EDGE := Color("b49f72")
const INK := Color("2a1d12")
const INK_DIM := Color("5f4b35")
const INK_FAINT := Color("9a8768")
const WAX := Color("8a2a1c")
const WAX_DARK := Color("4a140c")
const ORO := Color("c9a24a")
const ORO_HI := Color("f0c95a")
const TEXT := Color("ede3c8")
const TEXT_DIM := Color("a6b19a")
const VERDE := Color("3f7d3a")        ## Robin Hood
const VERDE_SCURO := Color("1f4a22")
const ARGENTO := Color("b9c2c6")      ## Sceriffo
const ARGENTO_INK := Color("4f5a60")
const OK := Color("7fcf7a")
const ERR := Color("ff8a72")
const LOG_BG := Color("0b140d")

static var _f := {}

static func font(nome: String) -> Font:
	if _f.has(nome):
		return _f[nome]
	var file: String = {
		"titolo": "res://assets/font/UncialAntiqua-Regular.ttf",
		"sc": "res://assets/font/AlegreyaSC-Bold.ttf",
		"testo": "res://assets/font/AlegreyaSans-Medium.ttf",
		"grassetto": "res://assets/font/AlegreyaSans-Bold.ttf",
		"libro": "res://assets/font/Alegreya.ttf",
	}[nome]
	var f: FontFile = load(file)
	_f[nome] = f
	return f

static func colore_lato(chi: String) -> Color:
	return VERDE if chi == "rh" else ARGENTO

static func box(bg: Color, bordo: Color = Color(0, 0, 0, 0), spessore := 0, raggio := 6, margine := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(raggio)
	s.content_margin_left = margine
	s.content_margin_right = margine
	s.content_margin_top = margine * 0.6
	s.content_margin_bottom = margine * 0.6
	return s

static func tema_base() -> Theme:
	var t := Theme.new()
	t.default_font = font("testo")
	t.default_font_size = 17
	t.set_color("font_color", "Label", TEXT)
	# tasti sul buio
	t.set_stylebox("normal", "Button", box(Color("16241a"), Color("3a5238"), 1, 6, 12))
	t.set_stylebox("hover", "Button", box(Color("1f3324"), ORO, 1, 6, 12))
	t.set_stylebox("pressed", "Button", box(Color("0b140d"), ORO, 2, 6, 12))
	t.set_stylebox("disabled", "Button", box(Color("121b14"), Color("243024"), 1, 6, 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", ORO_HI)
	t.set_color("font_pressed_color", "Button", ORO_HI)
	t.set_color("font_disabled_color", "Button", Color("5d6b5b"))
	t.set_font("font", "Button", font("grassetto"))
	t.set_font_size("font_size", "Button", 17)
	t.set_stylebox("panel", "PanelContainer", box(Color("101c13"), BAR_LINE, 1, 8, 10))
	t.set_stylebox("panel", "Panel", box(Color("101c13"), BAR_LINE, 1, 8, 10))
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font("normal_font", "RichTextLabel", font("testo"))
	t.set_font("bold_font", "RichTextLabel", font("grassetto"))
	t.set_font_size("normal_font_size", "RichTextLabel", 16)
	t.set_font_size("bold_font_size", "RichTextLabel", 16)
	t.set_stylebox("normal", "LineEdit", box(Color("0b140d"), Color("3a5238"), 1, 4, 8))
	t.set_color("font_color", "LineEdit", TEXT)
	return t

## Tasti su pergamena (pannello azione).
static func stile_tasto_carta(b: Button, principale := false, colore := Color(0, 0, 0, 0)) -> void:
	var base := WAX if principale else PAPER
	if colore.a > 0:
		base = colore
	var testo := PAPER if (principale or colore.a > 0) else INK
	if colore == ARGENTO:
		testo = INK
	b.add_theme_stylebox_override("normal", box(base, WAX_DARK if principale else PAPER_EDGE, 1 if not principale else 2, 6, 12))
	b.add_theme_stylebox_override("hover", box(base.lightened(0.08), ORO, 2, 6, 12))
	b.add_theme_stylebox_override("pressed", box(base.darkened(0.15), ORO, 2, 6, 12))
	b.add_theme_stylebox_override("disabled", box(PAPER_DARK, PAPER_EDGE, 1, 6, 12))
	b.add_theme_color_override("font_color", testo)
	b.add_theme_color_override("font_hover_color", testo)
	b.add_theme_color_override("font_pressed_color", testo)
	b.add_theme_color_override("font_disabled_color", INK_FAINT)

static func etichetta(t: String, size := 17, colore := TEXT, f := "testo") -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font(f))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colore)
	return l

## Etichetta che va a capo senza schiacciarsi: larghezza minima obbligatoria.
static func paragrafo(t: String, size := 16, colore := INK, larghezza := 300.0) -> Label:
	var l := etichetta(t, size, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(larghezza, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
