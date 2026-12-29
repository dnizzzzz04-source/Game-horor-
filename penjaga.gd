extends Node3D
# Penjaga Rumah: patroli -> curiga -> chase -> reset

signal tertangkap
enum {PATROLI, CURIGA, CHASE, RESET}

const MOVE_SPEED = 1.2
const CHASE_SPEED = 3.0
const HEAR_RADIUS = 6.0
const SEE_RADIUS = 7.0
const SEE_ANGLE = 70.0
const SUSPICION_TIME = 6.0

var game
var waypoints = []
var state = PATROLI
var target = Vector3.ZERO
var jalur = PackedVector2Array()
var sel_tujuan = Vector2i(999, 999)
var indeks = 0
var timer = 0.0
var timer_sembunyi = 0.0
var timer_hilang = 0.0
var sejak_lihat = 99.0
var sembunyi_lalu = false
var ketahuan = false
var aktif = true
var laju = 1.0
var indra = 1.0

func mulai():
	indeks = 0
	position = waypoints[0]
	sejak_lihat = 99.0
	sembunyi_lalu = false
	ketahuan = false
	aktif = true
	ganti(PATROLI)

func ganti(baru):
	state = baru
	timer = 0.0
	timer_sembunyi = 0.0
	timer_hilang = 0.0
	sel_tujuan = Vector2i(999, 999)
	jalur = PackedVector2Array()
	if state == PATROLI or state == RESET:
		tuju(waypoints[indeks])
	elif state == CURIGA:
		tuju(target)

func dengar(pos, pengali):
	if not aktif or position.distance_to(pos) > HEAR_RADIUS * pengali * indra:
		return
	if state == CHASE:
		if sejak_lihat > 0.5:
			target = pos
		return
	target = pos
	ganti(CURIGA)

func bisa_lihat():
	var mata = global_position + Vector3.UP * 2.0
	var arah = game.kamera.global_position - mata
	if arah.length() > SEE_RADIUS * indra:
		return false
	var datar = Vector3(arah.x, 0, arah.z).normalized()
	if arah.length() > 1.2 and (-global_basis.z).angle_to(datar) > deg_to_rad(SEE_ANGLE / 2):
		return false
	var q = PhysicsRayQueryParameters3D.create(mata, game.kamera.global_position, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func tuju(pos):
	var sel = game.sel_bebas(pos)
	if sel == sel_tujuan:
		return
	sel_tujuan = sel
	jalur = game.grid.get_point_path(game.sel_bebas(position), sel)
	if jalur.size() > 1:
		jalur.remove_at(0)

func gerak(delta, laju):
	if jalur.is_empty():
		return
	var t = Vector3(jalur[0].x, 0, jalur[0].y)
	var d = t - position
	if d.length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)
	position = position.move_toward(t, laju * delta)
	if position.distance_to(t) < 0.05:
		jalur.remove_at(0)

func _physics_process(delta):
	if not aktif or game.di_menu:
		return
	sejak_lihat += delta
	var sembunyi = game.sembunyi
	if sembunyi and not sembunyi_lalu:
		ketahuan = sejak_lihat < 0.3
		timer_sembunyi = 0.0
	if not sembunyi:
		ketahuan = false
	sembunyi_lalu = sembunyi
	var terlihat = ketahuan if sembunyi else bisa_lihat()

	if terlihat:
		target = game.pemain.position
		if not sembunyi:
			sejak_lihat = 0.0
		if state != CHASE:
			ganti(CHASE)
		timer_hilang = 0.0
		timer_sembunyi = 0.0
	elif sembunyi and (state == CHASE or state == CURIGA):
		timer_sembunyi += delta
		if timer_sembunyi >= 5.0:
			ganti(RESET)

	if state == CHASE:
		tuju(target)
		var d = game.pemain.position - position
		d.y = 0
		if terlihat and d.length() <= (1.9 if sembunyi else 1.3):
			aktif = false
			tertangkap.emit()
		elif not terlihat and not sembunyi:
			timer_hilang += delta
			if timer_hilang >= 3.0:
				ganti(CURIGA)
	elif state == CURIGA:
		if jalur.is_empty():
			rotation.y += sin(Time.get_ticks_msec() / 400.0) * delta * 2.0
		timer += delta
		if timer >= SUSPICION_TIME:
			ganti(RESET)
	elif state == RESET and jalur.is_empty():
		ganti(PATROLI)
	elif state == PATROLI and jalur.is_empty():
		timer += delta
		if timer >= 2.0:
			indeks = (indeks + 1) % waypoints.size()
			ganti(PATROLI)

	gerak(delta, (CHASE_SPEED if state == CHASE else MOVE_SPEED) * laju)
