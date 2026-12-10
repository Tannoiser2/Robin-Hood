class_name Tavola3D
extends SubViewportContainer
## Tabellone in 3D sul tavolo, con i pezzi in legno: cilindri ottagonali verdi (Allegri Compari),
## cunei d'argento (Scagnozzi), dischi (Accampamenti e Carri), cilindri del Favore e dell'Iniziativa.
## Camera: un dito/sinistro trascina, due dita pizzicano (zoom) e ruotano, trascinando in due dita
## in verticale si inclina; mouse: rotella zoom, destro ruota, centrale inclina.
## Le pedine NON seguono la camera: stanno ferme sul tavolo.

signal spazio_toccato(id: String)

const L := 1.0
const P := 5100.0 / 6600.0
const D := L / P          ## profondità del tabellone
const Y0 := 0.012         ## piano del tabellone

var vp: SubViewport
var cam: Camera3D
var mondo: Node3D
var pezzi: Node3D
var anelli: Node3D
var bersaglio := Vector3(0, 0, 0.07)
var dist := 2.05
var yaw := 0.0
var pitch := 1.05
var evidenzia: Array = []
var scelti: Array = []
var _mat := {}
var _mesh := {}
var _tocchi := {}
var _d0 := 0.0
var _a0 := 0.0
var _dist0 := 1.0
var _yaw0 := 0.0
var _m0 := Vector2.ZERO
var _pitch0 := 0.0
var _trascina := 0
var _premuto := Vector2.ZERO
var _mosso := false
var _tempo := 0.0
var _lampi: Array = []

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_2X
	vp.own_world_3d = true
	vp.handle_input_locally = false
	add_child(vp)
	mondo = Node3D.new()
	vp.add_child(mondo)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("0b120c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfc3a6")
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 2.2
	e.tonemap_exposure = 0.88
	env.environment = e
	mondo.add_child(env)
	var sole := DirectionalLight3D.new()
	sole.light_energy = 0.42
	sole.light_color = Color("fff1d8")
	sole.rotation_degrees = Vector3(-58, -30, 0)
	sole.shadow_enabled = true
	sole.shadow_opacity = 0.55
	mondo.add_child(sole)
	var riemp := DirectionalLight3D.new()
	riemp.light_energy = 0.12
	riemp.rotation_degrees = Vector3(-35, 150, 0)
	mondo.add_child(riemp)
	cam = Camera3D.new()
	cam.fov = 40
	cam.near = 0.02
	cam.far = 20
	mondo.add_child(cam)
	_costruisci_tavolo()
	pezzi = Node3D.new()
	mondo.add_child(pezzi)
	anelli = Node3D.new()
	mondo.add_child(anelli)
	_prepara_mesh()
	_aggiorna_cam()

func _costruisci_tavolo() -> void:
	var tavolo := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(5, 5)
	tavolo.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("3b2817")
	mt.roughness = 0.9
	tavolo.material_override = mt
	tavolo.position.y = -0.02
	mondo.add_child(tavolo)
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(L + 0.02, 0.03, D + 0.02)
	base.mesh = bm
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color("2a2318")
	mb.roughness = 0.85
	base.material_override = mb
	base.position.y = -0.004
	mondo.add_child(base)
	var top := MeshInstance3D.new()
	var tm := PlaneMesh.new()
	tm.size = Vector2(L, D)
	top.mesh = tm
	var mtop := StandardMaterial3D.new()
	mtop.albedo_texture = load("res://assets/img/tabellone.webp")
	mtop.roughness = 1.0
	mtop.metallic_specular = 0.08
	mtop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	top.material_override = mtop
	top.position.y = Y0
	mondo.add_child(top)

func _mat_colore(c: Color, rough := 0.75, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.25
	return m

func _mat_tex(nome: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/img/pedine/%s.png" % nome)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 0.9
	m.metallic_specular = 0.1
	return m

func _prepara_mesh() -> void:
	var otto := CylinderMesh.new()
	otto.radial_segments = 8
	otto.top_radius = 0.0105
	otto.bottom_radius = 0.0105
	otto.height = 0.022
	_mesh["mm"] = otto
	var cuneo := PrismMesh.new()
	cuneo.size = Vector3(0.019, 0.024, 0.012)
	_mesh["sc"] = cuneo
	var disco := CylinderMesh.new()
	disco.radial_segments = 28
	disco.top_radius = 0.0125
	disco.bottom_radius = 0.0125
	disco.height = 0.006
	_mesh["disco"] = disco
	var gettone := CylinderMesh.new()
	gettone.radial_segments = 28
	gettone.top_radius = 0.012
	gettone.bottom_radius = 0.012
	gettone.height = 0.004
	_mesh["gettone"] = gettone
	var cil := CylinderMesh.new()
	cil.radial_segments = 24
	cil.top_radius = 0.012
	cil.bottom_radius = 0.012
	cil.height = 0.024
	_mesh["cil"] = cil
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.orientation = PlaneMesh.FACE_Y
	_mesh["quad"] = q
	var tor := TorusMesh.new()
	tor.inner_radius = 0.045
	tor.outer_radius = 0.052
	tor.rings = 32
	_mesh["anello"] = tor
	var tor2 := TorusMesh.new()
	tor2.inner_radius = 0.007
	tor2.outer_radius = 0.0095
	_mesh["anello_rh"] = tor2
	_mat["verde"] = _mat_colore(Color("2f6a2b"), 0.7)
	_mat["argento"] = _mat_colore(Color("a9b1b5"), 0.35, 0.55)
	_mat["rosso"] = _mat_colore(Color("9a2b22"), 0.6)
	_mat["legno_chiaro"] = _mat_colore(Color("b9a27a"), 0.8)
	_mat["oro"] = _mat_colore(Color("e0b24a"), 0.3, 0.6)
	var ma := StandardMaterial3D.new()
	ma.albedo_color = Color(0.95, 0.78, 0.3, 0.85)
	ma.emission_enabled = true
	ma.emission = Color(0.9, 0.7, 0.2)
	ma.emission_energy_multiplier = 0.6
	ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat["anello"] = ma
	for k in ["compare", "robin", "accampamento_foresta", "carro_retro", "carro_tallage", "carro_tributi",
			"carro_trappola", "sottomesso", "rivolta", "favore", "sceriffo", "arco", "ponte", "ispezione"]:
		_mat[k] = _mat_tex(k)

func a_mondo(uv: Vector2) -> Vector3:
	return Vector3((uv.x - 0.5) * L, Y0, (uv.y - 0.5) * D)

func _pezzo(mesh: String, mat: String, pos: Vector3, scala := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _mesh[mesh]
	m.material_override = _mat[mat]
	m.position = Vector3(pos.x, Y0 + (pos.y - Y0) * 1.25, pos.z)
	m.scale = Vector3.ONE * scala * 1.25
	pezzi.add_child(m)
	return m

func _faccia(tex: String, pos: Vector3, lato: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _mesh["quad"]
	m.material_override = _mat[tex]
	m.position = Vector3(pos.x, Y0 + (pos.y - Y0) * 1.25 + 0.0004, pos.z)
	m.scale = Vector3(lato, 1, lato) * Vector3(1.25, 1, 1.25)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pezzi.add_child(m)

func aggiorna(v: Dictionary, mostra_rh: bool) -> void:
	if pezzi == null:
		return
	for c in pezzi.get_children():
		c.queue_free()
	for e in Disposizione.calcola(v, mostra_rh):
		var p := a_mondo(e["uv"])
		match e["k"]:
			"mm_h", "rh_h":
				_pezzo("mm", "verde", p + Vector3(0, 0.011, 0))
				if e["k"] == "rh_h":
					_pezzo("anello_rh", "oro", p + Vector3(0, 0.0225, 0))
			"mm_r":
				# coricato con il simbolo in su: più basso, faccia visibile
				_pezzo("mm", "verde", p + Vector3(0, 0.011, 0))
				_faccia("compare", p + Vector3(0, 0.0225, 0), 0.02)
			"rh_r":
				_pezzo("mm", "verde", p + Vector3(0, 0.011, 0))
				_faccia("robin", p + Vector3(0, 0.0225, 0), 0.021)
			"sc":
				var m := _pezzo("sc", "argento", p + Vector3(0, 0.012, 0))
				m.rotation.y = 0.0
			"acc":
				_pezzo("disco", "verde", p + Vector3(0, 0.003, 0))
			"acc_f":
				_pezzo("disco", "verde", p + Vector3(0, 0.003, 0))
				_faccia("accampamento_foresta", p + Vector3(0, 0.0062, 0), 0.024)
			"carro":
				var k := "carro_retro"
				if e["riv"]:
					k = {"tal": "carro_tallage", "tri": "carro_tributi", "tra": "carro_trappola"}[e["t"]]
				_pezzo("gettone", "legno_chiaro", p + Vector3(0, 0.002, 0))
				_faccia(k, p + Vector3(0, 0.0042, 0), 0.025)
			"stato":
				if e["st"] != "pas":
					_faccia("sottomesso" if e["st"] == "sub" else "rivolta", p + Vector3(0, 0.0015, 0), 0.048)
			"favore":
				_pezzo("cil", "rosso", p + Vector3(0, 0.012, 0), 1.2)
				_faccia("favore", p + Vector3(0, 0.0266, 0), 0.026)
			"cil_rh":
				_pezzo("cil", "verde", p + Vector3(0, 0.012, 0), 1.2)
				_faccia("arco", p + Vector3(0, 0.0266, 0), 0.026)
			"cil_sh":
				_pezzo("cil", "argento", p + Vector3(0, 0.012, 0), 1.2)
				_faccia("sceriffo", p + Vector3(0, 0.0266, 0), 0.026)
			"prigione_mm":
				_pezzo("mm", "verde", p + Vector3(0, 0.011, 0))
				_faccia("compare", p + Vector3(0, 0.0225, 0), 0.02)
			"prigione_rh":
				_pezzo("mm", "verde", p + Vector3(0, 0.011, 0))
				_faccia("robin", p + Vector3(0, 0.0225, 0), 0.021)
			"usato":
				var k: String = {"tal": "carro_tallage", "tri": "carro_tributi", "tra": "carro_trappola"}[e["t"]]
				_pezzo("gettone", "legno_chiaro", p + Vector3(0, 0.002, 0))
				_faccia(k, p + Vector3(0, 0.0042, 0), 0.025)
			"ponte":
				_faccia("ponte", p + Vector3(0, 0.002, 0), 0.04)
			"ri":
				_faccia("ispezione", p + Vector3(0, 0.002, 0), 0.04)
	_aggiorna_anelli()

func _aggiorna_anelli() -> void:
	for c in anelli.get_children():
		c.queue_free()
	for id in evidenzia + scelti:
		var m := MeshInstance3D.new()
		m.mesh = _mesh["anello"]
		m.material_override = _mat["anello"]
		m.position = a_mondo(Mappa.POS[id]["c"]) + Vector3(0, 0.003, 0)
		m.scale = Vector3(1, 0.3, 1) * (1.0 if id in evidenzia and not id in scelti else 1.15)
		m.set_meta("scelto", id in scelti)
		anelli.add_child(m)

func imposta_scelte(ev: Array, sc: Array) -> void:
	evidenzia = ev
	scelti = sc
	if anelli:
		_aggiorna_anelli()

func lampo(sp: String, colore: Color) -> void:
	if not Mappa.POS.has(sp) or anelli == null:
		return
	var m := MeshInstance3D.new()
	m.mesh = _mesh["anello"]
	var mt := StandardMaterial3D.new()
	mt.albedo_color = colore
	mt.emission_enabled = true
	mt.emission = colore
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mt
	m.position = a_mondo(Mappa.POS[sp]["c"]) + Vector3(0, 0.01, 0)
	mondo.add_child(m)
	_lampi.append({"n": m, "t": 1.4})

func _process(d: float) -> void:
	_tempo += d
	for c in anelli.get_children():
		if not c.get_meta("scelto", false):
			c.position.y = Y0 + 0.004 + 0.003 * sin(_tempo * 4.0)
	for l in _lampi:
		l["t"] -= d
		var n: MeshInstance3D = l["n"]
		var s: float = 1.0 + (1.4 - l["t"]) * 0.6
		n.scale = Vector3(s, 0.3, s)
		if l["t"] <= 0:
			n.queue_free()
	_lampi = _lampi.filter(func(l): return l["t"] > 0)

func _aggiorna_cam() -> void:
	pitch = clampf(pitch, 0.35, 1.45)
	dist = clampf(dist, 0.25, 2.6)
	bersaglio.x = clampf(bersaglio.x, -0.5, 0.5)
	bersaglio.z = clampf(bersaglio.z, -0.65, 0.65)
	var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * dist
	cam.position = bersaglio + off
	cam.look_at(bersaglio, Vector3.UP)

func vista_iniziale() -> void:
	bersaglio = Vector3(0, 0, 0.07)
	dist = 2.05
	yaw = 0.0
	pitch = 1.05
	_aggiorna_cam()

func _sposta(rel: Vector2) -> void:
	var k := dist * 0.0016
	var destra := Vector3(cos(yaw), 0, -sin(yaw))
	var avanti := Vector3(-sin(yaw), 0, -cos(yaw))
	bersaglio -= destra * rel.x * k
	bersaglio += avanti * rel.y * k
	_aggiorna_cam()

func _uv_da_schermo(p: Vector2) -> Vector2:
	var sc := Vector2(vp.size) / size
	var q := p * sc
	var o := cam.project_ray_origin(q)
	var dir := cam.project_ray_normal(q)
	if absf(dir.y) < 0.0001:
		return Vector2(-1, -1)
	var t := (Y0 - o.y) / dir.y
	var w := o + dir * t
	return Vector2(w.x / L + 0.5, w.z / D + 0.5)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_tocchi[e.index] = e.position
			if _tocchi.size() == 1:
				_premuto = e.position
				_mosso = false
		else:
			_tocchi.erase(e.index)
		if _tocchi.size() == 2:
			var p: Array = _tocchi.values()
			_d0 = p[0].distance_to(p[1])
			_a0 = (p[1] - p[0]).angle()
			_dist0 = dist
			_yaw0 = yaw
			_m0 = (p[0] + p[1]) / 2.0
			_pitch0 = pitch
		accept_event()
		return
	if e is InputEventScreenDrag:
		var prima: Vector2 = _tocchi.get(e.index, e.position)
		_tocchi[e.index] = e.position
		if _tocchi.size() >= 2:
			_mosso = true
			var p: Array = _tocchi.values()
			var dd: float = p[0].distance_to(p[1])
			if _d0 > 10:
				dist = _dist0 * _d0 / maxf(dd, 1.0)
			yaw = _yaw0 - ((p[1] - p[0]).angle() - _a0)
			var mid: Vector2 = (p[0] + p[1]) / 2.0
			pitch = _pitch0 + (mid.y - _m0.y) * 0.004
			_aggiorna_cam()
		accept_event()
		return
	if e is InputEventMagnifyGesture:
		dist /= e.factor
		_aggiorna_cam()
		accept_event()
		return
	if e is InputEventPanGesture:
		yaw += e.delta.x * 0.03
		pitch += e.delta.y * 0.02
		_aggiorna_cam()
		accept_event()
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			dist *= 0.9
			_aggiorna_cam()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			dist *= 1.1
			_aggiorna_cam()
		elif e.pressed:
			_trascina = e.button_index
			_premuto = e.position
			_mosso = false
		else:
			if _trascina == MOUSE_BUTTON_LEFT and not _mosso and _tocchi.size() <= 1:
				var id := Disposizione.spazio_in(_uv_da_schermo(e.position))
				if id != "":
					spazio_toccato.emit(id)
			_trascina = 0
		accept_event()
	elif e is InputEventMouseMotion and _trascina != 0 and _tocchi.size() <= 1:
		if e.position.distance_to(_premuto) > 6:
			_mosso = true
		if not _mosso:
			return
		match _trascina:
			MOUSE_BUTTON_LEFT:
				_sposta(e.relative)
			MOUSE_BUTTON_RIGHT:
				yaw -= e.relative.x * 0.008
				pitch += e.relative.y * 0.006
				_aggiorna_cam()
			MOUSE_BUTTON_MIDDLE:
				pitch += e.relative.y * 0.006
				_aggiorna_cam()
