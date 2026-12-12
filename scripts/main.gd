extends Control
## Schermata principale: menu, partita (locale, contro IA, a turni sullo stesso schermo, TV con
## telefoni, online), tutorial guidato e regolamento.

const VERSIONE := "b1"
const CHIAVE_SALVA := "robinhood_partita"

var g: Gioco
var ia := IA.new()
var rete: Rete
var umani := {"rh": "locale", "sh": "ia"}
var modo := "locale"          ## locale | tv | ospite
var mio_lato := ""            ## per l'ospite online
var vista_3d := false
var sel := {}
var picker := {}
var storia: Array = []
var annulla_snap := {}
var tutorial: Tutorial = null
var scuola: Scuola = null
var posti := {}               ## uid -> {nome, lato}
var ultimo_chi := ""
var _ia_in_corso := false
var _ultima_carta := 0
var _nome_ospite := ""
var _aiuto_remoto := {}
var maestro_on := true         ## il Maestro consiglia e commenta nelle partite locali
var commenta_on := true
var maestro_box: PanelContainer
var maestro_v: VBoxContainer
var _maestro_scheda := 0
var _maestro_ultimo := {}      ## commento all'ultima mossa del giocatore
var _maestro_consiglio := {}   ## consiglio chiesto per la decisione in corso
var _maestro_seq := -1

# nodi
var menu: Control
var schermo: Control
var barra: HBoxContainer
var area_mappa: Control
var t2d: Tavola2D
var t3d: Tavola3D
var carta_tex: TextureRect
var carta_info: Label
var registro: RichTextLabel
var pannello: VBoxContainer
var testa: HBoxContainer
var sopra: Control
var tende: Control
var avvisi: VBoxContainer
var tile_rh: Control
var tile_sh: Control
var lab_favore: Label
var lab_ballata: Label
var btn_vista: Button
var btn_annulla: Button
var lab_rete: Label

func _ready() -> void:
	theme = Tema.tema_base()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Gioco.carica_carte()
	rete = Rete.new()
	add_child(rete)
	rete.evento.connect(_evento_rete)
	_costruisci_schermo()
	_costruisci_menu()
	sopra = Control.new()
	sopra.set_anchors_preset(Control.PRESET_FULL_RECT)
	sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sopra)
	avvisi = VBoxContainer.new()
	avvisi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avvisi.set_anchors_preset(Control.PRESET_CENTER_TOP)
	avvisi.position = Vector2(-260, 74)
	avvisi.custom_minimum_size = Vector2(520, 0)
	sopra.add_child(avvisi)
	schermo.visible = false
	menu.visible = true
	var p := rete.parametri()
	if p.has("stanza"):
		_entra_online(p["stanza"])

# =============================================================================
# Menu
# =============================================================================

func _costruisci_menu() -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var sfondo := TextureRect.new()
	sfondo.texture = load("res://assets/img/tabellone_piccolo.webp")
	sfondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	sfondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sfondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	sfondo.modulate = Color(0.45, 0.5, 0.42)
	menu.add_child(sfondo)
	var vel := ColorRect.new()
	vel.color = Color(0.03, 0.06, 0.04, 0.55)
	vel.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(vel)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(centro)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Tema.box(Color(0.94, 0.89, 0.77, 0.97), Tema.ORO, 3, 14, 28))
	centro.add_child(box)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(620, 0)
	box.add_child(v)
	var t := Tema.etichetta(Tema.TITOLO, 46, Tema.VERDE_SCURO, "titolo")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := Tema.etichetta(Tema.SOTTOTITOLO, 17, Tema.INK_DIM, "sc")
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	v.add_child(HSeparator.new())
	var m := VBoxContainer.new()
	m.name = "voci"
	m.add_theme_constant_override("separation", 8)
	v.add_child(m)
	_menu_principale()

func _voci() -> VBoxContainer:
	var m: VBoxContainer = menu.find_child("voci", true, false)
	for c in m.get_children():
		c.queue_free()
	return m

func _menu_principale() -> void:
	var m := _voci()
	var salv := rete.carica(CHIAVE_SALVA)
	if salv != "":
		m.add_child(W.tasto("Continua la partita salvata", func(): _riprendi(salv), true))
	var g2 := W.griglia(2)
	m.add_child(g2)
	g2.add_child(W.tasto("Gioca Robin Hood\ncontro lo Sceriffo IA", func(): _nuova({"rh": "locale", "sh": "ia"}), false, Tema.VERDE))
	g2.add_child(W.tasto("Gioca lo Sceriffo\ncontro Robin Hood IA", func(): _nuova({"rh": "ia", "sh": "locale"}), false, Tema.ARGENTO))
	g2.add_child(W.tasto("Due giocatori\nsullo stesso schermo", func(): _nuova({"rh": "locale", "sh": "locale"})))
	g2.add_child(W.tasto("TV e telefoni\n(QR code)", func(): _menu_tv()))
	g2.add_child(W.tasto("Gioca online\ncon un amico", func(): _menu_online()))
	g2.add_child(W.tasto("Guarda l'IA\ncontro l'IA", func(): _nuova({"rh": "ia", "sh": "ia"})))
	var r := W.riga()
	m.add_child(r)
	r.add_child(Tema.etichetta("Forza dell'IA:", 16, Tema.INK))
	for i in 3:
		var b := W.interruttore(["Facile", "Normale", "Esperta"][i], ia.livello == i + 1, func(_v): ia.livello = i + 1; _menu_principale())
		r.add_child(b)
	var rm := W.riga()
	m.add_child(rm)
	rm.add_child(Tema.etichetta("Il Maestro:", 16, Tema.INK))
	rm.add_child(W.interruttore("Consiglia e spiega", maestro_on, func(_v): maestro_on = true; _menu_principale()))
	rm.add_child(W.interruttore("Spento", not maestro_on, func(_v): maestro_on = false; _menu_principale()))
	m.add_child(HSeparator.new())
	var g3 := W.griglia(2)
	m.add_child(g3)
	g3.add_child(W.tasto("Tutorial: come si vince", func(): _avvia_tutorial(), true))
	g3.add_child(W.tasto("Scuola di strategia", func(): Scuola.apri(self), true))
	g3.add_child(W.tasto("Regolamento", func(): Regolamento.apri(self)))
	g3.add_child(W.tasto("Salvataggio online", func(): _menu_salvataggi()))
	var note := Tema.paragrafo("Versione digitale amatoriale di A Gest of Robin Hood (GMT Games, 2024) di Fred Serval. Grafica e testi originali appartengono ai rispettivi autori. Versione " + VERSIONE + ".", 13, Tema.INK_DIM, 560)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.add_child(note)

func _menu_tv() -> void:
	var m := _voci()
	m.add_child(W.titoletto("TV come tavolo, telefoni come mano"))
	m.add_child(Tema.paragrafo("Lo schermo grande mostra il tabellone (2D o 3D). Ogni giocatore inquadra il QR code col telefono e decide da lì: Robin Hood vede dov'è nascosto solo sul suo telefono. Un lato può restare all'IA.", 16, Tema.INK, 560))
	var g2 := W.griglia(2)
	m.add_child(g2)
	g2.add_child(W.tasto("Due telefoni", func(): _avvia_tv({"rh": "telefono", "sh": "telefono"}), true))
	g2.add_child(W.tasto("Robin Hood al telefono,\nSceriffo IA", func(): _avvia_tv({"rh": "telefono", "sh": "ia"})))
	g2.add_child(W.tasto("Sceriffo al telefono,\nRobin Hood IA", func(): _avvia_tv({"rh": "ia", "sh": "telefono"})))
	g2.add_child(W.tasto("Indietro", func(): _menu_principale()))

func _menu_online() -> void:
	var m := _voci()
	m.add_child(W.titoletto("Partita online"))
	m.add_child(Tema.paragrafo("Chi ospita apre una stanza e sceglie il proprio lato; l'amico entra col codice di 4 lettere dal suo computer o iPad (gioco completo, con il tabellone). La partita si salva su Firebase a ogni mossa.", 16, Tema.INK, 560))
	var g2 := W.griglia(2)
	m.add_child(g2)
	g2.add_child(W.tasto("Ospito: sono Robin Hood", func(): _avvia_tv({"rh": "locale", "sh": "remoto"}), false, Tema.VERDE))
	g2.add_child(W.tasto("Ospito: sono lo Sceriffo", func(): _avvia_tv({"rh": "remoto", "sh": "locale"}), false, Tema.ARGENTO))
	g2.add_child(W.tasto("Entro con un codice", func():
		var c := rete.chiedi("Codice della stanza (4 lettere):", "")
		if c.strip_edges() != "":
			_entra_online(c.strip_edges().to_upper())))
	g2.add_child(W.tasto("Indietro", func(): _menu_principale()))

func _menu_salvataggi() -> void:
	var m := _voci()
	m.add_child(W.titoletto("Salvataggio su Firebase"))
	m.add_child(Tema.paragrafo("La partita in corso si copia da sola su Firebase a ogni mossa, legata a questo browser. Da qui puoi riprenderla anche se hai cancellato i dati locali, oppure scaricare un file di salvataggio.", 16, Tema.INK, 560))
	var g2 := W.griglia(2)
	m.add_child(g2)
	g2.add_child(W.tasto("Riprendi da Firebase", func():
		rete.chiedi_remoto()
		_avviso("Cerco il salvataggio online...", Tema.TEXT)))
	g2.add_child(W.tasto("Indietro", func(): _menu_principale()))

# =============================================================================
# Schermata di gioco
# =============================================================================

func _costruisci_schermo() -> void:
	schermo = Control.new()
	schermo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(schermo)
	var bg := ColorRect.new()
	bg.color = Tema.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	schermo.add_child(bg)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	schermo.add_child(v)
	# --- barra in alto
	var bp := PanelContainer.new()
	bp.add_theme_stylebox_override("panel", Tema.box(Tema.BAR, Tema.BAR_LINE, 0, 0, 6))
	bp.custom_minimum_size = Vector2(0, 66)
	v.add_child(bp)
	barra = HBoxContainer.new()
	barra.add_theme_constant_override("separation", 8)
	bp.add_child(barra)
	var marchio := VBoxContainer.new()
	marchio.custom_minimum_size = Vector2(205, 0)
	marchio.add_theme_constant_override("separation", -4)
	var tt := Tema.etichetta("Robin Hood", 27, Tema.ORO, "titolo")
	marchio.add_child(tt)
	var ts := Tema.etichetta("Un'Impresa · Nottinghamshire", 13, Tema.TEXT_DIM, "sc")
	marchio.add_child(ts)
	barra.add_child(marchio)
	tile_rh = _tile("rh")
	barra.add_child(tile_rh)
	tile_sh = _tile("sh")
	barra.add_child(tile_sh)
	var fav := VBoxContainer.new()
	fav.custom_minimum_size = Vector2(118, 0)
	fav.add_theme_constant_override("separation", -2)
	var fl := Tema.etichetta("FAVORE REALE", 12, Tema.TEXT_DIM, "sc")
	fav.add_child(fl)
	lab_favore = Tema.etichetta("", 22, Tema.TEXT, "grassetto")
	fav.add_child(lab_favore)
	barra.add_child(fav)
	var bal := VBoxContainer.new()
	bal.custom_minimum_size = Vector2(150, 0)
	bal.add_theme_constant_override("separation", -2)
	bal.add_child(Tema.etichetta("BALLATA", 12, Tema.TEXT_DIM, "sc"))
	lab_ballata = Tema.etichetta("", 17, Tema.TEXT, "grassetto")
	bal.add_child(lab_ballata)
	barra.add_child(bal)
	var spazio := Control.new()
	spazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(spazio)
	lab_rete = Tema.etichetta("", 15, Tema.ORO_HI, "grassetto")
	barra.add_child(lab_rete)
	btn_annulla = _tasto_barra("Annulla", func(): _annulla())
	barra.add_child(btn_annulla)
	btn_vista = _tasto_barra("Vista 3D", func(): _cambia_vista())
	barra.add_child(btn_vista)
	barra.add_child(_tasto_barra("Regole", func(): Regolamento.apri(self)))
	barra.add_child(_tasto_barra("Menu", func(): _menu_partita()))
	# --- corpo
	var corpo := HBoxContainer.new()
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 8)
	var mc := MarginContainer.new()
	mc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		mc.add_theme_constant_override(k, 8)
	mc.add_child(corpo)
	v.add_child(mc)
	area_mappa = Control.new()
	area_mappa.size_flags_horizontal = Control.SIZE_FILL
	area_mappa.resized.connect(func(): area_mappa.custom_minimum_size.x = area_mappa.size.y * 0.7727)
	area_mappa.clip_contents = true
	corpo.add_child(area_mappa)
	t2d = Tavola2D.new()
	t2d.set_anchors_preset(Control.PRESET_FULL_RECT)
	t2d.spazio_toccato.connect(_spazio_toccato)
	area_mappa.add_child(t2d)
	t3d = Tavola3D.new()
	t3d.set_anchors_preset(Control.PRESET_FULL_RECT)
	t3d.spazio_toccato.connect(_spazio_toccato)
	t3d.visible = false
	area_mappa.add_child(t3d)
	var zoom := VBoxContainer.new()
	zoom.position = Vector2(10, 10)
	area_mappa.add_child(zoom)
	zoom.add_child(_tasto_barra("+", func(): _zoom(1.25)))
	zoom.add_child(_tasto_barra("-", func(): _zoom(0.8)))
	zoom.add_child(_tasto_barra("Tutto", func(): _zoom(0)))
	# --- colonna centrale: carta e registro
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(300, 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 0.62
	col.add_theme_constant_override("separation", 6)
	corpo.add_child(col)
	col.add_child(Tema.etichetta("CARTA IN GIOCO", 13, Tema.TEXT_DIM, "sc"))
	carta_tex = TextureRect.new()
	carta_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carta_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	carta_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	carta_tex.size_flags_stretch_ratio = 1.35
	carta_tex.mouse_filter = Control.MOUSE_FILTER_STOP
	carta_tex.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _ingrandisci(carta_tex.texture))
	col.add_child(carta_tex)
	carta_info = Tema.etichetta("", 14, Tema.TEXT_DIM)
	carta_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(carta_info)
	maestro_box = PanelContainer.new()
	maestro_box.add_theme_stylebox_override("panel", Tema.box(Color("f7edd2"), Tema.ORO, 2, 8, 9))
	maestro_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	maestro_box.size_flags_stretch_ratio = 2.2
	maestro_box.visible = false
	maestro_box.clip_contents = true
	col.add_child(maestro_box)
	maestro_v = VBoxContainer.new()
	maestro_v.add_theme_constant_override("separation", 5)
	maestro_box.add_child(maestro_v)
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", Tema.box(Tema.LOG_BG, Tema.BAR_LINE, 1, 6, 8))
	rp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(rp)
	var rv := VBoxContainer.new()
	rp.add_child(rv)
	var rh := HBoxContainer.new()
	rh.add_child(Tema.etichetta("REGISTRO", 13, Tema.TEXT_DIM, "sc"))
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(sp2)
	var tutto := Button.new()
	tutto.text = "Tutto"
	tutto.flat = true
	tutto.add_theme_font_size_override("font_size", 13)
	tutto.pressed.connect(_registro_completo)
	rh.add_child(tutto)
	rv.add_child(rh)
	registro = RichTextLabel.new()
	registro.bbcode_enabled = true
	registro.scroll_active = false
	registro.scroll_following = true
	registro.fit_content = false
	registro.clip_contents = true
	registro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	registro.add_theme_font_size_override("normal_font_size", 14)
	registro.add_theme_font_size_override("bold_font_size", 14)
	rv.add_child(registro)
	# --- pannello azione (pergamena)
	var pp := PanelContainer.new()
	pp.custom_minimum_size = Vector2(430, 0)
	pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pp.size_flags_stretch_ratio = 0.78
	pp.add_theme_stylebox_override("panel", Tema.box(Tema.PAPER, Tema.PAPER_EDGE, 2, 8, 14))
	corpo.add_child(pp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pp.add_child(pv)
	testa = HBoxContainer.new()
	pv.add_child(testa)
	pannello = VBoxContainer.new()
	pannello.add_theme_constant_override("separation", 7)
	pannello.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(pannello)
	tende = Control.new()
	tende.set_anchors_preset(Control.PRESET_FULL_RECT)
	tende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	schermo.add_child(tende)

func _tile(chi: String) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(205, 0)
	p.add_theme_stylebox_override("panel", Tema.box(Color("142017"), Tema.colore_lato(chi), 2, 6, 8))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	p.add_child(v)
	var n := Tema.etichetta("Robin Hood" if chi == "rh" else "Sceriffo", 17, Tema.colore_lato(chi).lightened(0.25), "sc")
	n.name = "nome"
	n.clip_text = true
	v.add_child(n)
	var d := Tema.etichetta("", 13, Tema.TEXT)
	d.name = "dati"
	d.clip_text = true
	v.add_child(d)
	return p

func _tasto_barra(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(56, 42)
	b.pressed.connect(cb)
	return b

func _zoom(f: float) -> void:
	if vista_3d:
		if f == 0:
			t3d.vista_iniziale()
		else:
			t3d.dist /= f
			t3d._aggiorna_cam()
	else:
		if f == 0:
			t2d.zoom = 1.0
			t2d.centro = Vector2(0.5, 0.5)
			t2d.queue_redraw()
		else:
			t2d.zoom_su(t2d.size / 2.0, f)

func _cambia_vista() -> void:
	vista_3d = not vista_3d
	t3d.visible = vista_3d
	t2d.visible = not vista_3d
	btn_vista.text = "Vista 2D" if vista_3d else "Vista 3D"
	_aggiorna_tavola()

# =============================================================================
# Avvio partite
# =============================================================================

func _nuova(u: Dictionary, seme := -1) -> void:
	umani = u.duplicate()
	modo = "locale"
	tutorial = null
	scuola = null
	g = Gioco.new()
	g.nuova(seme)
	_inizia()

func _inizia() -> void:
	storia = [g.s.duplicate(true)]
	menu.visible = false
	schermo.visible = true
	ultimo_chi = ""
	_ultima_carta = 0
	_maestro_ultimo = {}
	_maestro_consiglio = {}
	_dopo_cambio()

func _riprendi(txt: String) -> void:
	var d = JSON.parse_string(txt)
	if not d is Dictionary or not d.has("s"):
		_avviso("Salvataggio non leggibile.", Tema.ERR)
		return
	g = Gioco.new()
	g.s = d["s"]
	umani = d.get("umani", {"rh": "locale", "sh": "ia"})
	for k in umani:
		if umani[k] in ["telefono", "remoto"]:
			umani[k] = "ia"
	modo = "locale"
	tutorial = null
	scuola = null
	_inizia()

func _menu_partita() -> void:
	var box := _finestra("Menu")
	box.add_child(W.tasto("Torna al gioco", func(): _chiudi_finestra()))
	box.add_child(W.tasto("Scarica il salvataggio (file)", func():
		var p := rete.scarica("robinhood_%s.json" % Time.get_datetime_string_from_system().replace(":", "-"), _testo_salvataggio())
		if p != "":
			_avviso("Salvato in " + p, Tema.OK)
		_chiudi_finestra()))
	box.add_child(W.tasto("Rivedi la partita dall'inizio", func(): _chiudi_finestra(); _replay()))
	box.add_child(W.tasto("Esci al menu principale", func():
		_chiudi_finestra()
		if modo != "locale":
			rete.chiudi()
		schermo.visible = false
		menu.visible = true
		_menu_principale(), true))

func _testo_salvataggio() -> String:
	return JSON.stringify({"s": g.s, "umani": umani, "v": VERSIONE})

# =============================================================================
# Ciclo
# =============================================================================

func _lato_umano_locale(chi: String) -> bool:
	if modo == "ospite":
		return chi == mio_lato
	return umani.get(chi, "") == "locale"

func _mostra_rh() -> bool:
	if g == null:
		return false
	if g.finita() or tutorial != null or scuola != null:
		return true
	if modo == "ospite":
		return mio_lato == "rh"
	if modo == "tv" and umani["rh"] != "locale":
		return false
	if umani["rh"] == "locale" and umani["sh"] != "locale":
		return true
	if umani["rh"] == "locale" and umani["sh"] == "locale":
		var at: Dictionary = g.s["attesa"]
		return not at.is_empty() and at["chi"] == "rh"
	return umani["rh"] == "ia" and umani["sh"] == "ia"

func _vista() -> Dictionary:
	if _mostra_rh():
		return g.s
	return g.vista("sh")

func _dopo_cambio() -> void:
	_animazioni(g.eventi)
	g.eventi = []
	if modo != "ospite":
		_salva()
	if tutorial:
		tutorial.aggiorna(self)
	_aggiorna_tutto()
	_pubblica()
	_prossimo()

func _salva() -> void:
	if g.s.get("fase", "") == "piazzamento":
		return
	if scuola:
		return
	var t := _testo_salvataggio()
	if tutorial == null:
		rete.salva(CHIAVE_SALVA, t)
		rete.salva_remoto(t)
		if modo == "tv":
			rete.salva_stanza(t)
	if storia.is_empty() or storia[-1].get("seq", -1) != g.s.get("seq", -2) or storia[-1].get("log", []).size() != g.s["log"].size():
		storia.append(g.s.duplicate(true))

func _prossimo() -> void:
	if g.finita():
		if modo != "ospite":
			rete.salva(CHIAVE_SALVA, "")
		return
	var at: Dictionary = g.s["attesa"]
	if at.is_empty():
		return
	var chi: String = at["chi"]
	if modo == "ospite":
		return
	if umani.get(chi, "") == "ia" and not _ia_in_corso and tutorial == null:
		_ia_in_corso = true
		await get_tree().create_timer(0.7 if not (umani["rh"] == "ia" and umani["sh"] == "ia") else 0.35).timeout
		_ia_in_corso = false
		if g.s["attesa"].is_empty() or g.s["attesa"]["chi"] != chi:
			return
		var cmd := ia.decidi(g, chi)
		var err := g.esegui(chi, cmd)
		if err != "":
			for c in ia.candidati(g, chi, 2):
				if g.esegui(chi, c) == "":
					err = ""
					break
		if err != "":
			push_error("IA bloccata: " + err)
			return
		_dopo_cambio()

## Il giocatore locale esegue un comando.
func manda(cmd: Dictionary) -> void:
	var at: Dictionary = g.s["attesa"]
	if at.is_empty():
		return
	var chi: String = at["chi"]
	if tutorial and not tutorial.ammesso(self, chi, cmd):
		return
	if modo == "ospite":
		rete.azione("a", {"n": int(g.s.get("seq", 0)), "lg": g.s["log"].size(), "cmd": cmd})
		_avviso("Mossa inviata...", Tema.TEXT_DIM)
		return
	if at["tipo"] == "azione":
		annulla_snap = g.s.duplicate(true)
		annulla_snap["casuale"] = false
		g.s["casuale"] = false
	var commento := {}
	if _maestro_attivo() and commenta_on:
		commento = Maestro.commenta(ia, g, chi, cmd)
	var err := g.esegui(chi, cmd)
	if err != "":
		_avviso(err, Tema.ERR)
		return
	sel = {}
	picker = {}
	if not commento.is_empty():
		_maestro_ultimo = commento
		_maestro_scheda = 0
	_dopo_cambio()

func _annulla() -> void:
	if annulla_snap.is_empty() or g.s.get("casuale", true) or modo == "ospite":
		_avviso("Non si può annullare: è già successo qualcosa di casuale o ha giocato l'avversario.", Tema.ERR)
		return
	var at: Dictionary = annulla_snap["attesa"]
	if at.is_empty() or not _lato_umano_locale(at["chi"]):
		return
	g.s = annulla_snap
	annulla_snap = {}
	sel = {}
	picker = {}
	_avviso("Mossa annullata.", Tema.TEXT)
	_dopo_cambio()

# =============================================================================
# Aggiornamento della schermata
# =============================================================================

func _aggiorna_tutto() -> void:
	if g == null:
		return
	var s := g.s
	var v := _vista()
	_dati_tile(tile_rh, "rh")
	_dati_tile(tile_sh, "sh")
	var f := int(s["favore"])
	lab_favore.text = ("Giustizia %d" % f) if f > 0 else ("Ordine %d" % (-f))
	lab_favore.add_theme_color_override("font_color", Tema.VERDE.lightened(0.35) if f > 0 else Tema.ARGENTO)
	var alla := 0
	for c in s["mazzo"]:
		alla += 1
		if int(c) >= 30:
			break
	lab_ballata.text = "%d di 3 · Ispez. fra %d" % [mini(3, int(s["ballata"])), alla]
	btn_annulla.disabled = annulla_snap.is_empty() or s.get("casuale", true)
	# carta
	var id := int(s["carta"])
	if id > 0:
		carta_tex.texture = load("res://assets/img/carte/E%02d.webp" % id)
		var c := Gioco.carta(id)
		carta_info.text = "#%d · %s · Carri %d · Prima: %s" % [id, {"regolare": "Evento", "fortuna": "Evento Fortuna", "ispezione": "Ispezione Reale", "ritorno": "Fine partita"}[c["tipo"]], int(c["carri"]), "Robin Hood" if s["primo"] == "rh" else "Sceriffo"]
		if id != _ultima_carta and _ultima_carta != -1:
			_ultima_carta = id
	else:
		carta_tex.texture = load("res://assets/img/pedine/retro_eventi.png")
		carta_info.text = ""
	# registro (ultime righe, senza barra di scorrimento)
	var righe: Array = s["log"].slice(maxi(0, s["log"].size() - 16))
	var t := ""
	for l in righe:
		var col := "#ede3c8"
		if l["c"] == "rh":
			col = "#9fd99a"
		elif l["c"] == "sh":
			col = "#c9d3d8"
		var testo: String = l["t"]
		if testo.begins_with("—") or testo.begins_with("==="):
			t += "[b][color=#f0c95a]%s[/color][/b]\n" % testo
		else:
			t += "[color=%s]%s[/color]\n" % [col, testo]
	registro.text = t
	_aggiorna_tavola()
	_costruisci_pannello()

func _dati_tile(tile: Control, chi: String) -> void:
	var s := g.s
	var d: Label = tile.find_child("dati", true, false)
	var n: Label = tile.find_child("nome", true, false)
	var at: Dictionary = s["attesa"]
	var tocca: bool = not at.is_empty() and at["chi"] == chi
	var chi_gioca: String = {"locale": "giocatore", "ia": "IA", "telefono": "telefono", "remoto": "online"}.get(umani.get(chi, ""), "")
	if modo == "ospite":
		chi_gioca = "tu" if chi == mio_lato else "avversario"
	n.text = ("Robin Hood" if chi == "rh" else "Sceriffo") + " · " + chi_gioca
	if chi == "rh":
		var pr := int(s["prigione"]) + (1 if s["rh"]["dove"] == "prigione" else 0)
		d.text = "%d Scell. · Compari %d · Accamp. %d · Prig. %d" % [int(s["soldi"]["rh"]), int(s["disp"]["mm"]), int(s["disp"]["acc"]), pr]
	else:
		d.text = "%d Scell. · Scagnozzi %d · Carri %d" % [int(s["soldi"]["sh"]), int(s["disp"]["sc"]), s["disp"]["carri"].size()]
	var st := Tema.box(Color("1d3321") if (tocca and chi == "rh") else (Color("2a3236") if tocca else Color("142017")), Tema.ORO_HI if tocca else Tema.colore_lato(chi), 3 if tocca else 2, 6, 8)
	(tile as PanelContainer).add_theme_stylebox_override("panel", st)

func _aggiorna_tavola() -> void:
	if g == null:
		return
	var v := _vista()
	var mr := _mostra_rh()
	var ev: Array = picker.get("opzioni", [])
	var sc: Array = picker.get("scelti", [])
	if vista_3d:
		t3d.aggiorna(v, mr)
		t3d.imposta_scelte(ev, sc)
	else:
		t2d.evidenzia = ev
		t2d.scelti = sc
		t2d.aggiorna(v, mr)

func _animazioni(ev: Array) -> void:
	for e in ev:
		match e["tipo"]:
			"muovi":
				t2d.aggiungi_freccia(e["da"], e["a"], e["chi"])
				t3d.lampo(e["a"], Tema.ORO_HI)
			"stato":
				t2d.lampo(e["sp"], Tema.WAX if e["st"] == "riv" else Tema.ARGENTO)
				t3d.lampo(e["sp"], Tema.WAX if e["st"] == "riv" else Tema.ARGENTO)
			"rivela", "rivela_rh", "prigione", "cattura_rh":
				var sp: String = e.get("sp", e.get("da", ""))
				t2d.lampo(sp, Tema.ERR)
				t3d.lampo(sp, Tema.ERR)
			"acc", "mm", "sc", "nuovo_carro", "voltagabbana", "disperdi", "rapina":
				t2d.lampo(e["sp"], Tema.ORO_HI)
				t3d.lampo(e["sp"], Tema.ORO_HI)
			"dado":
				_avviso("Dado %s: %+d · Rapina %s" % ["bianco" if e["bianco"] else "verde", int(e["v"]), "riuscita!" if e["ok"] else "fallita"], Tema.OK if e["ok"] else Tema.ERR)
			"viaggiatore":
				_mostra_carta_volante("res://assets/img/carte/T%02d.webp" % int(e["id"]), 2.6)
			"carta":
				_mostra_carta_volante("res://assets/img/carte/E%02d.webp" % int(e["id"]), 1.6)
			"favore":
				_avviso("Favore Reale: %s" % g.favore_testo(), Tema.ORO_HI)
			"fine":
				_avviso("Vittoria di %s!" % ("Robin Hood" if e["v"] == "rh" else "lo Sceriffo"), Tema.ORO_HI)

func _avviso(t: String, c: Color) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.box(Color(0.05, 0.08, 0.05, 0.92), c, 2, 8, 12))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Tema.etichetta(t, 18, c, "grassetto")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(480, 0)
	p.add_child(l)
	avvisi.add_child(p)
	while avvisi.get_child_count() > 4:
		avvisi.get_child(0).queue_free()
		avvisi.remove_child(avvisi.get_child(0))
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)

func _mostra_carta_volante(percorso: String, durata: float) -> void:
	var tr := TextureRect.new()
	tr.texture = load(percorso)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := size.y * 0.62
	tr.size = Vector2(h * 0.57, h)
	tr.position = Vector2(size.x * 0.42 - tr.size.x / 2, size.y * 0.2)
	tr.modulate.a = 0.0
	sopra.add_child(tr)
	var tw := create_tween()
	tw.tween_property(tr, "modulate:a", 1.0, 0.25)
	tw.tween_interval(durata)
	tw.tween_property(tr, "modulate:a", 0.0, 0.35)
	tw.tween_callback(tr.queue_free)

func _ingrandisci(t: Texture2D) -> void:
	if t == null:
		return
	var box := _finestra("")
	var tr := TextureRect.new()
	tr.texture = t
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size.y * 0.42, size.y * 0.72)
	box.add_child(tr)
	box.add_child(W.tasto("Chiudi", func(): _chiudi_finestra()))

var _fin: Control = null

func _finestra(titolo: String) -> VBoxContainer:
	_chiudi_finestra()
	_fin = ColorRect.new()
	(_fin as ColorRect).color = Color(0, 0, 0, 0.6)
	_fin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fin.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fin)
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fin.add_child(c)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.box(Tema.PAPER, Tema.ORO, 3, 12, 20))
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(420, 0)
	p.add_child(v)
	if titolo != "":
		v.add_child(W.titoletto(titolo))
	return v

func _chiudi_finestra() -> void:
	if _fin:
		_fin.queue_free()
		_fin = null

func _registro_completo() -> void:
	var box := _finestra("Registro della partita")
	var righe: Array = g.s["log"]
	var per_pagina := 22
	var pagine := maxi(1, int(ceil(righe.size() / float(per_pagina))))
	var stato := {"p": pagine - 1}
	var lab := RichTextLabel.new()
	lab.bbcode_enabled = true
	lab.scroll_active = false
	lab.custom_minimum_size = Vector2(760, 560)
	lab.add_theme_color_override("default_color", Tema.INK)
	box.add_child(lab)
	var nav := W.riga()
	box.add_child(nav)
	var mostra := func():
		var t := ""
		for l in righe.slice(stato["p"] * per_pagina, (stato["p"] + 1) * per_pagina):
			t += l["t"] + "\n"
		lab.text = t
	nav.add_child(W.tasto("Pagina precedente", func(): stato["p"] = maxi(0, stato["p"] - 1); mostra.call()))
	nav.add_child(W.tasto("Pagina successiva", func(): stato["p"] = mini(pagine - 1, stato["p"] + 1); mostra.call()))
	nav.add_child(W.tasto("Chiudi", func(): _chiudi_finestra(), true))
	mostra.call()

# =============================================================================
# Pannello azione
# =============================================================================

func _testa(chi: String, stato_t: String) -> void:
	for c in testa.get_children():
		c.queue_free()
	var icona := TextureRect.new()
	icona.texture = load("res://assets/img/pedine/%s.png" % ("arco" if chi == "rh" else "sceriffo"))
	icona.custom_minimum_size = Vector2(44, 44)
	icona.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icona.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	testa.add_child(icona)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var n := Tema.etichetta("Robin Hood" if chi == "rh" else "Lo Sceriffo", 28, Tema.VERDE_SCURO if chi == "rh" else Tema.ARGENTO_INK, "titolo")
	v.add_child(n)
	v.add_child(Tema.etichetta(stato_t, 15, Tema.INK_DIM, "sc"))
	testa.add_child(v)

func _pulisci() -> void:
	for c in pannello.get_children():
		c.queue_free()

func _aggiungi(c: Control) -> Control:
	pannello.add_child(c)
	return c

func _testo(t: String, size_ := 16, col := Tema.INK) -> void:
	_aggiungi(Tema.paragrafo(t, size_, col, 380))

func _costruisci_pannello() -> void:
	_pulisci()
	_maestro_aggiorna()
	if scuola:
		scuola.pannello(self)
		return
	if g.finita():
		_pannello_fine()
		return
	var at: Dictionary = g.s["attesa"]
	if at.is_empty():
		return
	var chi: String = at["chi"]
	if not _lato_umano_locale(chi):
		var st := "L'IA ci pensa..."
		if umani.get(chi, "") == "telefono":
			st = "Decide dal telefono"
		elif umani.get(chi, "") == "remoto" or modo == "ospite":
			st = "Tocca all'avversario online"
		_testa(chi, st)
		_testo(at.get("testo", ""), 16, Tema.INK_DIM)
		if modo == "tv":
			_qr_nel_pannello()
		if tutorial:
			tutorial.pannello(self)
		return
	# tende: nel gioco a due sullo stesso schermo nasconde la posizione di Robin Hood al cambio lato
	if umani["rh"] == "locale" and umani["sh"] == "locale" and modo == "locale" and tutorial == null and ultimo_chi != "" and ultimo_chi != chi:
		ultimo_chi = chi
		_tenda(chi)
		return
	ultimo_chi = chi
	_testa(chi, "Tocca a te")
	if tutorial:
		tutorial.pannello(self)
	match at["tipo"]:
		"piazzamento":
			_p_piazzamento()
		"carri":
			_p_carri(at)
		"azione":
			_p_azione(chi, at)
		"piano":
			_p_piano(chi, at)
		"gesta":
			_p_gesta(chi, at)
		"viaggiatore":
			_p_viaggiatore(at)
		"evento":
			_p_evento(chi, at, false)
		"ev_scelta":
			_p_evento(chi, at, true)
		"rischiera_sh", "rischiera_rh":
			_p_rischiera(chi, at)
	_aggiungi(Control.new()).size_flags_vertical = Control.SIZE_EXPAND_FILL
	var r := W.riga()
	r.add_child(W.tasto("Lascia scegliere all'IA", func():
		var cmd := ia.decidi(g, chi)
		manda(cmd)))
	_aggiungi(r)

func _tenda(chi: String) -> void:
	_pulisci()
	_testa(chi, "Cambio di giocatore")
	_testo("Passa il dispositivo %s. La posizione di Robin Hood si vede solo durante i turni di Robin Hood." % ("a Robin Hood" if chi == "rh" else "allo Sceriffo"), 17)
	_aggiungi(W.tasto("Sono pronto", func(): _aggiorna_tutto(), true))
	_aggiorna_tavola()

func _pannello_fine() -> void:
	var v: String = g.s["fine"]["v"]
	_testa(v, "Fine della partita")
	_aggiungi(Tema.paragrafo("Vince %s!" % ("Robin Hood" if v == "rh" else "lo Sceriffo"), 30, Tema.WAX, 380))
	_testo(g.s["fine"]["motivo"], 17)
	_aggiungi(W.tasto("Rivedi la partita (replay continuo)", func(): _replay(), true))
	_aggiungi(W.tasto("Nuova partita", func(): _nuova(umani)))
	_aggiungi(W.tasto("Menu principale", func(): schermo.visible = false; menu.visible = true; _menu_principale()))

# --- scelta degli spazi sulla mappa -----------------------------------------

## Attiva la scelta di spazi: opzioni valide, già scelti, callback(id).
func _scegli_spazi(opzioni: Array, scelti: Array, cb: Callable) -> void:
	picker = {"opzioni": opzioni, "scelti": scelti, "cb": cb}
	_aggiorna_tavola()

func _spazio_toccato(id: String) -> void:
	if picker.is_empty():
		return
	if not id in picker["opzioni"] and not id in picker["scelti"]:
		_avviso("%s non si può scegliere ora." % Mappa.nome(id), Tema.ERR)
		return
	picker["cb"].call(id)

func _ricostruisci() -> void:
	_costruisci_pannello()

## Elenco degli spazi validi anche come tasti (utile su iPad o se la mappa è zoomata).
func _tasti_spazi(opzioni: Array, scelti: Array, cb: Callable) -> void:
	var gr := W.griglia(3)
	for id in opzioni + scelti.filter(func(x): return not x in opzioni):
		var b := W.interruttore(Mappa.BREVI[id], id in scelti, func(_v): cb.call(id))
		gr.add_child(b)
	_aggiungi(gr)

# --- piazzamento -------------------------------------------------------------

func _p_piazzamento() -> void:
	if sel.is_empty():
		sel = {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"}
	_testo("Disponi Robin Hood e tre Allegri Compari, Nascosti, fra le due Foreste e Remston. Lo Sceriffo non saprà quale pezzo è Robin Hood.")
	var tot := 0
	for k in ["shire", "southwell", "remston"]:
		tot += int(sel["pos"][k])
	for k in ["shire", "southwell", "remston"]:
		var r := W.riga()
		var c := W.contatore(Mappa.nome(k), int(sel["pos"][k]), 0, int(sel["pos"][k]) + 3 - tot, func(v): sel["pos"][k] = v; _ricostruisci())
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(c)
		var b := W.interruttore("Robin Hood", sel["rh"] == k, func(_v): sel["rh"] = k; _ricostruisci())
		b.custom_minimum_size = Vector2(120, 36)
		b.size_flags_horizontal = Control.SIZE_SHRINK_END
		r.add_child(b)
		_aggiungi(r)
	_testo("Allegri Compari disposti: %d di 3." % tot, 15, Tema.INK_DIM)
	var b := W.tasto("Conferma la banda", func(): manda(sel.duplicate(true)), true)
	b.disabled = tot != 3
	_aggiungi(b)
	_aggiungi(W.titoletto("Aperture consigliate"))
	var gr := W.griglia(3)
	gr.add_child(W.tasto("Classica", func(): sel = {"pos": {"shire": 1, "southwell": 1, "remston": 1}, "rh": "shire"}; _ricostruisci()))
	gr.add_child(W.tasto("Bilanciata", func(): sel = {"pos": {"shire": 1, "southwell": 0, "remston": 2}, "rh": "southwell"}; _ricostruisci()))
	gr.add_child(W.tasto("Aggressiva", func(): sel = {"pos": {"shire": 1, "southwell": 2, "remston": 0}, "rh": "remston"}; _ricostruisci()))
	_aggiungi(gr)

# --- carri -------------------------------------------------------------------

func _p_carri(at: Dictionary) -> void:
	if not sel.has("carri"):
		sel = {"carri": {}}
	var n := int(at["n"])
	_testo(at["testo"])
	var lista := g.carri_sulla_mappa()
	for c in lista:
		var k := "%s/%d" % [c["sp"], int(c["i"])]
		var cr: Dictionary = g.s["sp"][c["sp"]]["carri"][int(c["i"])]
		var r := W.riga()
		var nome: String = "Carro %s a %s → %s" % [Gioco.CARRI[cr["t"]], Mappa.BREVI[c["sp"]], Mappa.BREVI[Mappa.STRADA[c["sp"]]]]
		var b := W.interruttore(nome, sel["carri"].has(k), func(v):
			if v:
				sel["carri"][k] = {"sp": c["sp"], "i": int(c["i"]), "scorta": g.sc(c["sp"]) > 0}
			else:
				sel["carri"].erase(k)
			_ricostruisci())
		r.add_child(b)
		if sel["carri"].has(k) and g.sc(c["sp"]) > 0:
			var s := W.interruttore("Con scorta", sel["carri"][k]["scorta"], func(v): sel["carri"][k]["scorta"] = v)
			s.custom_minimum_size = Vector2(120, 36)
			s.size_flags_horizontal = Control.SIZE_SHRINK_END
			r.add_child(s)
		_aggiungi(r)
	var bt := W.tasto("Muovi i Carri (%d/%d)" % [sel["carri"].size(), n], func(): manda({"mosse": sel["carri"].values()}), true)
	bt.disabled = sel["carri"].size() != n
	_aggiungi(bt)
	_scegli_spazi([], [], func(_x): pass)

# --- scelta dell'azione ------------------------------------------------------

func _p_azione(chi: String, at: Dictionary) -> void:
	var c := g.carta_corrente()
	var lato := "u" if chi == "rh" else "s"
	_testo(at["testo"])
	var box: Array = at["box"]
	if "evento" in box:
		var ok := g.evento_giocabile(chi)
		if modo == "ospite" and _aiuto_remoto.has("evento_ok"):
			ok = bool(_aiuto_remoto["evento_ok"])
		var tit: String = c.get(lato + "_titolo", "")
		var b := W.tasto("Evento: %s" % tit if ok else "Evento (nessun effetto per te)", func(): manda({"op": "evento"}), false, Tema.VERDE_SCURO if chi == "rh" else Tema.ARGENTO_INK)
		b.disabled = not ok
		_aggiungi(b)
		if ok:
			_testo(c.get(lato + "_testo", ""), 14, Tema.INK_DIM)
	if "pd" in box:
		_aggiungi(W.tasto("Piani e Azioni (Piano in sino a 3 spazi + Azione)", func(): manda({"op": "pd"}), true))
	if "singolo" in box:
		_aggiungi(W.tasto("Piano Singolo (un solo spazio)", func(): manda({"op": "singolo"})))
	_aggiungi(W.titoletto("Oppure passa"))
	var gr := W.griglia(3)
	for b in box:
		var guad := 1 if chi == "rh" else (Gioco.ORDINE_BOX.find(b) + 1)
		gr.add_child(W.tasto("%s\n+%d Scell." % [Gioco.NOMI_BOX[b], guad], func(): manda({"op": "passa", "box": b})))
	_aggiungi(gr)
	var primo_dopo := "Chi occupa la casella più a sinistra (Piano Singolo, poi Evento, poi Piani e Azioni) sarà Primo Disponibile alla prossima carta."
	_testo(primo_dopo, 13, Tema.INK_FAINT)
	_scegli_spazi([], [], func(_x): pass)

# --- Piani ---------------------------------------------------------------------

func _p_piano(chi: String, at: Dictionary) -> void:
	var piani: Array = at["piani"]
	if not sel.has("piano") or not sel["piano"] in piani:
		sel = {"piano": piani[0], "spazi": [], "det": {}, "mosse": []}
	_testo(at.get("testo", ""))
	var gr := W.griglia(3)
	for pi in piani:
		gr.add_child(W.interruttore(Gioco.NOMI_PIANI[pi], sel["piano"] == pi, func(_v): sel = {"piano": pi, "spazi": [], "det": {}, "mosse": []}; _ricostruisci()))
	_aggiungi(gr)
	var pi: String = sel["piano"]
	var mx := int(at.get("max", 3))
	var gratis := bool(at.get("gratis", false))
	var ammessi := g.spazi_piano(chi, pi, at)
	var spiega := {
		"recluta": "Tocca fino a %d spazi non Sottomessi. Per ognuno scegli: un Allegro Compare (due se c'è un Accampamento), un Accampamento al posto di un Compare (+1 Giustizia), oppure Nascondere tutta la banda di un Accampamento. Costo 1 a spazio.",
		"furtivo": "Tocca uno spazio di partenza e poi uno adiacente di arrivo; regola quanti pezzi muovere. Fino a %d spazi di partenza, costo 1 ciascuno. Chi entra in uno spazio Sottomesso con più di 3 pezzi in tutto (contando gli Scagnozzi) viene Rivelato, altrimenti è Nascosto.",
		"rapina": "Tocca fino a %d spazi con Allegri Compari Nascosti (o Robin Hood). Scegli il bersaglio e quanti Compari Rivelare: vince se pezzi + dado superano Scagnozzi + Difesa. Gratis.",
		"assolda": "Tocca fino a %d spazi: Nottingham (+4 Scagnozzi), Comuni Sottomessi (+2) o Comuni In Rivolta con più Scagnozzi che Compari (tornano Sottomessi). Costo 2 a spazio.",
		"pattuglia": "Tocca fino a %d destinazioni e regola quanti Scagnozzi arrivano dagli spazi adiacenti. Poi si Rivela un Compare per Scagnozzo (uno ogni due nelle Foreste). Costo 2 a destinazione.",
		"cattura": "Tocca fino a %d spazi con Scagnozzi e pezzi Rivelati: un pezzo per Scagnozzo (ogni 2 nei Comuni In Rivolta) va in Prigione; Robin Hood e gli Accampamenti per ultimi. Gratis.",
	}
	_testo(spiega[pi] % mx, 14, Tema.INK_DIM)
	match pi:
		"furtivo":
			_costruttore_mosse(chi, at, true)
		"pattuglia":
			_costruttore_pattuglia(at)
		_:
			var scelti: Array = sel["spazi"]
			var cb := func(id):
				if id in sel["spazi"]:
					sel["spazi"].erase(id)
					sel["det"].erase(id)
				elif sel["spazi"].size() < mx:
					sel["spazi"].append(id)
					sel["det"][id] = _det_iniziale(pi, id)
				_ricostruisci()
			_scegli_spazi(ammessi.filter(func(x): return not x in scelti), scelti, cb)
			_tasti_spazi(ammessi, scelti, cb)
			for id in scelti:
				_riga_dettaglio(chi, pi, id)
	var n_sp: int = sel["spazi"].size()
	if pi == "furtivo":
		var o := {}
		for m in sel["mosse"]:
			o[m["da"]] = true
		n_sp = o.size()
	elif pi == "pattuglia":
		n_sp = sel["spazi"].size()
	var costo := 0 if gratis else g.costo_piano(pi) * n_sp
	var r := W.riga()
	var b := W.tasto("Esegui %s (costo %d)" % [Gioco.NOMI_PIANI[pi], costo], func(): manda(_comando_piano()), true)
	b.disabled = n_sp == 0 or costo > int(g.s["soldi"][chi])
	r.add_child(b)
	if at.get("opz", false):
		r.add_child(W.tasto("Rinuncia", func(): manda({"salta": true})))
	_aggiungi(r)

func _det_iniziale(pi: String, id: String):
	match pi:
		"recluta":
			var d: Dictionary = g.s["sp"][id]
			if int(d["acc"]) > 0:
				return "mm"
			if int(d["h"]) + int(d["r"]) > 0 and int(g.s["disp"]["acc"]) > 0:
				return "campo"
			return "mm"
		"rapina":
			var b := "viaggiatore"
			if not g.s["sp"][id]["carri"].is_empty():
				b = "carro"
			return {"b": b, "ci": 0, "rivela": int(g.s["sp"][id]["h"]), "rh": g.rh_rivelato_in(id)}
	return {}

func _riga_dettaglio(chi: String, pi: String, id: String) -> void:
	var box := VBoxContainer.new()
	box.add_child(Tema.etichetta(Mappa.nome(id), 16, Tema.WAX, "grassetto"))
	match pi:
		"recluta":
			var d: Dictionary = g.s["sp"][id]
			var gr := W.griglia(3)
			var opz := [["mm", "Compar%s" % ("i +2" if int(d["acc"]) > 0 else "e +1")]]
			if int(d["acc"]) < g.capienza_acc(id) and int(d["h"]) + int(d["r"]) > 0 and int(g.s["disp"]["acc"]) > 0:
				opz.append(["campo", "Accampamento"])
			if int(d["acc"]) > 0:
				opz.append(["nascondi", "Nascondi tutti"])
			for o in opz:
				gr.add_child(W.interruttore(o[1], sel["det"][id] == o[0], func(_v): sel["det"][id] = o[0]; _ricostruisci()))
			box.add_child(gr)
		"rapina":
			var r: Dictionary = sel["det"][id]
			var gr := W.griglia(3)
			gr.add_child(W.interruttore("Viaggiatore", r["b"] == "viaggiatore", func(_v): r["b"] = "viaggiatore"; _ricostruisci()))
			var carri: Array = g.s["sp"][id]["carri"]
			for i in carri.size():
				var nome: String = "Carro" if not carri[i]["riv"] else "Carro " + Gioco.CARRI[carri[i]["t"]]
				gr.add_child(W.interruttore(nome, r["b"] == "carro" and int(r["ci"]) == i, func(_v): r["b"] = "carro"; r["ci"] = i; _ricostruisci()))
			if id == Mappa.NOTT:
				gr.add_child(W.interruttore("Tesoro", r["b"] == "tesoro", func(_v): r["b"] = "tesoro"; _ricostruisci()))
			box.add_child(gr)
			var h := int(g.s["sp"][id]["h"])
			box.add_child(W.contatore("Compari da Rivelare", int(r["rivela"]), 0, h, func(v): r["rivela"] = v; _ricostruisci()))
			if g.rh_in(id) and chi == "rh":
				box.add_child(W.interruttore("Partecipa Robin Hood" + (" (si Rivela)" if g.s["rh"]["nasc"] else ""), r["rh"], func(v): r["rh"] = v; _ricostruisci()))
			var forza := int(r["rivela"]) + (1 if r["rh"] else 0)
			var dif := g.sc(id) + (2 if r["b"] == "carro" and not carri.is_empty() and carri[int(r["ci"])]["riv"] and carri[int(r["ci"])]["t"] == "tra" else 0)
			var bianco := g.sub_per_rapina(id)
			var prob := ""
			if forza <= 0:
				prob = "Senza pezzi Rivelati la Rapina non si può fare."
			elif r["b"] == "viaggiatore":
				prob = "Probabilità di successo: %s contro Difesa 0, %s contro Difesa 1, %s contro Difesa 2 (il Viaggiatore si scopre solo dopo)." % [Analisi.percento(Analisi.prob_rapina(forza, g.sc(id), bianco)), Analisi.percento(Analisi.prob_rapina(forza, g.sc(id) + 1, bianco)), Analisi.percento(Analisi.prob_rapina(forza, g.sc(id) + 2, bianco))]
			elif r["b"] == "carro" and not carri.is_empty() and not carri[int(r["ci"])]["riv"]:
				prob = "Probabilità di successo: %s se è un Carro normale, %s se è una Trappola (Difesa 2)." % [Analisi.percento(Analisi.prob_rapina(forza, g.sc(id), bianco)), Analisi.percento(Analisi.prob_rapina(forza, g.sc(id) + 2, bianco))]
			else:
				prob = "Probabilità di successo: %s." % Analisi.percento(Analisi.prob_rapina(forza, dif, bianco))
			box.add_child(Tema.paragrafo("Forza %d contro %d Scagnozzi%s; dado %s. %s" % [forza, g.sc(id), " + Difesa del bersaglio" if r["b"] != "tesoro" else "", "bianco (-2..+2)" if bianco else "verde (-1..+3)", prob], 14, Tema.INK_DIM, 360))
		"assolda":
			var t := "+4 Scagnozzi" if id == Mappa.NOTT else ("torna Sottomesso" if g.is_riv(id) else "+2 Scagnozzi")
			box.add_child(Tema.etichetta(t, 14, Tema.INK_DIM))
		"cattura":
			var n := g.sc(id) / (2 if g.is_riv(id) else 1)
			box.add_child(Tema.etichetta("Può togliere sino a %d pezzi Rivelati." % n, 14, Tema.INK_DIM))
	_aggiungi(box)

## Movimento Furtivo: mosse da -> a.
func _costruttore_mosse(chi: String, at: Dictionary, furtivo: bool) -> void:
	var mx := int(at.get("max", 3))
	var orig := {}
	for m in sel["mosse"]:
		orig[m["da"]] = true
	var origini := g.spazi_piano(chi, "furtivo", at)
	if sel.get("da", "") == "":
		var possibili := origini.filter(func(x): return orig.has(x) or orig.size() < mx)
		_testo("Tocca lo spazio di PARTENZA.", 15, Tema.WAX)
		_scegli_spazi(possibili, [], func(id): sel["da"] = id; _ricostruisci())
		_tasti_spazi(possibili, [], func(id): sel["da"] = id; _ricostruisci())
	else:
		var da: String = sel["da"]
		var dest := g.vicini(da, true)
		_testo("Da %s: tocca lo spazio di ARRIVO adiacente." % Mappa.nome(da), 15, Tema.WAX)
		var cb := func(id):
			var comuni := int(g.s["sp"][da]["h"]) + int(g.s["sp"][da]["r"])
			for m in sel["mosse"]:
				if m["da"] == da:
					comuni -= int(m["n"])
			var rh_libero: bool = g.rh_in(da) and chi == "rh" and not sel["mosse"].any(func(m): return m.get("rh", false))
			sel["mosse"].append({"da": da, "a": id, "n": maxi(0, comuni), "rh": rh_libero and comuni == 0})
			sel["da"] = ""
			_ricostruisci()
		_scegli_spazi(dest, [da], cb)
		var r := W.riga()
		r.add_child(W.tasto("Cambia partenza", func(): sel["da"] = ""; _ricostruisci()))
		_aggiungi(r)
	for i in sel["mosse"].size():
		var m: Dictionary = sel["mosse"][i]
		var box := VBoxContainer.new()
		box.add_child(Tema.etichetta("%s → %s" % [Mappa.BREVI[m["da"]], Mappa.BREVI[m["a"]]], 16, Tema.WAX, "grassetto"))
		var disp := int(g.s["sp"][m["da"]]["h"]) + int(g.s["sp"][m["da"]]["r"])
		for m2 in sel["mosse"]:
			if m2 != m and m2["da"] == m["da"]:
				disp -= int(m2["n"])
		box.add_child(W.contatore("Allegri Compari", int(m["n"]), 0, maxi(0, disp), func(v): m["n"] = v; _ricostruisci()))
		if g.rh_in(m["da"]) and chi == "rh":
			box.add_child(W.interruttore("Con Robin Hood", m.get("rh", false), func(v):
				for m2 in sel["mosse"]:
					m2["rh"] = false
				m["rh"] = v
				_ricostruisci()))
		box.add_child(W.tasto("Togli questa mossa", func(): sel["mosse"].remove_at(i); _ricostruisci()))
		_aggiungi(box)

func _costruttore_pattuglia(at: Dictionary) -> void:
	var mx := int(at.get("max", 3))
	var ammessi := g.spazi_piano("sh", "pattuglia", at)
	var cb := func(id):
		if id in sel["spazi"]:
			sel["spazi"].erase(id)
			sel["mosse"] = sel["mosse"].filter(func(m): return m["a"] != id)
		elif sel["spazi"].size() < mx:
			sel["spazi"].append(id)
		_ricostruisci()
	_scegli_spazi(ammessi.filter(func(x): return not x in sel["spazi"]), sel["spazi"], cb)
	_tasti_spazi(ammessi, sel["spazi"], cb)
	for a in sel["spazi"]:
		var box := VBoxContainer.new()
		box.add_child(Tema.etichetta("Destinazione: %s" % Mappa.nome(a), 16, Tema.WAX, "grassetto"))
		for da in g.vicini(a, false):
			if g.sc(da) <= 0:
				continue
			var m := {}
			for x in sel["mosse"]:
				if x["da"] == da and x["a"] == a:
					m = x
			var usati := 0
			for x in sel["mosse"]:
				if x["da"] == da and x["a"] != a:
					usati += int(x["n"])
			var val := int(m.get("n", 0))
			box.add_child(W.contatore("da %s" % Mappa.BREVI[da], val, 0, g.sc(da) - usati, func(v):
				sel["mosse"] = sel["mosse"].filter(func(x): return not (x["da"] == da and x["a"] == a))
				if v > 0:
					sel["mosse"].append({"da": da, "a": a, "n": v})
				_ricostruisci()))
		_aggiungi(box)

func _comando_piano() -> Dictionary:
	var pi: String = sel["piano"]
	match pi:
		"furtivo":
			return {"piano": pi, "det": {"mosse": sel["mosse"].filter(func(m): return int(m["n"]) > 0 or m.get("rh", false))}}
		"pattuglia":
			return {"piano": pi, "spazi": sel["spazi"], "det": {"mosse": sel["mosse"]}}
	return {"piano": pi, "spazi": sel["spazi"], "det": sel["det"]}

# --- Gesta ---------------------------------------------------------------------

func _p_gesta(chi: String, at: Dictionary) -> void:
	var amm: Array = at["ammesse"]
	if not sel.has("g") or not sel["g"] in amm:
		sel = {"g": "", "spazi": []}
	_testo(at.get("testo", ""))
	var gr := W.griglia(2)
	for ge in amm:
		var c := g.costo_gesta(ge, at)
		gr.add_child(W.interruttore("%s%s" % [Gioco.NOMI_GESTA[ge], (" (%d)" % c) if c > 0 else ""], sel["g"] == ge, func(_v): sel = {"g": ge, "spazi": [], "n": 4, "tipi": {}}; _ricostruisci()))
	_aggiungi(gr)
	var ge: String = sel["g"]
	if ge == "":
		_scegli_spazi([], [], func(_x): pass)
		_aggiungi(W.tasto("Nessuna Azione: fine turno", func(): manda({"g": "nessuna"}), true))
		return
	var spiega := {
		"voltagabbana": "Tocca un Comune In Rivolta con un Allegro Compare: uno Scagnozzo diventa un Compare.",
		"donare": "Tocca sino a %d Comuni Sottomessi con almeno tanti Compari quanti Scagnozzi: diventano In Rivolta." % int(at.get("max_donare", 2)),
		"spavalderia": "Robin Hood (e un compagno dello stesso spazio) si Nascondono e saltano in spazi adiacenti; dalla Prigione evade a Nottingham o accanto.",
		"ispirare": "Robin Hood Nascosto in un Comune si Rivela: Sottomesso diventa In Rivolta, In Rivolta dà +1 Giustizia.",
		"cavalcata": "Tocca un Comune qualsiasi: vi arrivano sino a 4 Scagnozzi da Nottingham.",
		"confisca": "Tocca sino a 2 Comuni Sottomessi con Scagnozzi: ricevono un Carro e diventano In Rivolta.",
		"disperdere": "Tocca un Comune con Scagnozzi: togli sino a 2 pezzi della banda (anche Nascosti), poi diventa In Rivolta.",
	}
	_testo(spiega[ge], 14, Tema.INK_DIM)
	var spazi := g.spazi_gesta(chi, ge, at)
	match ge:
		"voltagabbana", "ispirare", "disperdere":
			var cb := func(id): manda({"g": ge, "sp": id})
			_scegli_spazi(spazi, [], cb)
			_tasti_spazi(spazi, [], cb)
		"donare":
			var mx := int(at.get("max_donare", 2))
			var cb := func(id):
				if id in sel["spazi"]:
					sel["spazi"].erase(id)
				elif sel["spazi"].size() < mx:
					sel["spazi"].append(id)
				_ricostruisci()
			_scegli_spazi(spazi.filter(func(x): return not x in sel["spazi"]), sel["spazi"], cb)
			_tasti_spazi(spazi, sel["spazi"], cb)
			var b := W.tasto("Dona (%d Scellini)" % (g.costo_gesta(ge, at) * sel["spazi"].size()), func(): manda({"g": ge, "spazi": sel["spazi"]}), true)
			b.disabled = sel["spazi"].is_empty()
			_aggiungi(b)
		"cavalcata":
			var mx := mini(4, g.sc(Mappa.NOTT))
			sel["n"] = clampi(int(sel.get("n", mx)), 1, mx)
			_aggiungi(W.contatore("Scagnozzi da Nottingham", int(sel["n"]), 1, mx, func(v): sel["n"] = v; _ricostruisci()))
			var cb := func(id): manda({"g": ge, "sp": id, "n": sel["n"]})
			_scegli_spazi(spazi, [], cb)
			_tasti_spazi(spazi, [], cb)
		"confisca":
			var cb := func(id):
				if id in sel["spazi"]:
					sel["spazi"].erase(id)
				elif sel["spazi"].size() < 2:
					sel["spazi"].append(id)
					sel["tipi"][id] = _tipo_libero()
				_ricostruisci()
			_scegli_spazi(spazi.filter(func(x): return not x in sel["spazi"]), sel["spazi"], cb)
			_tasti_spazi(spazi, sel["spazi"], cb)
			for id in sel["spazi"]:
				var r := W.riga()
				r.add_child(Tema.etichetta(Mappa.BREVI[id], 15, Tema.INK, "grassetto"))
				for t in ["tal", "tri", "tra"]:
					if t in g.s["disp"]["carri"]:
						r.add_child(W.interruttore(Gioco.CARRI[t], sel["tipi"][id] == t, func(_v): sel["tipi"][id] = t; _ricostruisci()))
				_aggiungi(r)
			var b := W.tasto("Confisca", func():
				var l := []
				for id in sel["spazi"]:
					l.append({"sp": id, "t": sel["tipi"][id]})
				manda({"g": ge, "conf": l}), true)
			b.disabled = sel["spazi"].is_empty()
			_aggiungi(b)
		"spavalderia":
			_costruttore_spavalderia(at)
	_aggiungi(W.tasto("Nessuna Azione", func(): manda({"g": "nessuna"})))

func _tipo_libero() -> String:
	var usati := []
	for k in sel.get("tipi", {}):
		usati.append(sel["tipi"][k])
	var disp: Array = g.s["disp"]["carri"].duplicate()
	for u in usati:
		disp.erase(u)
	for t in ["tri", "tal", "tra"]:
		if t in disp:
			return t
	return "tal"

func _costruttore_spavalderia(at: Dictionary) -> void:
	var qualsiasi := bool(at.get("qualsiasi_mm", false))
	if not qualsiasi and g.s["rh"]["dove"] == "prigione":
		var dest := [Mappa.NOTT] + g.vicini(Mappa.NOTT, true)
		var cb := func(id): manda({"g": "spavalderia", "rh_a": id})
		_testo("Robin Hood evade: tocca Nottingham o uno spazio adiacente.", 15, Tema.WAX)
		_scegli_spazi(dest, [], cb)
		_tasti_spazi(dest, [], cb)
		return
	var da: String = sel.get("da", "" if qualsiasi else g.s["rh"]["dove"])
	if da == "":
		var cb := func(id): sel["da"] = id; _ricostruisci()
		var l := g.spazi_gesta("rh", "spavalderia", at)
		_testo("Tocca lo spazio dell'Allegro Compare che agisce.", 15, Tema.WAX)
		_scegli_spazi(l, [], cb)
		_tasti_spazi(l, [], cb)
		return
	sel["da"] = da
	var vic := g.vicini(da, true)
	if sel.get("rh_a", "") == "":
		_testo("Da %s: tocca dove salta %s." % [Mappa.nome(da), "il Compare" if qualsiasi else "Robin Hood"], 15, Tema.WAX)
		var cb := func(id): sel["rh_a"] = id; _ricostruisci()
		_scegli_spazi(vic, [da], cb)
		_tasti_spazi(vic, [], cb)
		return
	var altri := int(g.s["sp"][da]["h"]) + int(g.s["sp"][da]["r"]) - (1 if qualsiasi else 0)
	_testo("%s salta a %s." % ["Il Compare" if qualsiasi else "Robin Hood", Mappa.nome(sel["rh_a"])], 15, Tema.INK)
	if altri > 0:
		_testo("Puoi portare un compagno: tocca dove va (o conferma senza).", 14, Tema.INK_DIM)
		var cb := func(id): sel["comp_a"] = id; _ricostruisci()
		_scegli_spazi(vic, [sel["rh_a"]] + ([sel["comp_a"]] if sel.get("comp_a", "") != "" else []), cb)
		_tasti_spazi(vic, [sel.get("comp_a", "")] if sel.get("comp_a", "") != "" else [], cb)
	else:
		_scegli_spazi([], [sel["rh_a"]], func(_x): pass)
	var cmd := {"g": "spavalderia", "da": da, "rh_a": sel["rh_a"], "comp_a": sel.get("comp_a", "")}
	var r := W.riga()
	r.add_child(W.tasto("Spavalderia!", func(): manda(cmd), true))
	r.add_child(W.tasto("Ricomincia", func(): sel = {"g": "spavalderia"}; _ricostruisci()))
	_aggiungi(r)

# --- Viaggiatore ---------------------------------------------------------------

func _p_viaggiatore(at: Dictionary) -> void:
	var tv := int(at["carta"])
	var c := Gioco.viaggiatore(tv)
	var p: Dictionary = at["ctx"]
	carta_tex.texture = load("res://assets/img/carte/T%02d.webp" % tv)
	_testo("Sulla strada per %s passa %s (Difesa %d). Robin Hood ha forza %d contro %d Scagnozzi + %d di Difesa; il dado è %s." % [
		Mappa.nome(p["sp"]), c["titolo"], int(c["difesa"]), int(p["forza"]), g.sc(p["sp"]), int(c["difesa"]),
		"bianco (-2..+2)" if g.sub_per_rapina(p["sp"]) else "verde (-1..+3)"] + " Probabilità di successo: %s." % Analisi.percento(Analisi.prob_rapina(int(p["forza"]) + int(p.get("bonus", 0)), g.sc(p["sp"]) + int(c["difesa"]), g.sub_per_rapina(p["sp"]))))
	_aggiungi(W.tasto("%s\n%s" % [c["u_titolo"], c["u_testo"]], func(): manda({"opz": "u"}), false))
	if c.has("s_testo"):
		var b := W.tasto("%s\n%s" % [c["s_titolo"], c["s_testo"]], func(): manda({"opz": "s"}), false, Tema.VERDE_SCURO)
		if c["tipo"] == "richard" and int(g.s["soldi"]["rh"]) < 3:
			b.disabled = true
		_aggiungi(b)
	_scegli_spazi([], [p["sp"]], func(_x): pass)

# --- Eventi ---------------------------------------------------------------------

func _p_evento(chi: String, at: Dictionary, facoltativo: bool) -> void:
	_testo(at.get("testo", ""))
	if at.get("pioggia", false):
		_aggiungi(W.tasto("Piano Singolo", func(): manda({"op": "piano"}), true))
		_aggiungi(W.tasto("Prendi 2 Scellini", func(): manda({"op": "soldi"})))
		return
	var campi: Array = at.get("campi", [])
	if not sel.has("p"):
		sel = {"p": {}}
	var p: Dictionary = sel["p"]
	var mappa_usata := false
	for f in campi:
		var k: String = f["k"]
		_aggiungi(Tema.etichetta(f["testo"], 15, Tema.WAX, "grassetto"))
		match f["tipo"]:
			"spazio":
				var cb := func(id): p[k] = id; _ricostruisci()
				if not mappa_usata and not p.has(k):
					_scegli_spazi(f["opzioni"], [], cb)
					mappa_usata = true
				_tasti_spazi(f["opzioni"], [p[k]] if p.has(k) else [], cb)
			"spazi":
				if not p.has(k):
					p[k] = []
				var cb := func(id):
					if id in p[k]:
						p[k].erase(id)
					elif p[k].size() < int(f["max"]):
						p[k].append(id)
					_ricostruisci()
				if not mappa_usata:
					_scegli_spazi(f["opzioni"].filter(func(x): return not x in p[k]), p[k], cb)
					mappa_usata = true
				_tasti_spazi(f["opzioni"], p[k], cb)
			"numero":
				if not p.has(k):
					p[k] = int(f["max"])
				_aggiungi(W.contatore("Quanti", int(p[k]), int(f["min"]), int(f["max"]), func(v): p[k] = v; _ricostruisci()))
			"si_no":
				if not p.has(k):
					p[k] = true
				var r := W.riga()
				r.add_child(W.interruttore("Sì", p[k] == true, func(_v): p[k] = true; _ricostruisci()))
				r.add_child(W.interruttore("No", p[k] == false, func(_v): p[k] = false; _ricostruisci()))
				_aggiungi(r)
			"confine":
				var gr := W.griglia(2)
				for i in f["opzioni"]:
					var c: Array = Mappa.FIUMI[int(i)]
					gr.add_child(W.interruttore("%s - %s" % [Mappa.BREVI[c[0]], Mappa.BREVI[c[1]]], p.get(k, -1) == int(i), func(_v): p[k] = int(i); _ricostruisci()))
				_aggiungi(gr)
			"carri":
				if not p.has(k):
					p[k] = []
				var l: Array = p.get("spazi", [])
				while p[k].size() < l.size():
					var dispo: Array = g.s["disp"]["carri"].duplicate()
					for t in p[k]:
						dispo.erase(t)
					p[k].append(dispo[0] if not dispo.is_empty() else "tal")
				for i in l.size():
					var r := W.riga()
					r.add_child(Tema.etichetta(Mappa.BREVI[l[i]], 15, Tema.INK))
					for t in ["tal", "tri", "tra"]:
						if t in g.s["disp"]["carri"]:
							r.add_child(W.interruttore(Gioco.CARRI[t], p[k][i] == t, func(_v): p[k][i] = t; _ricostruisci()))
					_aggiungi(r)
			"prendi":
				if not p.has(k):
					p[k] = {}
				var tot := 0
				for x in p[k]:
					tot += int(p[k][x])
				if p.get("rh", false):
					tot += 1
				var mx := int(f["max"])
				var nuovi := bool(f.get("nuovi", false))
				for x in f["opzioni"]:
					var disp := mx if nuovi else _pezzi_per(chi, f, x)
					if disp <= 0:
						continue
					var v := int(p[k].get(x, 0))
					_aggiungi(W.contatore(Mappa.BREVI[x], v, 0, mini(disp, v + mx - tot), func(nv):
						if nv == 0:
							p[k].erase(x)
						else:
							p[k][x] = nv
						_ricostruisci()))
				if f.get("rh", false) and chi == "rh":
					_aggiungi(W.interruttore("Anche Robin Hood", p.get("rh", false), func(v): p["rh"] = v; _ricostruisci()))
	if not mappa_usata:
		_scegli_spazi([], [], func(_x): pass)
	var r := W.riga()
	r.add_child(W.tasto("Esegui l'Evento" if not facoltativo else "Conferma", func(): manda({"p": p}), true))
	if facoltativo:
		r.add_child(W.tasto("Rinuncia", func(): manda({"p": {}})))
	_aggiungi(r)

func _pezzi_per(chi: String, f: Dictionary, x: String) -> int:
	var t: String = f.get("testo", "")
	if "Scagnozzi" in t:
		return g.sc(x)
	if "Rivelati" in t:
		return int(g.s["sp"][x]["r"])
	if chi == "sh":
		return g.mm(x)
	return int(g.s["sp"][x]["h"]) + int(g.s["sp"][x]["r"])

# --- Rischieramento -----------------------------------------------------------

func _p_rischiera(chi: String, at: Dictionary) -> void:
	_testo(at["testo"])
	if not sel.has("cmd"):
		sel = {"cmd": ia.decidi(g, chi), "mano": false}
	var cmd: Dictionary = sel["cmd"]
	if not sel["mano"]:
		_aggiungi(W.titoletto("Proposta"))
		var righe := []
		for m in cmd.get("mosse", []):
			if int(m.get("n", 0)) > 0 or m.get("rh", false):
				righe.append("%s → %s: %d%s" % [Mappa.BREVI[m["da"]], Mappa.BREVI[m["a"]], int(m.get("n", 0)), " + Robin Hood" if m.get("rh", false) else ""])
		if cmd.has("rh_foresta"):
			righe.append("Robin Hood torna a %s" % Mappa.nome(cmd["rh_foresta"]))
		if cmd.get("scambio", "") != "":
			righe.append("Robin Hood si scambia di posto con un Compare a %s" % Mappa.nome(cmd["scambio"]))
		if righe.is_empty():
			righe.append("Nessuno spostamento necessario.")
		_testo("\n".join(righe), 15)
		_aggiungi(W.tasto("Accetta il rischieramento", func(): manda(cmd), true))
		_aggiungi(W.tasto("Decido io gli spostamenti", func(): sel = {"cmd": {"mosse": []}, "mano": true}; _ricostruisci()))
		return
	# a mano: tocca partenza e arrivo
	var origini := []
	var arrivi := []
	if chi == "sh":
		for id in Mappa.SPAZI:
			if g.sc(id) > 0:
				origini.append(id)
			if g.is_sub(id):
				arrivi.append(id)
		_testo("Obbligatori: tutti gli Scagnozzi in Comuni In Rivolta e Foreste vanno in spazi Sottomessi. Gli altri possono tornare a Nottingham.", 14, Tema.INK_DIM)
	else:
		for id in Mappa.SPAZI:
			if int(g.s["sp"][id]["h"]) > 0 or g.rh_in(id):
				origini.append(id)
		arrivi = g.rifugi_rh()
		_testo("Obbligatori: chi è in spazi Sottomessi (anche Nottingham) va in una Foresta o in un Comune con Accampamento.", 14, Tema.INK_DIM)
	if sel.get("da", "") == "":
		_scegli_spazi(origini, [], func(id): sel["da"] = id; _ricostruisci())
		_testo("Tocca lo spazio di partenza.", 15, Tema.WAX)
	else:
		var da: String = sel["da"]
		_testo("Da %s: tocca l'arrivo." % Mappa.nome(da), 15, Tema.WAX)
		_scegli_spazi(arrivi.filter(func(x): return x != da), [da], func(id):
			var n := g.sc(da) if chi == "sh" else int(g.s["sp"][da]["h"])
			for m in cmd["mosse"]:
				if m["da"] == da:
					n -= int(m["n"])
			cmd["mosse"].append({"da": da, "a": id, "n": maxi(0, n), "rh": chi == "rh" and g.rh_in(da) and not cmd["mosse"].any(func(m): return m.get("rh", false))})
			sel["da"] = ""
			_ricostruisci())
	for i in cmd["mosse"].size():
		var m: Dictionary = cmd["mosse"][i]
		var mx := g.sc(m["da"]) if chi == "sh" else int(g.s["sp"][m["da"]]["h"])
		var r := VBoxContainer.new()
		r.add_child(W.contatore("%s → %s" % [Mappa.BREVI[m["da"]], Mappa.BREVI[m["a"]]], int(m["n"]), 0, mx, func(v): m["n"] = v; _ricostruisci()))
		if chi == "rh" and g.rh_in(m["da"]):
			r.add_child(W.interruttore("Con Robin Hood", m.get("rh", false), func(v): m["rh"] = v; _ricostruisci()))
		r.add_child(W.tasto("Togli", func(): cmd["mosse"].remove_at(i); _ricostruisci()))
		_aggiungi(r)
	if chi == "rh":
		if g.s["rh"]["dove"] == "disp":
			var r := W.riga()
			r.add_child(Tema.etichetta("Robin Hood torna a:", 15, Tema.INK))
			for fz in Mappa.FORESTE:
				r.add_child(W.interruttore(Mappa.BREVI[fz], cmd.get("rh_foresta", "") == fz, func(_v): cmd["rh_foresta"] = fz; _ricostruisci()))
			_aggiungi(r)
		if g.rh_sulla_mappa():
			_aggiungi(Tema.etichetta("Scambio segreto di Robin Hood con un Compare a:", 15, Tema.INK))
			var gr := W.griglia(3)
			gr.add_child(W.interruttore("Nessuno", cmd.get("scambio", "") == "", func(_v): cmd["scambio"] = ""; _ricostruisci()))
			for id in Mappa.SPAZI:
				if int(g.s["sp"][id]["h"]) > 0 and not g.rh_in(id):
					gr.add_child(W.interruttore(Mappa.BREVI[id], cmd.get("scambio", "") == id, func(_v): cmd["scambio"] = id; _ricostruisci()))
			_aggiungi(gr)
	_aggiungi(W.tasto("Conferma il rischieramento", func(): manda(cmd), true))
	_aggiungi(W.tasto("Torna alla proposta", func(): sel = {}; _ricostruisci()))

# =============================================================================
# Replay continuo
# =============================================================================

func _replay() -> void:
	if storia.size() < 2:
		_avviso("Non c'è ancora nulla da rivedere.", Tema.TEXT)
		return
	var vero := g.s
	var box := _finestra("")
	_chiudi_finestra()
	_avviso("Replay della partita: tocca Menu per uscire.", Tema.ORO_HI)
	picker = {}
	for st in storia:
		if not schermo.visible:
			break
		g.s = st
		var v: Dictionary = st
		if vista_3d:
			t3d.aggiorna(v, true)
		else:
			t2d.aggiorna(v, true)
		_dati_tile(tile_rh, "rh")
		_dati_tile(tile_sh, "sh")
		var f := int(st["favore"])
		lab_favore.text = ("Giustizia %d" % f) if f > 0 else ("Ordine %d" % (-f))
		if int(st["carta"]) > 0:
			carta_tex.texture = load("res://assets/img/carte/E%02d.webp" % int(st["carta"]))
		await get_tree().create_timer(0.45).timeout
	g.s = vero
	_aggiorna_tutto()

# =============================================================================
# Il Maestro
# =============================================================================

func _maestro_attivo() -> bool:
	return maestro_on and tutorial == null and modo == "locale" and not (umani["rh"] == "ia" and umani["sh"] == "ia")

## Riempie il riquadro del Maestro: titolo, schede [[nome, testo]] e tasti [[testo, callable]].
func _maestro_mostra(titolo: String, schede: Array, tasti: Array = []) -> void:
	for c in maestro_v.get_children():
		c.queue_free()
	if schede.is_empty() and tasti.is_empty():
		maestro_box.visible = false
		carta_tex.size_flags_stretch_ratio = 1.35
		return
	maestro_box.visible = true
	carta_tex.size_flags_stretch_ratio = 0.75
	if schede.size() == 1 and schede[0][0] != titolo:
		titolo += " · " + schede[0][0]
	maestro_v.add_child(Tema.etichetta(titolo, 15, Tema.WAX, "sc"))
	_maestro_scheda = clampi(_maestro_scheda, 0, maxi(0, schede.size() - 1))
	if schede.size() > 1:
		var r := HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 4)
		r.add_theme_constant_override("v_separation", 4)
		for i in schede.size():
			var b := W.interruttore(schede[i][0], i == _maestro_scheda, func(_v): _maestro_scheda = i; _maestro_aggiorna())
			b.add_theme_font_size_override("font_size", 13)
			b.custom_minimum_size = Vector2(0, 30)
			r.add_child(b)
		maestro_v.add_child(r)
	if not schede.is_empty():
		var t: String = schede[_maestro_scheda][1]
		for par in t.split("\n"):
			if par.strip_edges() != "":
				maestro_v.add_child(Tema.paragrafo(par, 14, Tema.INK, 260))
	if not tasti.is_empty():
		var r2 := HFlowContainer.new()
		r2.add_theme_constant_override("h_separation", 4)
		r2.add_theme_constant_override("v_separation", 4)
		for tt in tasti:
			var b2 := W.tasto(tt[0], tt[1])
			b2.add_theme_font_size_override("font_size", 13)
			b2.custom_minimum_size = Vector2(0, 32)
			r2.add_child(b2)
		maestro_v.add_child(r2)

func _maestro_aggiorna() -> void:
	if maestro_box == null:
		return
	if scuola:
		scuola.maestro(self)
		return
	if tutorial:
		tutorial.maestro(self)
		return
	if not _maestro_attivo() or g == null or g.finita():
		_maestro_mostra("", [])
		return
	var at: Dictionary = g.s["attesa"]
	var mio := not at.is_empty() and _lato_umano_locale(at["chi"])
	if int(g.s.get("seq", 0)) != _maestro_seq:
		_maestro_seq = int(g.s.get("seq", 0))
		_maestro_consiglio = {}
	var schede := []
	if not _maestro_consiglio.is_empty():
		schede.append(["Consiglio", "Io farei: %s.\n%s" % [_maestro_consiglio["mossa"], "\n".join(_maestro_consiglio["ragioni"])]])
	if not _maestro_ultimo.is_empty():
		var titoli := {"ottima": "Ottima mossa", "buona": "Buona mossa", "debole": "Si poteva fare meglio"}
		var tx := "\n".join(_maestro_ultimo["testo"])
		if _maestro_ultimo["voto"] == "debole" and not btn_annulla.disabled:
			tx += "\nPuoi ancora annullare la mossa e provare la mia."
		schede.append([titoli.get(_maestro_ultimo["voto"], "La tua mossa"), tx])
	if mio:
		var pm := Maestro.promemoria(g, at["chi"])
		if pm != "":
			schede.append(["Promemoria", pm])
	var tasti := []
	if mio and at["tipo"] not in ["rischiera_sh", "rischiera_rh", "piazzamento"]:
		if _maestro_consiglio.is_empty():
			tasti.append(["Consiglio e perché", func():
				_maestro_consiglio = Maestro.consiglio(ia, g, at["chi"])
				if _maestro_consiglio.is_empty():
					_avviso("Nessun consiglio per questa decisione.", Tema.TEXT_DIM)
				_maestro_scheda = 0
				_maestro_aggiorna()])
		else:
			var cmd: Dictionary = _maestro_consiglio["cmd"]
			tasti.append(["Gioca la mossa consigliata", func(): manda(cmd.duplicate(true))])
	tasti.append(["Commenti: " + ("sì" if commenta_on else "no"), func(): commenta_on = not commenta_on; _maestro_aggiorna()])
	if schede.is_empty():
		schede.append(["Il Maestro", "Chiedimi un consiglio quando vuoi: ti dirò che cosa farei e soprattutto perché. Se lasci attivi i commenti, giudicherò ogni tua mossa confrontandola con la mia."])
	_maestro_mostra("Il Maestro", schede, tasti)

# =============================================================================
# Tutorial
# =============================================================================

func _avvia_tutorial() -> void:
	umani = {"rh": "locale", "sh": "locale"}
	modo = "locale"
	scuola = null
	tutorial = Tutorial.new()
	g = tutorial.prepara()
	_inizia()

# =============================================================================
# TV, telefoni e online
# =============================================================================

func _avvia_tv(u: Dictionary) -> void:
	umani = u.duplicate()
	modo = "tv"
	tutorial = null
	posti = {}
	g = Gioco.new()
	g.nuova()
	rete.avvia()
	lab_rete.text = "Apro la stanza"
	_inizia()
	if not rete.web:
		_avviso("Il gioco con i telefoni funziona nella versione web (browser).", Tema.ERR)

func _entra_online(codice: String) -> void:
	_nome_ospite = rete.chiedi("Il tuo nome:", "Amico")
	modo = "ospite"
	tutorial = null
	scuola = null
	g = Gioco.new()
	g.nuova(1)
	umani = {"rh": "remoto", "sh": "remoto"}
	rete.entra(codice, _nome_ospite)
	lab_rete.text = "Entro in %s" % codice
	menu.visible = false
	schermo.visible = true

func _qr_nel_pannello() -> void:
	if rete.url == "":
		return
	var liberi := []
	for k in ["rh", "sh"]:
		if umani[k] == "telefono" and not posti.values().any(func(p): return p["lato"] == k):
			liberi.append("Robin Hood" if k == "rh" else "lo Sceriffo")
	if liberi.is_empty():
		return
	_aggiungi(W.titoletto("Inquadra per giocare: " + " e ".join(liberi)))
	_aggiungi(_qr_control(rete.url + "&lato=" + ("rh" if liberi[0] == "Robin Hood" else "sh"), 220))
	_testo("Codice stanza: %s" % rete.codice, 18, Tema.WAX)

func _qr_control(testo: String, lato: int) -> Control:
	var bits := rete.qr(testo)
	var c := TextureRect.new()
	c.custom_minimum_size = Vector2(lato, lato)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if bits == "":
		return c
	var n := int(sqrt(bits.length()))
	var img := Image.create(n + 8, n + 8, false, Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for y in n:
		for x in n:
			if bits[y * n + x] == "1":
				img.set_pixel(x + 4, y + 4, Color.BLACK)
	c.texture = ImageTexture.create_from_image(img)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	return c

## Manda lo stato ai telefoni e all'ospite online.
func _pubblica() -> void:
	if modo != "tv" or rete.codice == "":
		return
	var pac := {"n": int(g.s.get("seq", 0)) * 1000 + g.s["log"].size(), "lati": {}, "posti": posti}
	for k in ["rh", "sh"]:
		pac["lati"][k] = g.vista(k) if not g.finita() else g.s
	pac["umani"] = umani
	pac["fiumi"] = Mappa.FIUMI
	pac["aiuto"] = {}
	var at: Dictionary = g.s["attesa"]
	if not at.is_empty() and umani.get(at["chi"], "") in ["telefono", "remoto"]:
		pac["aiuto"][at["chi"]] = _aiuto_telefono(at)
	rete.stato(pac)
	lab_rete.text = "Stanza %s" % rete.codice

## Dati già calcolati per il telefono (che non conosce le regole): spazi validi, adiacenze, proposte.
func _aiuto_telefono(at: Dictionary) -> Dictionary:
	var chi: String = at["chi"]
	var vg := g
	if chi == "sh":
		vg = Gioco.new()
		vg.s = g.vista("sh")
	var a := {"vicini": {}, "vicini_sh": {}}
	for id in Mappa.SPAZI:
		a["vicini"][id] = g.vicini(id, true)
		a["vicini_sh"][id] = g.vicini(id, false)
	match at["tipo"]:
		"carri":
			var l := []
			for c in g.carri_sulla_mappa():
				var cr: Dictionary = g.s["sp"][c["sp"]]["carri"][int(c["i"])]
				l.append({"sp": c["sp"], "i": c["i"], "t": cr["t"] if chi == "sh" or cr["riv"] else "", "verso": Mappa.STRADA[c["sp"]], "sc": g.sc(c["sp"])})
			a["carri"] = l
		"azione":
			var c := g.carta_corrente()
			var lb := "u" if chi == "rh" else "s"
			a["evento_ok"] = g.evento_giocabile(chi)
			a["evento_titolo"] = c.get(lb + "_titolo", "")
			a["evento_testo"] = c.get(lb + "_testo", "")
		"piano":
			a["piani"] = {}
			for pi in at["piani"]:
				a["piani"][pi] = vg.spazi_piano(chi, pi, at)
		"gesta":
			a["gesta"] = {}
			for ge in at["ammesse"]:
				a["gesta"][ge] = vg.spazi_gesta(chi, ge, at)
		"viaggiatore":
			a["viaggiatore"] = Gioco.viaggiatore(int(at["carta"]))
		"rischiera_sh", "rischiera_rh":
			a["proposta"] = ia.decidi(g, chi)
	return a

func _evento_rete(e: Dictionary) -> void:
	match e.get("e", ""):
		"stanza":
			lab_rete.text = "Stanza %s" % e["codice"]
			_aggiorna_tutto()
			_pubblica()
		"entra":
			var uid: String = e["uid"]
			if not posti.has(uid):
				var lato := ""
				var voluto: String = e.get("lato", "")
				if voluto in ["rh", "sh"] and umani.get(voluto, "") in ["telefono", "remoto"] and not posti.values().any(func(p): return p["lato"] == voluto):
					lato = voluto
				for k in ["rh", "sh"]:
					if lato != "":
						break
					if umani.get(k, "") in ["telefono", "remoto"] and not posti.values().any(func(p): return p["lato"] == k):
						lato = k
						break
				if lato == "":
					return
				posti[uid] = {"nome": e.get("nome", ""), "lato": lato}
				_avviso("%s gioca %s." % [e.get("nome", "Un giocatore"), "Robin Hood" if lato == "rh" else "lo Sceriffo"], Tema.OK)
			_aggiorna_tutto()
			_pubblica()
		"azione":
			if modo != "tv":
				return
			var uid: String = e["uid"]
			if not posti.has(uid):
				return
			var d = JSON.parse_string(str(e.get("p", "")))
			if not d is Dictionary:
				return
			var lato: String = posti[uid]["lato"]
			var at: Dictionary = g.s["attesa"]
			if at.is_empty() or at["chi"] != lato:
				return
			var cmd: Dictionary = d.get("cmd", {})
			if d.get("ia", false):
				cmd = ia.decidi(g, lato)
			var err := g.esegui(lato, cmd)
			if err != "":
				_avviso("Mossa dal telefono rifiutata: " + err, Tema.ERR)
				_pubblica()
				return
			_dopo_cambio()
		"dentro":
			lab_rete.text = "Stanza %s" % e["codice"]
		"stato":
			if modo != "ospite":
				return
			var d = JSON.parse_string(str(e["j"]))
			if not d is Dictionary:
				return
			var mio := ""
			for uid in d.get("posti", {}):
				if uid == rete.uid:
					mio = d["posti"][uid]["lato"]
			if mio == "":
				lab_rete.text = "Attendo un posto"
				return
			mio_lato = mio
			_aiuto_remoto = d.get("aiuto", {}).get(mio, {})
			lab_rete.text = "Stanza %s" % rete.codice
			g.s = d["lati"][mio]
			umani = d.get("umani", umani)
			_aggiorna_tutto()
		"salvataggio":
			var j: String = e.get("j", "")
			if j == "":
				_avviso("Nessun salvataggio online trovato.", Tema.ERR)
			else:
				_riprendi(j)
		"errore":
			_avviso("Rete: " + str(e.get("msg", "")), Tema.ERR)
