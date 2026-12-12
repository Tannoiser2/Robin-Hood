extends SceneTree
## Prova dei gesti con le dita sulla mappa:
## la rotazione segue le dita, due dita inclinano la vista 3D, la mappa non salta quando si staccano le dita.

var errori := 0
var invia: Callable

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	invia.call(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	# a piccoli passi, come le dita vere
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		invia.call(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo: niente spostamento)
func gira_due(c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			invia.call(e)

## due dita che salgono insieme di 100 px
func sali_due(c: Vector2) -> void:
	tocca(0, c + Vector2(-120, 100), true)
	tocca(1, c + Vector2(120, 100), true)
	trascina(0, c + Vector2(-120, 100), c + Vector2(-120, 0))
	trascina(1, c + Vector2(120, 100), c + Vector2(120, 0))
	tocca(0, c + Vector2(-120, 0), false)
	tocca(1, c + Vector2(120, 0), false)

## pizzico: le dita si allontanano
func pizzico(c: Vector2) -> void:
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	tocca(0, c + Vector2(-160, 0), false)
	tocca(1, c + Vector2(100, 0), false)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func fine() -> void:
	print("PROVA TOCCO: ", "tutto a posto" if errori == 0 else "%d errori" % errori)
	quit(1 if errori > 0 else 0)

## godot --headless --path . -s tests/prova_tocco.gd
func _initialize() -> void:
	# ---------------------------------------------------------------- 2D
	var m := Tavola2D.new()
	m.size = Vector2(1200, 800)
	root.add_child(m)
	await process_frame
	m.size = Vector2(1200, 800)
	m.zoom = 1.5
	m.centro = Vector2(0.5, 0.5)
	invia = func(e): m._gui_input(e)
	var c := m.size / 2.0
	var z0 := m.zoom
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	controlla(m.zoom > z0 * 1.2, "2D: il pizzico ingrandisce (zoom %.2f -> %.2f)" % [z0, m.zoom])
	tocca(0, c + Vector2(-160, 0), false)
	var c0 := m.centro
	var zz := m.zoom
	trascina(1, c + Vector2(100, 0), c + Vector2(200, 60))
	controlla(m.centro.distance_to(c0) < 0.00001 and is_equal_approx(m.zoom, zz), "2D: staccando un dito la mappa non salta")
	tocca(1, c + Vector2(200, 60), false)
	m.zoom = 3.0
	m.centro = Vector2(0.5, 0.5)
	var p0 := c + Vector2(40, 30)
	var w0 := m.schermo_a_uv(p0)
	tocca(0, p0, true)
	trascina(0, p0, p0 + Vector2(120, -80))
	tocca(0, p0 + Vector2(120, -80), false)
	controlla(m.uv_a_schermo(w0).distance_to(p0 + Vector2(120, -80)) < 1.0, "2D: un dito trascina la mappa")
	m.queue_free()
	# ---------------------------------------------------------------- 3D
	var t3 := Tavola3D.new()
	t3.size = Vector2(1200, 800)
	root.add_child(t3)
	t3.size = Vector2(1200, 800)
	await process_frame
	await process_frame
	prova_3d(t3, "3D")
	fine()

## prova di una vista 3D (Control con SubViewport, variabili yaw/pitch/dist/target)
func prova_3d(bd: Control, nome: String) -> void:
	bd._aggiorna_cam()
	invia = func(e): bd._gui_input(e)
	var c: Vector2 = bd.size / 2.0
	var scala: Vector2 = bd.size / Vector2(bd.vp.size)
	var terra: Vector3 = bd.bersaglio + Vector3(0.6, 0, 0.3) * bd.dist / 4.0
	var s0: Vector2 = bd.cam.unproject_position(terra) * scala
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	tocca(0, a, true)
	tocca(1, b, true)
	gira_due(c, a, b, 20)
	var s1: Vector2 = bd.cam.unproject_position(terra) * scala
	var giro := (s0 - c).angle_to(s1 - c)
	controlla(giro > 0.05, nome + ": la mappa gira nello stesso verso delle dita (%.1f gradi)" % rad_to_deg(giro))
	tocca(0, ruota_intorno(c, a, 20), false)
	var cam_prima: Vector3 = bd.cam.global_transform.origin
	b = ruota_intorno(c, b, 20)
	trascina(1, b, b + Vector2(-90, 120))
	controlla(bd.cam.global_transform.origin.distance_to(cam_prima) < 0.0001, nome + ": staccando un dito la mappa non salta")
	tocca(1, b + Vector2(-90, 120), false)
	var t0: Vector3 = bd.bersaglio
	tocca(0, c, true)
	trascina(0, c, c + Vector2(120, -80))
	tocca(0, c + Vector2(120, -80), false)
	controlla(bd.bersaglio.distance_to(t0) > 0.05, nome + ": un dito sposta la mappa")
	var d0: float = bd.dist
	pizzico(c)
	controlla(bd.dist < d0 * 0.85, nome + ": il pizzico ingrandisce (distanza %.2f -> %.2f)" % [d0, bd.dist])
	var pi0: float = bd.pitch
	sali_due(c)
	controlla(absf(bd.pitch - pi0) > 0.1 and bd.pitch < pi0, nome + ": due dita che salgono insieme inclinano la vista (pitch %.2f -> %.2f)" % [pi0, bd.pitch])

## prova di una vista 2D con zoom/rot/pan e to_map/to_screen
func prova_2d(m: Control, nome: String, ruota := true) -> void:
	invia = func(e): m._gui_input(e)
	var c: Vector2 = m.size / 2.0
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	if ruota:
		var punto: Vector2 = m.to_map(a)
		tocca(0, a, true)
		tocca(1, b, true)
		var a2 := ruota_intorno(c, a, 20)
		trascina(0, a, a2)
		var dove: Vector2 = m.to_screen(punto)
		controlla(dove.distance_to(a2) < 25.0, nome + ": il punto sotto il dito segue la rotazione delle dita (scarto %.1f px)" % dove.distance_to(a2))
		tocca(0, a2, false)
	else:
		tocca(0, a, true)
		tocca(1, b, true)
		trascina(0, a, a + Vector2(-40, 0))
		tocca(0, a + Vector2(-40, 0), false)
	var prima := [m.pan, m.zoom, m.get("rot")]
	trascina(1, b, b + Vector2(100, 60))
	controlla(m.pan.distance_to(prima[0]) < 0.01 and is_equal_approx(m.zoom, prima[1]) and m.get("rot") == prima[2], nome + ": staccando un dito la mappa non salta")
	tocca(1, b + Vector2(100, 60), false)
	var p0 := c + Vector2(40, 30)
	var w0: Vector2 = m.to_map(p0)
	tocca(0, p0, true)
	trascina(0, p0, p0 + Vector2(120, -80))
	tocca(0, p0 + Vector2(120, -80), false)
	controlla(m.to_screen(w0).distance_to(p0 + Vector2(120, -80)) < 3.0, nome + ": un dito trascina la mappa")
	var z0: float = m.zoom
	pizzico(c)
	controlla(m.zoom > z0 * 1.2, nome + ": il pizzico ingrandisce")
