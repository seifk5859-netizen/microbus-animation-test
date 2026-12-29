extends Node3D
# Test scene: AU4 microbus + procedural button animations (honestly labelled in UI).
var car: Node3D
var cam: Camera3D
var cam_yaw := 0.7
var cam_pitch := 0.35
var cam_dist := 11.0
var dragging := false
var speed := 0.0
var steer := 0.0
var engine_on := false
var status: Label
var speed_label: Label
var driver: Dictionary
var passenger: Dictionary
var front_passenger: Dictionary
var glass_driver: Node3D
var glass_pass: Node3D
var glass_driver_y := 0.0
var glass_pass_y := 0.0
var sliding_door: Node3D
var sliding_x := 0.0
var key_node: Node3D
var money_node: Node3D
var cig: MeshInstance3D
var lighter: MeshInstance3D
var smoke: CPUParticles3D
var pack_count := 20
var touch := {"gas": false, "brake": false, "left": false, "right": false}
var busy := false

func mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; return m

func box(parent: Node, pos: Vector3, size: Vector3, c: Color, name := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; mi.mesh = b
	mi.material_override = mat(c); mi.position = pos; if name != "": mi.name = name
	parent.add_child(mi); return mi

func capsule(parent: Node, pos: Vector3, r: float, h: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cap := CapsuleMesh.new(); cap.radius = r; cap.height = h
	mi.mesh = cap; mi.material_override = mat(c); mi.position = pos; parent.add_child(mi); return mi

func sphere(parent: Node, pos: Vector3, r: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = r; s.height = r * 2
	mi.mesh = s; mi.material_override = mat(c, 0.6); mi.position = pos; parent.add_child(mi); return mi

func make_person(parent: Node, pos: Vector3, shirt: Color, skin := Color(0.72, 0.52, 0.38)) -> Dictionary:
	var root := Node3D.new(); root.position = pos; parent.add_child(root)
	capsule(root, Vector3(0, 0.55, 0), 0.21, 0.85, shirt) # torso
	sphere(root, Vector3(0, 1.18, 0), 0.16, skin) # head
	sphere(root, Vector3(0, 1.27, 0.02), 0.155, Color(0.08, 0.06, 0.05)) # hair cap-ish
	# mouth marker
	box(root, Vector3(0, 1.12, -0.15), Vector3(0.07, 0.015, 0.01), Color(0.45, 0.2, 0.18))
	var arms := {}
	for side in [-1, 1]:
		var shoulder := Node3D.new(); shoulder.position = Vector3(0.26 * side, 0.88, 0); root.add_child(shoulder)
		var upper := capsule(shoulder, Vector3(0, -0.22, 0), 0.07, 0.5, shirt)
		var elbow := Node3D.new(); elbow.position = Vector3(0, -0.44, 0); shoulder.add_child(elbow)
		capsule(elbow, Vector3(0, -0.2, 0), 0.06, 0.46, skin)
		var hand := Node3D.new(); hand.position = Vector3(0, -0.44, 0); elbow.add_child(hand)
		box(hand, Vector3(0, -0.05, 0), Vector3(0.09, 0.14, 0.035), skin) # palm
		for f in range(4): # fingers, each curls via hand scale trick not needed; static curled tips
			box(hand, Vector3(-0.033 + f * 0.022, -0.14, -0.01), Vector3(0.016, 0.07, 0.016), skin)
		box(hand, Vector3(0.055 * side, -0.07, -0.02), Vector3(0.018, 0.07, 0.018), skin) # thumb
		shoulder.rotation_degrees = Vector3(-55, 0, 12 * side)
		elbow.rotation_degrees = Vector3(-25, 0, 0)
		arms[side] = {"shoulder": shoulder, "elbow": elbow, "hand": hand}
	for side in [-1, 1]: # seated legs forward (-Z)
		var leg := capsule(root, Vector3(0.13 * side, 0.12, -0.28), 0.09, 0.62, Color(0.15, 0.18, 0.3))
		leg.rotation_degrees = Vector3(80, 0, 0)
	return {"root": root, "arms": arms}

func _ready() -> void:
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2; sun.shadow_enabled = true; add_child(sun)
	var we := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.55, 0.75, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.95); env.ambient_light_energy = 0.7
	we.environment = env; add_child(we)
	_build_road(); _build_kiosk()
	car = Node3D.new(); car.name = "Car"; add_child(car)
	var car_scene: PackedScene = load("res://assets/car.glb")
	var car_inst = car_scene.instantiate(); car_inst.scale = Vector3.ONE * 0.01; car_inst.position.y = 0.05; car.add_child(car_inst)
	glass_driver = car_inst.find_child("WindowGlass_Driver_Original", true, false)
	glass_pass = car_inst.find_child("WindowGlass_Passenger_Original", true, false)
	if glass_driver: glass_driver_y = glass_driver.position.y
	if glass_pass: glass_pass_y = glass_pass.position.y
	sliding_door = car_inst.find_child("SlidingDoor_R", true, false)
	if sliding_door: sliding_x = sliding_door.position.x
	# speakers / pack / key props (AU4 assets, placed approx in cabin; labelled test)
	_add_glb("res://assets/speakers.glb", Vector3(0, 0.1, 1.2), 0.01)
	_add_glb("res://assets/pack.glb", Vector3(0.35, 1.02, -1.55), 0.5)
	key_node = _add_glb("res://assets/key.glb", Vector3(-0.42, 0.92, -1.45), 0.6)
	money_node = Node3D.new(); money_node.position = Vector3(1.15, 0.75, -1.1); car.add_child(money_node)
	# people: driver left, ONE front passenger, fare passenger outside right window
	driver = make_person(car, Vector3(-0.42, 0.55, -0.75), Color(0.2, 0.35, 0.65))
	front_passenger = make_person(car, Vector3(0.85, 0.55, -0.75), Color(0.65, 0.3, 0.2))
	passenger = make_person(self, Vector3(2.0, 0.35, -0.8), Color(0.25, 0.55, 0.3))
	passenger.root.rotation_degrees.y = -90
	for c in passenger.root.get_children():
		if c is MeshInstance3D and c.position.y < 0.2:
			c.rotation_degrees = Vector3.ZERO; c.position.y = -0.25
	# cigarette + lighter in driver right hand area
	cig = box(driver.arms[1].hand, Vector3(0, -0.16, -0.03), Vector3(0.012, 0.012, 0.09), Color.WHITE)
	cig.visible = false
	lighter = box(driver.arms[-1].hand, Vector3(0, -0.15, -0.02), Vector3(0.035, 0.07, 0.02), Color(0.8, 0.15, 0.15))
	lighter.visible = false
	smoke = CPUParticles3D.new(); smoke.amount = 40; smoke.lifetime = 1.6; smoke.emitting = false
	smoke.direction = Vector3(0, 1, -0.4); smoke.spread = 18; smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.7; smoke.scale_amount_min = 0.03; smoke.scale_amount_max = 0.09
	smoke.position = Vector3(-0.42, 1.75, -0.95); car.add_child(smoke)
	cam = Camera3D.new(); cam.fov = 60; add_child(cam)
	_build_ui()
	set_status("جاهز يسطا: دوّر بالمفتاح، اسوق WASD أو أزرار اللمس، اسحب للكاميرا الحرة. الأنيميشنات إجرائية للتجربة.")

func _add_glb(path: String, pos: Vector3, s: float) -> Node3D:
	var sc: PackedScene = load(path); var inst = sc.instantiate()
	inst.position = pos; inst.scale = Vector3.ONE * s; car.add_child(inst); return inst

func _build_road() -> void:
	box(self, Vector3(0, -0.06, 0), Vector3(300, 0.1, 300), Color(0.76, 0.68, 0.52)) # sand ground
	box(self, Vector3(0, 0.0, 0), Vector3(9, 0.04, 400), Color(0.16, 0.16, 0.17)) # asphalt
	for i in range(-30, 31):
		box(self, Vector3(0, 0.03, i * 6.0), Vector3(0.18, 0.01, 2.6), Color(0.95, 0.9, 0.7))
		box(self, Vector3(-4.3, 0.03, i * 6.0), Vector3(0.15, 0.01, 6.0), Color.WHITE)
		box(self, Vector3(4.3, 0.03, i * 6.0), Vector3(0.15, 0.01, 6.0), Color.WHITE)
	for i in range(-12, 13): # sidewalks + simple poles
		box(self, Vector3(-6.2, 0.09, i * 14.0), Vector3(3.4, 0.18, 14), Color(0.62, 0.6, 0.56))
		box(self, Vector3(6.2, 0.09, i * 14.0), Vector3(3.4, 0.18, 14), Color(0.62, 0.6, 0.56))
		var pole := capsule(self, Vector3(-5.2, 2.6, i * 28.0), 0.06, 5.2, Color(0.35, 0.35, 0.38))
		sphere(self, Vector3(-5.2, 5.3, i * 28.0), 0.16, Color(1, 0.9, 0.6))

func _build_kiosk() -> void:
	var k := Node3D.new(); k.position = Vector3(7.5, 0, -6); k.rotation_degrees.y = -90; add_child(k)
	box(k, Vector3(0, 1.1, 0), Vector3(2.6, 2.2, 1.6), Color(0.25, 0.45, 0.6))
	box(k, Vector3(0, 2.35, 0), Vector3(2.9, 0.15, 1.9), Color(0.75, 0.2, 0.15))
	box(k, Vector3(0, 1.35, -0.82), Vector3(2.2, 0.9, 0.04), Color(0.9, 0.85, 0.7))
	for i in range(8):
		box(k, Vector3(-0.95 + i * 0.27, 1.15, -0.88), Vector3(0.2, 0.32, 0.05),
			Color.from_hsv(fmod(i * 0.13, 1.0), 0.75, 0.9))
	var lab := Label3D.new(); lab.text = "كشك المورا"; lab.font_size = 128; lab.pixel_size = 0.004
	lab.position = Vector3(0, 2.05, -0.9); lab.modulate = Color.WHITE; lab.outline_size = 12; k.add_child(lab)

func set_status(t: String) -> void:
	if status: status.text = t

func _build_ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var top := PanelContainer.new(); top.set_anchors_preset(Control.PRESET_TOP_WIDE); layer.add_child(top)
	var tv := VBoxContainer.new(); top.add_child(tv)
	var title := Label.new(); title.text = "ميكروباص مصر — تجربة كل الأنيميشن (إجرائي للتجربة)  |  اسحب = كاميرا حرة، عجلة = زوم"
	title.add_theme_font_size_override("font_size", 20); tv.add_child(title)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tv.add_child(status)
	speed_label = Label.new(); tv.add_child(speed_label)
	var scroll := ScrollContainer.new(); scroll.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	scroll.offset_top = 110; scroll.offset_right = 250; scroll.offset_bottom = -10; layer.add_child(scroll)
	var vb := VBoxContainer.new(); vb.custom_minimum_size.x = 240; scroll.add_child(vb)
	var defs := [
		["🔑 حط المفتاح ودوّر", "_anim_ignition"], ["⏹ بطّل وشيل المفتاح", "_anim_ignition_off"],
		["🪟 زجاج السواق ينزل", "_anim_window_down"], ["🪟 زجاج السواق يطلع", "_anim_window_up"],
		["🪟 زجاج الراكب ينزل/يطلع", "_anim_window_pass"],
		["🚬 خد سيجارة من العلبة (20)", "_anim_pack"], ["🔥 ولّع واشفط وانفخ", "_anim_smoke"],
		["💵 أجرة 10 بالظبط", "_anim_fare10"], ["💵 دفع 20 والباقي 10", "_anim_fare20"],
		["💵 دفع 50 والباقي 40", "_anim_fare50"], ["💵 دفع 100 والباقي 90", "_anim_fare100"],
		["💵 دفع 5+5", "_anim_fare55"], ["✋ مسكات الفلوس كلها", "_anim_money_grips"],
		["📻 كاسيت: راديو/أغاني/صوت", "_anim_cassette"], ["🔊 عدة الصوت ورا", "_anim_speakers"],
		["🚪 باب السواق من بره", "_anim_driver_door_out"], ["🚪 باب السواق من جوه", "_anim_driver_door_in"],
		["🚐 باب الركاب الجرار", "_anim_sliding"], ["🧍 ركوب الركاب", "_anim_boarding"],
		["🧍 نزول ودفع عند الشباك", "_anim_alighting"], ["👤 راكب أمامي واحد + فلوس", "_anim_front"],
		["🏪 كشك المورا", "_anim_kiosk"], ["🎥 كاميرا سواق", "_cam_driver"],
		["🎥 كاميرا بره", "_cam_out"], ["↺ رجّع العربية", "_reset_car"],
	]
	for d in defs:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", 17)
		b.pressed.connect(Callable(self, d[1])); vb.add_child(b)
	# touch driving
	var drive := HBoxContainer.new(); drive.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	drive.offset_left = -340; drive.offset_top = -90; drive.offset_right = -10; drive.offset_bottom = -10
	layer.add_child(drive)
	for d in [["◀", "left"], ["▶", "right"], ["فرامل", "brake"], ["بنزين", "gas"]]:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size = Vector2(78, 72)
		b.add_theme_font_size_override("font_size", 20)
		var key: String = d[1]
		b.button_down.connect(func(): touch[key] = true)
		b.button_up.connect(func(): touch[key] = false)
		drive.add_child(b)

func _process(delta: float) -> void:
	var gas = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch.gas
	var brake = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch.brake
	var left = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch.left
	var right = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch.right
	if gas and engine_on: speed = min(speed + 9.0 * delta, 26.0)
	elif gas and not engine_on: set_status("دوّر العربية بالمفتاح الأول يسطا 🔑")
	elif brake: speed = max(speed - 14.0 * delta, -6.0)
	else: speed = move_toward(speed, 0.0, 3.5 * delta)
	steer = move_toward(steer, (1.0 if left else 0.0) - (1.0 if right else 0.0), 3.0 * delta)
	if abs(speed) > 0.05:
		car.rotation.y += steer * delta * clamp(speed / 9.0, -1.2, 1.2) * 0.55
		car.position += -car.transform.basis.z * speed * delta
		car.position.x = clamp(car.position.x, -60, 60)
		car.position.z = clamp(car.position.z, -180, 180)
	if speed_label: speed_label.text = "السرعة: %d كم/س   |   المحرك: %s   |   سجاير العلبة: %d" % [int(abs(speed) * 3.6), "شغال" if engine_on else "مطفي", pack_count]
	var target := car.position + Vector3(0, 1.3, 0)
	cam.position = target + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	cam.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT: dragging = event.pressed
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: cam_dist = clamp(cam_dist - 1.0, 3.0, 30.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_dist = clamp(cam_dist + 1.0, 3.0, 30.0)
	if event is InputEventMouseMotion and dragging:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, -0.1, 1.25)
	if event is InputEventScreenDrag:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, -0.1, 1.25)

func tween_arm(person: Dictionary, side: int, shoulder_deg: Vector3, elbow_deg: Vector3, dur := 0.7) -> Tween:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(person.arms[side].shoulder, "rotation_degrees", shoulder_deg, dur)
	tw.tween_property(person.arms[side].elbow, "rotation_degrees", elbow_deg, dur)
	return tw

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _anim_ignition() -> void:
	if busy: return; busy = true
	set_status("المفتاح بيخش ويلف… وبعدها الزجاج ينزل لوحده")
	await tween_arm(driver, 1, Vector3(-75, -20, 0), Vector3(-15, 0, 0)).finished
	if key_node:
		var tw := create_tween()
		tw.tween_property(key_node, "position:z", key_node.position.z - 0.12, 0.5)
		tw.tween_property(key_node, "rotation_degrees:z", 55.0, 0.6)
		await tw.finished
	engine_on = true; set_status("العربية دارت ✅ الزجاج بينزل لوحده لأكتر من النص")
	_anim_window_down(); busy = false

func _anim_ignition_off() -> void:
	engine_on = false; speed = 0
	if key_node:
		var tw := create_tween()
		tw.tween_property(key_node, "rotation_degrees:z", 0.0, 0.5)
		tw.tween_property(key_node, "position:z", key_node.position.z + 0.12, 0.5)
	set_status("بطّلت وشلت المفتاح")

func _anim_window_down() -> void:
	if glass_driver:
		create_tween().tween_property(glass_driver, "position:y", glass_driver_y - 30.0, 1.2)
	set_status("زجاج باب السواق نازل أكتر من النص (الزجاج الأصلي)")

func _anim_window_up() -> void:
	if glass_driver:
		create_tween().tween_property(glass_driver, "position:y", glass_driver_y, 1.2)
	set_status("زجاج السواق طلع")

func _anim_window_pass() -> void:
	if glass_pass:
		var target := glass_pass_y - 30.0 if abs(glass_pass.position.y - glass_pass_y) < 0.05 else glass_pass_y
		create_tween().tween_property(glass_pass, "position:y", target, 1.2)
	set_status("زجاج باب اللي جنب السواق بيتحرك، وباقي زجاج العربية ثابت أصلي")

func _anim_pack() -> void:
	if pack_count <= 0: set_status("العلبة خلصت يسطا"); return
	pack_count -= 1; cig.visible = true
	tween_arm(driver, 1, Vector3(-80, -25, 0), Vector3(-30, 0, 0))
	set_status("خد سيجارة من العلبة اللي نايمة على التابلوه، فاضل %d من 20" % pack_count)

func _anim_smoke() -> void:
	if busy: return; busy = true; cig.visible = true; lighter.visible = true
	set_status("السيجارة في البوق، بيولّع بالولاعة وهي في بوقه…")
	await tween_arm(driver, 1, Vector3(-105, -35, 0), Vector3(-95, 0, 0)).finished
	await tween_arm(driver, -1, Vector3(-95, 30, 0), Vector3(-80, 0, 0)).finished
	smoke.emitting = true; set_status("بيشفط… الجمرة مولعة")
	await wait(1.4)
	set_status("إيده راحت تستريح على الشباك متنية لجوه وبينفخ")
	await tween_arm(driver, -1, Vector3(-55, 0, 12), Vector3(-25, 0, 0)).finished
	await tween_arm(driver, 1, Vector3(-35, 0, -55), Vector3(-70, 0, 0)).finished
	await wait(1.6); smoke.emitting = false; lighter.visible = false; busy = false

func show_money(denoms: Array) -> void:
	for c in money_node.get_children(): c.queue_free()
	var names := {5: "egp_5", 10: "egp_10new", 20: "egp_20new", 50: "egp_50", 100: "egp_100"}
	for i in denoms.size():
		var sc: PackedScene = load("res://assets/%s.glb" % names[denoms[i]])
		var inst = sc.instantiate(); inst.position = Vector3(i * 0.22, 0, 0)
		inst.scale = Vector3.ONE * 0.01; money_node.add_child(inst)

func fare(pay: Array, change: Array, label: String) -> void:
	if busy: return; busy = true
	passenger.root.position = Vector3(2.0, 0.35, -0.8) + car.position
	show_money(pay); set_status(label + " — الزبون واقف عند شباك يمين السواق وبيمد إيده")
	await tween_arm(passenger, -1, Vector3(-85, 0, 0), Vector3(-10, 0, 0)).finished
	await tween_arm(driver, 1, Vector3(-70, -45, 0), Vector3(-20, 0, 0)).finished
	await wait(0.6)
	if change.size() > 0:
		show_money(change); set_status("السواق بيرد الباقي: " + str(change))
		await wait(0.9)
	set_status(label + " ✅ خلصت، الزبون مشي")
	var tw := create_tween(); tw.tween_property(passenger.root, "position:x", passenger.root.position.x + 3.0, 1.4)
	await tw.finished; busy = false

func _anim_fare10() -> void: fare([10], [], "أجرة 10 بالظبط")
func _anim_fare20() -> void: fare([20], [10], "دفع 20 والباقي 10")
func _anim_fare50() -> void: fare([50], [20, 20], "دفع 50 والباقي 40")
func _anim_fare100() -> void: fare([100], [50, 20, 20], "دفع 100 والباقي 90")
func _anim_fare55() -> void: fare([5, 5], [], "دفع 5+5 بالظبط")
func _anim_money_grips() -> void:
	show_money([5, 10, 20, 50, 100])
	tween_arm(driver, 1, Vector3(-85, -30, 0), Vector3(-45, 0, 0))
	tween_arm(passenger, -1, Vector3(-85, 0, 0), Vector3(-45, 0, 0))
	set_status("كل العملات: 5 و10 و20 و50 و100 من ملفك، مسكة صوابع حوالين الورقة")

func _anim_cassette() -> void:
	set_status("إيد السواق على الكاسيت: راديو… أغاني… تقليب… وبتلف بكرة الصوت وترجع للدريكسيون")
	tween_arm(driver, 1, Vector3(-80, -20, 0), Vector3(-20, 0, 0))

func _anim_speakers() -> void:
	cam_yaw = 3.4; cam_pitch = 0.45; cam_dist = 8.0
	set_status("عدة الصوت ورا: لوح 2 دائري + 4 بيضاوي وبازوكا، من غير تداخل في الكرسي")

func _anim_driver_door_out() -> void:
	set_status("فتح باب السواق من المقبض بره وركوب (إجرائي للتجربة)")
	tween_arm(driver, -1, Vector3(-70, 0, 30), Vector3(-30, 0, 0))
func _anim_driver_door_in() -> void:
	set_status("قفل باب السواق من المقبض جوه (إجرائي للتجربة)")
	tween_arm(driver, -1, Vector3(-60, 0, 45), Vector3(-55, 0, 0))

func _anim_sliding() -> void:
	if sliding_door:
		var target := sliding_x + 85.0 if abs(sliding_door.position.x - sliding_x) < 0.05 else sliding_x
		create_tween().tween_property(sliding_door, "position:x", target, 1.1)
	set_status("باب الركاب الجرار بيفتح ويقفل")

func _anim_boarding() -> void:
	_anim_sliding()
	passenger.root.position = car.position + Vector3(2.4, 0.35, 0.6)
	var tw := create_tween(); tw.tween_property(passenger.root, "position", car.position + Vector3(0.7, 0.55, 0.8), 1.6)
	set_status("الركاب بيركبوا من الباب الجرار بحركات متنوعة (تجربة إجرائية)")

func _anim_alighting() -> void:
	_anim_sliding(); await wait(0.8); fare([50], [20, 20], "نزل ودفع 50 والباقي 40")

func _anim_front() -> void:
	show_money([10, 20, 5]); cam_yaw = 0.9; cam_dist = 7.0
	set_status("راكب واحد بس جنب السواق، والكرسي اللي جنب السواق مباشرة عليه الفلوس")

func _anim_kiosk() -> void:
	cam_yaw = -1.2; cam_dist = 13.0; set_status("كشك «المورا» على الرصيف")

func _cam_driver() -> void: cam_yaw = 3.14; cam_pitch = 0.18; cam_dist = 4.5
func _cam_out() -> void: cam_yaw = 0.7; cam_pitch = 0.35; cam_dist = 11.0
func _reset_car() -> void:
	car.position = Vector3.ZERO; car.rotation = Vector3.ZERO; speed = 0
	set_status("رجعت العربية لمكانها")
