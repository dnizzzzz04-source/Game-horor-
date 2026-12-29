extends Node3D
# Prototipe greybox: ambil kunci di dapur, kembali ke titik awal

const AWAL = Vector3(0, 0, 9)
const DALAM = Vector3(-8.5, 0, 5)
const DEPAN = Vector3(-7.1, 0, 5)
const LILIN = Vector3(0, 0, 3)

var grid = AStarGrid2D.new()
var pemain
var kamera
var kunci
var penjaga
var label
var tombol
var sembunyi = false
var punya_kunci = false
var akhir = ""
var alert = 0
var jari_gerak = -1
var awal_gerak = Vector2.ZERO
var arah = Vector2.ZERO
var yaw = 0.0
var pitch = 0.0
var jeda_langkah = 0.0
var jeda_langgar = 0.0
var serat
var api
var waktu = 0.0
var senter
var tombol_lari
var tombol_senter
var alas
var tuas
var jari_lari = -1

func kotak(pos, ukuran, warna, padat = true):
	var badan = StaticBody3D.new()
	badan.position = pos
	var m = MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = ukuran
	var bahan = StandardMaterial3D.new()
	bahan.albedo_color = warna * 1.35
	bahan.albedo_texture = serat
	bahan.uv1_triplanar = true
	bahan.uv1_scale = Vector3(1.5, 0.12, 1.5)
	m.material_override = bahan
	badan.add_child(m)
	if padat:
		var c = CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = ukuran
		badan.add_child(c)
		# Tandai sel grid yang tertutup (lantai dilewati)
		if pos.y > 0:
			for x in range(-20, 21):
				for z in range(-24, 25):
					if abs(x * 0.5 - pos.x) < ukuran.x / 2 + 0.35 and abs(z * 0.5 - pos.z) < ukuran.z / 2 + 0.35:
						grid.set_point_solid(Vector2i(x, z))
	add_child(badan)
	return badan

func bentuk(induk, mesh, pos, warna, pijar = false):
	var m = MeshInstance3D.new()
	m.mesh = mesh
	m.position = pos
	var bahan = StandardMaterial3D.new()
	bahan.albedo_color = warna
	if pijar:
		bahan.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = bahan
	induk.add_child(m)
	return m

func silinder(induk, pos, atas, bawah, tinggi, warna):
	var c = CylinderMesh.new()
	c.top_radius = atas
	c.bottom_radius = bawah
	c.height = tinggi
	c.radial_segments = 10
	return bentuk(induk, c, pos, warna)

func bola(induk, pos, r, warna, pijar = false):
	var b = SphereMesh.new()
	b.radius = r
	b.height = r * 2
	b.radial_segments = 10
	b.rings = 6
	return bentuk(induk, b, pos, warna, pijar)

func lampu(pos, warna, tenaga, jarak):
	var l = OmniLight3D.new()
	l.position = pos
	l.light_color = warna
	l.light_energy = tenaga
	l.omni_range = jarak
	add_child(l)

func hias(jati, kuning):
	# Plafon dan balok
	kotak(Vector3(0, 3.9, 0), Vector3(20, 0.1, 24), jati, false)
	for z in [-10, -6, -2, 2, 6, 10]:
		kotak(Vector3(0, 3.7, z), Vector3(20, 0.2, 0.25), jati, false)
	# Empat soko guru dengan umpak batu
	for x in [-3.5, 3.5]:
		for z in [1, 7]:
			kotak(Vector3(x, 1.9, z), Vector3(0.35, 3.8, 0.35), jati)
			kotak(Vector3(x, 0.15, z), Vector3(0.6, 0.3, 0.6), Color(0.25, 0.23, 0.2), false)
	# Kursi panjang ruang tamu
	kotak(Vector3(9.1, 0.4, 5), Vector3(0.8, 0.15, 2.6), jati)
	kotak(Vector3(9.55, 0.9, 5), Vector3(0.1, 0.9, 2.6), jati, false)
	# Meja dapur dan anglo
	kotak(Vector3(7, 0.35, -8.5), Vector3(1.4, 0.7, 0.8), jati)
	kotak(Vector3(-8.5, 0.4, -10.5), Vector3(1.2, 0.8, 1), Color(0.3, 0.14, 0.08))
	bola(self, Vector3(-8.5, 0.82, -10.5), 0.14, Color(1, 0.4, 0.1), true)
	lampu(Vector3(-8.5, 1.3, -10.3), Color(1, 0.45, 0.15), 1.4, 7.0)
	# Jendela sinar bulan berkisi
	kotak(Vector3(0, 1.9, -11.83), Vector3(2.2, 1.5, 0.02), Color(0.16, 0.22, 0.3), false)
	for i in range(-4, 5):
		kotak(Vector3(i * 0.24, 1.9, -11.8), Vector3(0.05, 1.5, 0.04), jati, false)
	lampu(Vector3(0, 2, -10.5), Color(0.35, 0.45, 0.65), 1.0, 9.0)
	# Nyala lilin
	bola(self, LILIN + Vector3(0, 1.27, 0), 0.05, kuning, true)

func sel_bebas(pos):
	var s = Vector2i(clampi(roundi(pos.x * 2), -20, 20), clampi(roundi(pos.z * 2), -24, 24))
	for r in range(0, 5):
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var c = s + Vector2i(x, z)
				if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
					return c
	return s

func _ready():
	grid.region = Rect2i(-20, -24, 41, 49)
	grid.cell_size = Vector2(0.5, 0.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()

	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.4, 0.3)
	env.environment.ambient_light_energy = 0.7
	env.environment.fog_enabled = true
	env.environment.fog_light_color = Color(0.03, 0.02, 0.015)
	env.environment.fog_density = 0.06
	add_child(env)
	var derau = FastNoiseLite.new()
	derau.frequency = 0.03
	var ramp = Gradient.new()
	ramp.set_color(0, Color(0.45, 0.45, 0.45))
	ramp.set_color(1, Color.WHITE)
	serat = NoiseTexture2D.new()
	serat.noise = derau
	serat.seamless = true
	serat.color_ramp = ramp

	var jati = Color(0.17, 0.11, 0.07)
	var kuning = Color(0.85, 0.64, 0.25)
	kotak(Vector3(0, -0.5, 0), Vector3(20, 1, 24), Color(0.35, 0.23, 0.13))
	for s in [-1, 1]:
		kotak(Vector3(10 * s, 1.9, 0), Vector3(0.3, 3.8, 24), jati)
		kotak(Vector3(0, 1.9, 12 * s), Vector3(20, 3.8, 0.3), jati)
		kotak(Vector3(6 * s, 1.9, -2), Vector3(8, 3.8, 0.3), jati)
	# Lemari dengan celah intip
	for s in [-1, 1]:
		kotak(DALAM + Vector3(0, 1.1, 0.7 * s), Vector3(1.4, 2.2, 0.1), jati)
		kotak(DALAM + Vector3(0.7, 1.1, 0.4 * s), Vector3(0.1, 2.2, 0.6), jati)
	kotak(DALAM + Vector3(-0.7, 1.1, 0), Vector3(0.1, 2.2, 1.4), jati)
	kotak(LILIN + Vector3(0, 0.4, 0), Vector3(1, 0.8, 1), jati)
	kotak(LILIN + Vector3(0, 1, 0), Vector3(0.1, 0.4, 0.1), kuning, false)
	kunci = kotak(Vector3(6.8, 0.8, -8.5), Vector3(0.3, 0.3, 0.3), Color.YELLOW, false)
	api = OmniLight3D.new()
	api.position = LILIN + Vector3(0, 2, 0)
	api.light_color = kuning
	api.light_energy = 2.0
	api.omni_range = 15.0
	add_child(api)
	hias(jati, kuning)

	pemain = CharacterBody3D.new()
	pemain.collision_layer = 2
	pemain.collision_mask = 1
	var c = CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.3
	c.shape.height = 1.8
	c.position.y = 0.9
	pemain.add_child(c)
	kamera = Camera3D.new()
	kamera.position.y = 1.6
	pemain.add_child(kamera)
	senter = SpotLight3D.new()
	senter.position = Vector3(0.2, -0.2, 0)
	senter.spot_range = 18.0
	senter.spot_angle = 30.0
	senter.light_energy = 4.0
	senter.light_color = Color(1, 0.94, 0.8)
	kamera.add_child(senter)
	add_child(pemain)

	penjaga = preload("res://penjaga.gd").new()
	penjaga.game = self
	penjaga.waypoints = [Vector3(5, 0, -8.5), Vector3(-5, 0, -7), Vector3(5, 0, 4), Vector3(-5, 0, 8)]
	var kain = Color(0.09, 0.055, 0.03)
	var hitam = Color(0.02, 0.015, 0.01)
	silinder(penjaga, Vector3(0, 0.6, 0), 0.2, 0.3, 1.2, kain)
	silinder(penjaga, Vector3(0, 1.55, 0), 0.3, 0.2, 0.75, hitam)
	for x in [-0.36, 0.36]:
		silinder(penjaga, Vector3(x, 1.3, 0), 0.07, 0.05, 1.1, hitam)
	bola(penjaga, Vector3(0, 2.1, 0), 0.17, Color(0.16, 0.13, 0.1))
	silinder(penjaga, Vector3(0, 2.25, 0), 0.13, 0.19, 0.14, kain)
	bola(penjaga, Vector3(0, 2.2, 0.17), 0.08, kain)
	penjaga.tertangkap.connect(func(): akhir = "TERTANGKAP")
	add_child(penjaga)

	var ui = CanvasLayer.new()
	add_child(ui)
	label = Label.new()
	label.position = Vector2(60, 30)
	label.add_theme_font_size_override("font_size", 30)
	ui.add_child(label)
	tombol = Button.new()
	tombol.size = Vector2(300, 120)
	tombol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tombol.add_theme_font_size_override("font_size", 32)
	ui.add_child(tombol)
	tombol_lari = buat_tombol(ui, "Lari", Vector2(180, 130))
	tombol_senter = buat_tombol(ui, "Senter", Vector2(180, 130))
	alas = bulatan(ui, 220, 0.15)
	tuas = bulatan(ui, 90, 0.45)
	ulang()

func buat_tombol(induk, teks, ukuran):
	var b = Button.new()
	b.text = teks
	b.size = ukuran
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_font_size_override("font_size", 32)
	induk.add_child(b)
	return b

func bulatan(induk, d, alfa):
	var p = Panel.new()
	p.size = Vector2(d, d)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gaya = StyleBoxFlat.new()
	gaya.bg_color = Color(1, 0.9, 0.7, alfa)
	gaya.set_corner_radius_all(d / 2)
	p.add_theme_stylebox_override("panel", gaya)
	induk.add_child(p)
	return p

func ulang():
	akhir = ""
	alert = 0
	sembunyi = false
	punya_kunci = false
	yaw = 0.0
	pitch = 0.0
	jari_gerak = -1
	jari_lari = -1
	arah = Vector2.ZERO
	senter.visible = false
	kunci.visible = true
	pemain.position = AWAL
	penjaga.mulai()

func dekat(t, jarak):
	return Vector2(pemain.position.x - t.x, pemain.position.z - t.z).length() < jarak

func aksi_tersedia():
	if akhir != "":
		return "Ulangi"
	if sembunyi:
		return "Keluar"
	if dekat(DEPAN, 1.5):
		return "Sembunyi"
	if not punya_kunci and dekat(kunci.position, 1.6):
		return "Ambil kunci"
	if punya_kunci and dekat(AWAL, 1.5):
		return "Buka pintu"
	return ""

func lakukan(aksi):
	match aksi:
		"Ulangi":
			ulang()
		"Keluar":
			sembunyi = false
			pemain.position = DEPAN
			yaw = -PI / 2
		"Sembunyi":
			sembunyi = true
			pemain.position = DALAM
			yaw = -PI / 2
			pitch = 0.0
		"Ambil kunci":
			punya_kunci = true
			kunci.visible = false
		"Buka pintu":
			akhir = "SELAMAT"
			penjaga.aktif = false

# Sentuh (multi-jari) dan gamepad
func _input(e):
	var layar = get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if e.pressed:
			if tombol.visible and tombol.get_global_rect().has_point(e.position):
				lakukan(tombol.text)
			elif tombol_senter.get_global_rect().has_point(e.position):
				senter.visible = not senter.visible
			elif tombol_lari.get_global_rect().has_point(e.position):
				jari_lari = e.index
			elif e.position.x < layar.x / 2:
				jari_gerak = e.index
				awal_gerak = e.position
		elif e.index == jari_gerak:
			jari_gerak = -1
			arah = Vector2.ZERO
		elif e.index == jari_lari:
			jari_lari = -1
	elif e is InputEventScreenDrag:
		if e.index == jari_gerak:
			arah = ((e.position - awal_gerak) / 100.0).limit_length(1.0)
		elif e.index != jari_lari and e.position.x >= layar.x / 2:
			yaw -= e.relative.x * 0.005
			pitch = clampf(pitch - e.relative.y * 0.004, -1.0, 1.0)
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_A and tombol.visible:
			lakukan(tombol.text)
		elif e.button_index == JOY_BUTTON_Y:
			senter.visible = not senter.visible

func _physics_process(delta):
	waktu += delta
	api.light_energy = 1.8 + sin(waktu * 11.0) * 0.12 + sin(waktu * 27.0) * 0.08
	var layar = get_viewport().get_visible_rect().size
	pemain.rotation.y = yaw
	kamera.rotation.x = pitch
	var stik = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var gerakan = stik if stik.length() > 0.2 else arah
	var lihat = Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if lihat.length() > 0.2:
		yaw -= lihat.x * 2.5 * delta
		pitch = clampf(pitch - lihat.y * 1.8 * delta, -1.0, 1.0)
	var lari = gerakan.length() > 0.2 and (jari_lari != -1 or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER))
	if akhir == "" and not sembunyi:
		var g = gerakan.limit_length(1.0) * (4.2 if lari else 2.8)
		pemain.velocity = pemain.basis * Vector3(g.x, 0, g.y)
		pemain.move_and_slide()
		jeda_langkah -= delta
		if gerakan.length() > 0.2 and jeda_langkah <= 0:
			penjaga.dengar(pemain.position, 1.5 if lari else 0.5)
			jeda_langkah = 0.5
		# Aturan 1: jangan berlari di dekat lilin
		jeda_langgar -= delta
		if lari and jeda_langgar <= 0 and dekat(LILIN, 1.8):
			alert = mini(100, alert + 40)
			jeda_langgar = 5.0
			penjaga.dengar(pemain.position, 3.0)
			if alert >= 100:
				akhir = "RUMAH TERBANGUN"
				penjaga.aktif = false

	var tugas = "Kembali ke titik awal." if punya_kunci else "Cari kunci di dapur."
	label.text = "%s\n%s Jangan berlari di dekat lilin.\nAlert: %d" % [akhir, tugas, alert]
	var aksi = aksi_tersedia()
	tombol.visible = aksi != ""
	tombol.text = aksi
	tombol.position = layar - Vector2(360, 340)
	tombol_lari.position = layar - Vector2(240, 180)
	tombol_senter.position = layar - Vector2(450, 180)
	var pusat = awal_gerak if jari_gerak != -1 else Vector2(230, layar.y - 190)
	alas.position = pusat - alas.size / 2
	tuas.position = pusat + gerakan.limit_length(1.0) * 80.0 - tuas.size / 2
