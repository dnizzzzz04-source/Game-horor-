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
const SAVE = "user://save.cfg"
# [posisi, tombol, tugas, cerita]
var daftar = [
	[Vector3(2, 0.9, 9), "Baca surat", "Baca surat Kakek di meja.", "\"Selama lilin berdiri, kamu masih tamu.\""],
	[Vector3(6.8, 0.85, -8.5), "Ambil kunci", "Ambil kunci di dapur.", "Ada tiga piring. Kamu datang sendirian."],
	[Vector3(-8.5, 1, -10.5), "Nyalakan anglo", "Nyalakan anglo.", "Asapnya membentuk tangan kecil."],
	[Vector3(7.5, 0.75, 9), "Ambil sisir", "Cari sisir di dipan.", "Rambut di sisir itu masih basah."],
	[Vector3(-9.6, 1.7, 9), "Tutup cermin", "Tutup cermin.", "Bayanganmu terlambat menutup."],
	[Vector3(9.3, 1.3, -5), "Ambil foto", "Ambil foto di rak dapur.", "Foto ibumu. Anak di sebelahnya tanpa wajah."],
	[Vector3(-9, 1.2, -0.5), "Pukul gong", "Pukul gong. Ia akan bangun.", "Gongnya berbunyi dua kali. Kamu memukul sekali."],
	[Vector3(-8.5, 1.5, 5), "", "Sembunyi di lemari selama 20 detik.", "\"Nduk... Le... kamu di mana?\""],
	[Vector3(-7.5, 0.8, -3.5), "Buka peti", "Buka peti di dapur.", "Surat terakhir bertanggal setelah Kakek wafat."],
	[Vector3(0, 1.3, 11.6), "Buka pintu", "Keluar lewat pintu depan.", ""]]
var misi = 0
var tingkat = 1
var di_menu = true
var penanda
var tubuh
var cerita = ""
var waktu_cerita = 0.0
var hitung = 0.0
var gelap = 0.0
var waktu_bayang = 0.0
var bayang
var merah
var menu
var tombol_menu
var bunyi = {}
var langkah
var jeda_detak = 0.0
var jeda_kaki = 0.0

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
	tubuh = Node3D.new()
	penjaga.add_child(tubuh)
	var batik = Color(0.22, 0.13, 0.07)
	var lurik = Color(0.07, 0.055, 0.045)
	var kulit = Color(0.45, 0.42, 0.35)
	silinder(tubuh, Vector3(0, 0.6, 0), 0.22, 0.32, 1.2, batik)
	for i in 5:
		silinder(tubuh, Vector3(0, 0.15 + i * 0.22, 0), 0.325 - i * 0.02, 0.325 - i * 0.02, 0.04, lurik)
	silinder(tubuh, Vector3(0, 1.6, 0), 0.34, 0.22, 0.8, lurik)
	for x in [-0.12, 0.0, 0.12]:
		silinder(tubuh, Vector3(x, 1.6, -0.3), 0.012, 0.012, 0.75, batik)
	for x in [-0.4, 0.4]:
		silinder(tubuh, Vector3(x, 1.4, 0), 0.08, 0.045, 1.2, lurik)
		bola(tubuh, Vector3(x, 0.75, 0), 0.06, kulit)
		for j in [-1, 0, 1]:
			silinder(tubuh, Vector3(x + j * 0.035, 0.6, 0), 0.012, 0.004, 0.26, kulit)
	silinder(tubuh, Vector3(0, 2.05, 0), 0.07, 0.09, 0.2, kulit)
	bola(tubuh, Vector3(0, 2.24, -0.04), 0.17, kulit)
	for x in [-0.06, 0.06]:
		bola(tubuh, Vector3(x, 2.26, -0.19), 0.035, Color.BLACK)
		bola(tubuh, Vector3(x, 2.26, -0.22), 0.009, Color(0.95, 0.8, 0.5), true)
	silinder(tubuh, Vector3(0, 2.4, 0), 0.14, 0.2, 0.15, batik)
	bola(tubuh, Vector3(0, 2.32, 0.17), 0.09, batik)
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
	merah = ColorRect.new()
	merah.color = Color(0.5, 0, 0, 0)
	merah.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merah.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(merah)
	tombol_menu = buat_tombol(ui, "Menu", Vector2(150, 80))
	perabot(jati)
	siapkan_suara()
	ulang()
	buat_menu(ui)

func perabot(jati):
	var gelap_kayu = Color(0.11, 0.065, 0.04)
	var putih = Color(0.45, 0.4, 0.32)
	var emas = Color(0.55, 0.4, 0.15)
	# Meja surat
	kotak(Vector3(2, 0.4, 9), Vector3(0.9, 0.8, 0.7), jati)
	kotak(Vector3(2, 0.82, 9), Vector3(0.35, 0.02, 0.25), putih, false)
	# Dipan berkelambu
	kotak(Vector3(7.5, 0.3, 9.6), Vector3(2.2, 0.6, 2.6), jati)
	kotak(Vector3(7.5, 0.65, 9.6), Vector3(2, 0.1, 2.4), putih, false)
	kotak(Vector3(7.5, 0.78, 10.5), Vector3(1.2, 0.18, 0.45), putih, false)
	for x in [6.45, 8.55]:
		for z in [8.35, 10.85]:
			kotak(Vector3(x, 1.4, z), Vector3(0.09, 2.2, 0.09), gelap_kayu, false)
	kotak(Vector3(7.5, 2.5, 9.6), Vector3(2.3, 0.08, 2.7), gelap_kayu, false)
	# Cermin, peti, rak dan kendi
	kotak(Vector3(-9.8, 1.7, 9), Vector3(0.08, 1.8, 1.1), emas, false)
	kotak(Vector3(-9.74, 1.7, 9), Vector3(0.03, 1.6, 0.9), Color(0.2, 0.28, 0.32), false)
	kotak(Vector3(-7.5, 0.35, -3.5), Vector3(1.3, 0.7, 0.8), gelap_kayu)
	kotak(Vector3(-7.5, 0.72, -3.5), Vector3(1.35, 0.08, 0.85), emas, false)
	kotak(Vector3(9.6, 1, -5), Vector3(0.5, 2, 2.4), jati)
	for i in 4:
		bola(self, Vector3(9.4, 2.2, -5.9 + i * 0.6), 0.22, Color(0.35, 0.16, 0.09))
	# Gong
	for z in [-1.3, 0.3]:
		kotak(Vector3(-9.3, 0.9, z), Vector3(0.12, 1.8, 0.12), jati)
	var g = silinder(self, Vector3(-9.3, 1.2, -0.5), 0.6, 0.6, 0.08, emas)
	g.rotation.z = PI / 2
	bola(self, Vector3(-9.22, 1.2, -0.5), 0.15, emas)
	# Pintu depan, pigura, dan wayang
	kotak(Vector3(0, 1.4, 11.8), Vector3(2, 2.8, 0.1), gelap_kayu, false)
	for x in [-6, -4, 4, 6]:
		kotak(Vector3(x, 2.1, 11.8), Vector3(0.8, 1, 0.06), emas, false)
		kotak(Vector3(x, 2.1, 11.76), Vector3(0.65, 0.85, 0.04), Color(0.1, 0.08, 0.06), false)
	for z in [2, 4, 6, 8]:
		bola(self, Vector3(9.8, 2.3, z), 0.12, emas)
		silinder(self, Vector3(9.8, 1.85, z), 0.02, 0.28, 0.7, gelap_kayu)
	penanda = Node3D.new()
	add_child(penanda)
	bola(penanda, Vector3.ZERO, 0.07, Color(1, 0.85, 0.4), true)
	var l = OmniLight3D.new()
	l.light_color = Color(1, 0.8, 0.35)
	l.omni_range = 2.0
	penanda.add_child(l)
	bayang = Node3D.new()
	add_child(bayang)
	silinder(bayang, Vector3(0, 0.9, 0), 0.18, 0.3, 1.8, Color.BLACK)
	bola(bayang, Vector3(0, 2, 0), 0.18, Color.BLACK)
	bayang.visible = false

# Semua suara disintesis, tidak perlu file audio
func buat_suara(durasi, fungsi, ulangi = false):
	var n = int(durasi * 11025)
	var d = PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(clampf(fungsi.call(i / 11025.0), -1.0, 1.0) * 30000))
	var w = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 11025
	w.data = d
	if ulangi:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func siapkan_suara():
	var dengung = buat_suara(4.0, func(t): return sin(TAU * 55 * t) * 0.2 + sin(TAU * 82.5 * t) * 0.12 * sin(PI * t / 4) + sin(TAU * 58 * t) * 0.14, true)
	var daftar_bunyi = {
		"detak": buat_suara(0.6, func(t): return sin(TAU * 55 * t) * exp(-25 * t) + sin(TAU * 50 * t) * exp(-25 * absf(t - 0.22))),
		"ketuk": buat_suara(1.2, func(t): return sin(TAU * 140 * t) * exp(-30 * fmod(t, 0.4)) + randf_range(-0.3, 0.3) * exp(-60 * fmod(t, 0.4))),
		"lonceng": buat_suara(2.5, func(t): return (sin(TAU * 392 * t) + sin(TAU * 1043 * t) * 0.5) * 0.4 * exp(-1.8 * t)),
		"bisik": buat_suara(2.0, func(t): return randf_range(-0.35, 0.35) * absf(sin(TAU * 2.3 * t)) * sin(PI * t / 2)),
		"dengung": dengung}
	for nama in daftar_bunyi:
		var p = AudioStreamPlayer.new()
		p.stream = daftar_bunyi[nama]
		add_child(p)
		bunyi[nama] = p
	bunyi["dengung"].play()
	langkah = AudioStreamPlayer3D.new()
	langkah.stream = buat_suara(0.5, func(t): return randf_range(-0.8, 0.8) * exp(-16 * t) + sin(TAU * 65 * t) * exp(-10 * t))
	langkah.unit_size = 6.0
	penjaga.add_child(langkah)

func buat_menu(ui):
	menu = ColorRect.new()
	menu.color = Color(0.03, 0.015, 0.01, 0.94)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(menu)
	isi_menu()

func isi_menu():
	for c in menu.get_children():
		c.queue_free()
	var kolom = VBoxContainer.new()
	kolom.set_anchors_preset(Control.PRESET_CENTER)
	kolom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	kolom.grow_vertical = Control.GROW_DIRECTION_BOTH
	kolom.add_theme_constant_override("separation", 18)
	menu.add_child(kolom)
	var judul = Label.new()
	judul.text = "RUMAH WARISAN"
	judul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	judul.add_theme_font_size_override("font_size", 64)
	kolom.add_child(judul)
	var pilihan = [["Game Baru - Mudah", 0], ["Game Baru - Normal", 1], ["Game Baru - Sulit", 2]]
	if FileAccess.file_exists(SAVE):
		pilihan.push_front(["Lanjutkan", -1])
	for p in pilihan:
		var b = Button.new()
		b.text = p[0]
		b.custom_minimum_size = Vector2(520, 90)
		b.add_theme_font_size_override("font_size", 34)
		b.pressed.connect(mulai_main.bind(p[1]))
		kolom.add_child(b)

func mulai_main(pilih):
	if pilih < 0:
		var f = ConfigFile.new()
		f.load(SAVE)
		misi = clampi(f.get_value("s", "misi", 0), 0, daftar.size() - 1)
		tingkat = f.get_value("s", "tingkat", 1)
	else:
		misi = 0
		tingkat = pilih
		simpan()
	penjaga.laju = [0.8, 1.0, 1.25][tingkat]
	penjaga.indra = [0.75, 1.0, 1.3][tingkat]
	menu.visible = false
	di_menu = false
	ulang()

func simpan():
	var f = ConfigFile.new()
	f.set_value("s", "misi", misi)
	f.set_value("s", "tingkat", tingkat)
	f.save(SAVE)

func maju():
	tampil(daftar[misi][3])
	misi += 1
	hitung = 0.0
	simpan()
	penanda.position = daftar[misi][0]
	bunyi["lonceng"].play()
	# Kejadian ganjil bergiliran
	match misi % 3:
		0:
			gelap = 3.0
			bunyi["bisik"].play()
		1:
			bunyi["ketuk"].play()
		2:
			var arah_pandang = -pemain.basis.z
			var p = pemain.position + arah_pandang * 6.0
			bayang.position = Vector3(clampf(p.x, -9, 9), 0, clampf(p.z, -11, 11))
			waktu_bayang = 1.3
			bunyi["bisik"].play()
	if misi == 7:
		penjaga.dengar(DEPAN, 6.0)

func tampil(teks):
	cerita = teks
	waktu_cerita = 6.0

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
	hitung = 0.0
	gelap = 0.0
	penanda.position = daftar[misi][0]
	pemain.position = AWAL
	penjaga.mulai()

func dekat(t, jarak):
	return Vector2(pemain.position.x - t.x, pemain.position.z - t.z).length() < jarak

func aksi_tersedia():
	if akhir != "":
		return "Menu" if akhir == "SELAMAT" else "Ulangi"
	if sembunyi:
		return "Keluar"
	if dekat(daftar[misi][0], 1.9) and daftar[misi][1] != "":
		return daftar[misi][1]
	if dekat(DEPAN, 1.5):
		return "Sembunyi"
	return ""

func lakukan(aksi):
	match aksi:
		"Ulangi":
			ulang()
		"Menu":
			buka_menu()
		"Keluar":
			sembunyi = false
			pemain.position = DEPAN
			yaw = -PI / 2
		"Sembunyi":
			sembunyi = true
			pemain.position = DALAM
			yaw = -PI / 2
			pitch = 0.0
		"Buka pintu":
			akhir = "SELAMAT"
			penjaga.aktif = false
			DirAccess.remove_absolute(SAVE)
		_:
			maju()

func buka_menu():
	di_menu = true
	jari_gerak = -1
	jari_lari = -1
	arah = Vector2.ZERO
	menu.visible = true
	isi_menu()

# Sentuh (multi-jari) dan gamepad
func _input(e):
	if di_menu:
		return
	var layar = get_viewport().get_visible_rect().size
	if e is InputEventScreenTouch:
		if e.pressed:
			if tombol_menu.get_global_rect().has_point(e.position):
				buka_menu()
			elif tombol.visible and tombol.get_global_rect().has_point(e.position):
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
	if di_menu:
		return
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

	# Misi sembunyi
	if misi == 7 and sembunyi and akhir == "":
		hitung += delta
		if hitung >= 20.0:
			maju()
	# Suasana
	waktu_cerita -= delta
	gelap -= delta
	waktu_bayang -= delta
	api.visible = gelap <= 0
	bayang.visible = waktu_bayang > 0
	var jarak = pemain.position.distance_to(penjaga.position)
	var dikejar = penjaga.state == penjaga.CHASE and akhir == ""
	jeda_detak -= delta
	if (jarak < 9 or dikejar) and jeda_detak <= 0 and akhir == "":
		bunyi["detak"].play()
		jeda_detak = 0.45 if dikejar else clampf(jarak / 7.0, 0.55, 1.3)
	jeda_kaki -= delta
	if not penjaga.jalur.is_empty() and jeda_kaki <= 0 and penjaga.aktif:
		langkah.play()
		jeda_kaki = 0.4 if dikejar else 0.85
	tubuh.position.y = absf(sin(waktu * (8.0 if dikejar else 3.5))) * 0.05
	tubuh.rotation.z = sin(waktu * 1.7) * 0.05
	merah.color.a = 0.12 + sin(waktu * 9.0) * 0.06 if dikejar else 0.0
	var teks = "Misi %d/%d: %s\nAlert: %d" % [misi + 1, daftar.size(), daftar[misi][2], alert]
	if misi == 7 and sembunyi:
		teks += "   Tahan napas... %d" % ceili(20.0 - hitung)
	if waktu_cerita > 0:
		teks += "\n\n" + cerita
	if akhir != "":
		teks = akhir
	label.text = teks
	tombol_menu.position = Vector2(layar.x - 210, 30)
	var aksi = aksi_tersedia()
	tombol.visible = aksi != ""
	tombol.text = aksi
	tombol.position = layar - Vector2(360, 340)
	tombol_lari.position = layar - Vector2(240, 180)
	tombol_senter.position = layar - Vector2(450, 180)
	var pusat = awal_gerak if jari_gerak != -1 else Vector2(230, layar.y - 190)
	alas.position = pusat - alas.size / 2
	tuas.position = pusat + gerakan.limit_length(1.0) * 80.0 - tuas.size / 2
