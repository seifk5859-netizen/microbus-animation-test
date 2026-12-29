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
var seated_passengers: Array = []
var kiosk_seller: Dictionary
var lineup_root: Node3D
var lineup_chars: Array = []
var lineup_idx := -1
var lineup_on := false
var cam_offset := Vector3.ZERO
var cam_mode := "chase"
var wheels: Array = []
var wheel_spin := 0.0
var steer_angle := 0.0
var steering_rim: Node3D
var steering_base := Transform3D.IDENTITY
var drive_buttons := {}
const AU3 := [
	["business_male_03", "Business Male 03"], ["male_adult_06", "Male Adult 06"],
	["male_adult_08", "Male Adult 08"], ["male_adult_09", "Male Adult 09"],
	["male_adult_14", "Male Adult 14"], ["male_adult_15", "Male Adult 15"],
	["police_male_01", "Police Male 01 (رجالي)"],
	["female_adult_01", "Female Adult 01"], ["female_adult_02", "Female Adult 02"],
	["female_adult_06", "Female Adult 06"], ["female_adult_10", "Female Adult 10"],
	["female_adult_13", "Female Adult 13"],
	["police_male_01_f", "Police Male 01 (نسخة تانية)"],
]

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

const CHAR_TEX := {"business_male_03":{"m020_head":"business_male_03_Business_Male_03_head.webp","m020_body":"business_male_03_Business_Male_03_body.webp","m020_opacity":"business_male_03_m020_opacity_color.webp"},"female_adult_01":{"f001_head":"female_adult_01_Female_Adult_01_head.webp","f001_opacity":"female_adult_01_Female_Adult_01_opacity.webp","f001_body":"female_adult_01_Female_Adult_01_body.webp"},"female_adult_02":{"f002_head":"female_adult_02_Female_Adult_02_head.webp","f002_body":"female_adult_02_Female_Adult_02_body.webp","f002_opacity":"female_adult_02_Female_Adult_02_opacity.webp"},"female_adult_06":{"f202_head":"female_adult_06_Female_Adult_06_head.webp","f202_opacity":"female_adult_06_Female_Adult_06_opacity.webp","f202_body":"female_adult_06_Female_Adult_06_body.webp"},"female_adult_10":{"f201_body":"female_adult_10_Female_Adult_10_body.webp","f201_head":"female_adult_10_Female_Adult_10_head.webp","f201_opacity":"female_adult_10_Female_Adult_10_opacity.webp"},"female_adult_13":{"f019_head":"female_adult_13_Female_Adult_13_head.webp","f019_opacity":"female_adult_13_Female_Adult_13_opacity.webp","f019_body":"female_adult_13_Female_Adult_13_body.webp"},"hero_male_adult_17":{"m022_head":"hero_male_adult_17_m022_head_color.webp","m022_body":"hero_male_adult_17_m022_body_color.webp"},"male_adult_06":{"m011_head":"male_adult_06_Male_Adult_06_head.webp","m011_body":"male_adult_06_Male_Adult_06_body.webp","m011_opacity":"male_adult_06_m011_opacity_color.webp"},"male_adult_08":{"m014_head":"male_adult_08_Male_Adult_08_head.webp","m014_body":"male_adult_08_Male_Adult_08_body.webp","m014_opacity":"male_adult_08_m014_opacity_color.webp"},"male_adult_09":{"m017_head":"male_adult_09_Male_Adult_09_head.webp","m017_opacity":"male_adult_09_m017_opacity_color.webp","m017_body":"male_adult_09_Male_Adult_09_body.webp"},"male_adult_14":{"m012_head":"male_adult_14_Male_Adult_14_head.webp","m012_body":"male_adult_14_Male_Adult_14_body.webp"},"male_adult_15":{"m204_head":"male_adult_15_Male_Adult_15_head.webp","m204_body":"male_adult_15_Male_Adult_15_body.webp"},"police_male_01":{"m220_head":"police_male_01_Police_Male_01_head.webp","m220_body":"police_male_01_Police_Male_01_body.webp","m220_equipment":"police_male_01_m220_equipment_color.webp","m220_pistol":"police_male_01_m220_pistol_color.webp"},"police_male_01_f":{"m220_head":"police_male_01_f_Police_Male_01_head.webp","m220_body":"police_male_01_f_Police_Male_01_body.webp","m220_equipment":"police_male_01_f_Police_Male_01_equipment.webp","m220_pistol":"police_male_01_f_m220_pistol_color.webp"}}
var _mat_cache := {}

func make_character(parent: Node, file: String, pos: Vector3, rot_y: float, pose: String) -> Dictionary:
	var root := Node3D.new(); root.position = pos; root.rotation_degrees.y = rot_y; parent.add_child(root)
	var inst = load("res://assets/chars/%s.glb" % file).instantiate(); root.add_child(inst)
	# textures stripped from GLB for size; re-apply 512px webp at runtime
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		for si in mi.mesh.get_surface_count():
			var mat: Material = mi.mesh.surface_get_material(si)
			if mat and CHAR_TEX.get(file, {}).has(mat.resource_name):
				var key: String = file + "/" + mat.resource_name
				if not _mat_cache.has(key):
					var m2: BaseMaterial3D = mat.duplicate()
					m2.albedo_texture = load("res://assets/chars/" + CHAR_TEX[file][mat.resource_name])
					if mat.resource_name.contains("opacity"):
						m2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						m2.cull_mode = BaseMaterial3D.CULL_DISABLED
					_mat_cache[key] = m2
				mi.set_surface_override_material(si, _mat_cache[key])
	var skels = inst.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = skels[0]
	var bones := {}; var rest := {}
	for i in sk.get_bone_count():
		bones[sk.get_bone_name(i)] = i
		rest[i] = sk.get_bone_pose_rotation(i)
	var person := {"root": root, "skel": sk, "bones": bones, "rest": rest, "file": file}
	pose_character(person, pose)
	return person

func aim(person: Dictionary, bone: String, child: String, dir: Vector3) -> void:
	var sk: Skeleton3D = person.skel
	sk.force_update_all_bone_transforms()
	var idx: int = person.bones[bone]; var cidx: int = person.bones[child]
	var cur := (sk.get_bone_global_pose(cidx).origin - sk.get_bone_global_pose(idx).origin).normalized()
	var target := dir.normalized()
	if cur.dot(target) > 0.9999: return
	var arc: Quaternion
	if cur.dot(target) < -0.9999:
		arc = Quaternion(cur.cross(Vector3.UP).normalized(), PI)
	else:
		arc = Quaternion(cur, target)
	var b := sk.get_bone_global_pose(idx).basis.orthonormalized()
	var parent_idx := sk.get_bone_parent(idx)
	var pb := Basis.IDENTITY
	if parent_idx >= 0: pb = sk.get_bone_global_pose(parent_idx).basis.orthonormalized()
	var q := (pb.inverse() * (Basis(arc) * b)).get_rotation_quaternion()
	sk.set_bone_pose_rotation(idx, q)
	sk.force_update_all_bone_transforms()

func pose_arms(person: Dictionary, lu: Vector3, lf: Vector3, ru: Vector3, rf: Vector3) -> void:
	aim(person, "Bip01 L UpperArm", "Bip01 L Forearm", lu)
	aim(person, "Bip01 L Forearm", "Bip01 L Hand", lf)
	aim(person, "Bip01 R UpperArm", "Bip01 R Forearm", ru)
	aim(person, "Bip01 R Forearm", "Bip01 R Hand", rf)

func pose_character(person: Dictionary, pose: String) -> void:
	var sk: Skeleton3D = person.skel
	for i in sk.get_bone_count(): sk.set_bone_pose_rotation(i, person.rest[i])
	if pose == "driver" or pose == "seated":
		for side in ["L", "R"]:
			var sx := 0.10 if side == "L" else -0.10
			aim(person, "Bip01 %s Thigh" % side, "Bip01 %s Calf" % side, Vector3(sx, -0.18, 1.0))
			aim(person, "Bip01 %s Calf" % side, "Bip01 %s Foot" % side, Vector3(sx * 0.4, -1.0, 0.10))
	if pose == "driver":
		pose_arms(person, Vector3(-0.12, -0.38, 1), Vector3(0.05, 0.14, 1), Vector3(0.12, -0.38, 1), Vector3(-0.05, 0.14, 1))
	elif pose == "seated":
		pose_arms(person, Vector3(0.28, -1, 0.18), Vector3(-0.15, -0.30, 1), Vector3(-0.28, -1, 0.18), Vector3(0.15, -0.30, 1))
	else: # standing
		pose_arms(person, Vector3(0.20, -1, 0.06), Vector3(-0.06, -0.90, 0.40), Vector3(-0.20, -1, 0.06), Vector3(0.06, -0.90, 0.40))

func tween_arm_dirs(person: Dictionary, side: String, upper: Vector3, fore: Vector3, dur := 0.7) -> Tween:
	var sk: Skeleton3D = person.skel
	var ui: int = person.bones["Bip01 %s UpperArm" % side]
	var fi: int = person.bones["Bip01 %s Forearm" % side]
	var start_u := sk.get_bone_pose_rotation(ui); var start_f := sk.get_bone_pose_rotation(fi)
	aim(person, "Bip01 %s UpperArm" % side, "Bip01 %s Forearm" % side, upper)
	aim(person, "Bip01 %s Forearm" % side, "Bip01 %s Hand" % side, fore)
	var end_u := sk.get_bone_pose_rotation(ui); var end_f := sk.get_bone_pose_rotation(fi)
	sk.set_bone_pose_rotation(ui, start_u); sk.set_bone_pose_rotation(fi, start_f)
	var tw := create_tween()
	tw.tween_method(func(t: float):
		sk.set_bone_pose_rotation(ui, start_u.slerp(end_u, t))
		sk.set_bone_pose_rotation(fi, start_f.slerp(end_f, t)), 0.0, 1.0, dur)
	return tw

func attach_to_hand(person: Dictionary, side: String, node: Node3D) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = "Bip01 %s Hand" % side
	person.skel.add_child(att); att.add_child(node)
	node.position = Vector3(0, 0.10, 0.02)

func _ready() -> void:
	Engine.max_fps = 30
	Engine.physics_ticks_per_second = 30
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.2; sun.shadow_enabled = false; add_child(sun)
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
	steering_rim = car_inst.find_child("sw_steer_rim", true, false)
	if steering_rim: steering_base = steering_rim.transform
	_build_wheels()
	# speakers / pack / key props (AU4 assets, placed approx in cabin; labelled test)
	_add_glb("res://assets/speakers.glb", Vector3(0, -0.09, 0.33), 0.01) # board centre lands rear cabin
	_add_glb("res://assets/pack.glb", Vector3(0.05, 1.02, 1.62), 1.0)
	key_node = _add_glb("res://assets/key.glb", Vector3(0.42, 0.92, 1.52), 0.6)
	money_node = Node3D.new(); money_node.position = Vector3(0.0, 0.78, 1.05); car.add_child(money_node)
	# real Rocketbox characters (hero driver + AU3 Egyptian-clothed)
	driver = make_character(car, "hero_male_adult_17", Vector3(0.45, -0.12, 1.02), 0, "driver")
	# driver cap (hero wears a cap) attached to head bone
	var hatt := BoneAttachment3D.new(); hatt.bone_name = "Bip01 Head"; driver.skel.add_child(hatt)
	var crown := sphere(hatt, Vector3(0, 0.16, 0.01), 0.115, Color(0.48, 0.50, 0.54)); crown.scale = Vector3(1, 0.62, 1.05)
	var brim := box(hatt, Vector3(0, 0.115, 0.16), Vector3(0.17, 0.018, 0.13), Color(0.42, 0.44, 0.48))
	brim.rotation_degrees.x = 8
	front_passenger = make_character(car, "male_adult_06", Vector3(-0.60, -0.12, 1.02), 0, "seated")
	var back_files := ["female_adult_01", "male_adult_14", "female_adult_06", "business_male_03"]
	var back_pos := [Vector3(-0.52, -0.12, 0.15), Vector3(0.52, -0.12, 0.15), Vector3(-0.52, -0.12, -0.75), Vector3(0.52, -0.12, -0.75)]
	for i in back_files.size():
		seated_passengers.append(make_character(car, back_files[i], back_pos[i], 0, "seated"))
	passenger = make_character(self, "male_adult_09", Vector3(2.0, 0, 1.05), -90, "standing")
	kiosk_seller = make_character(self, "male_adult_15", Vector3(7.95, 0.18, -6), -90, "standing")
	lineup_root = Node3D.new(); add_child(lineup_root); lineup_root.visible = false
	# cigarette in driver LEFT hand (window side), lighter in right
	cig = box(self, Vector3.ZERO, Vector3(0.012, 0.012, 0.09), Color.WHITE); cig.visible = false
	remove_child(cig); attach_to_hand(driver, "L", cig)
	lighter = box(self, Vector3.ZERO, Vector3(0.035, 0.07, 0.02), Color(0.8, 0.15, 0.15)); lighter.visible = false
	remove_child(lighter); attach_to_hand(driver, "R", lighter)
	smoke = CPUParticles3D.new(); smoke.amount = 18; smoke.lifetime = 1.6; smoke.emitting = false
	smoke.direction = Vector3(0, 1, -0.4); smoke.spread = 18; smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.7; smoke.scale_amount_min = 0.03; smoke.scale_amount_max = 0.09
	smoke.position = Vector3(0.58, 1.55, 1.28); car.add_child(smoke)
	cam = Camera3D.new(); cam.fov = 62; cam.near = 0.03; add_child(cam)
	_build_ui()
	set_status("جاهز يسطا: دوّر بالمفتاح واسوق، واسحب للكاميرا الحرة.")

func _build_wheels() -> void:
	# Static wheels are merged into body meshes in car.glb; overlay exact-size
	# rotating wheels (r=0.363m from measured AABB) just outboard to cover them.
	for spec in [[0.86, 1.32, true], [-0.86, 1.32, true], [0.86, -1.27, false], [-0.86, -1.27, false]]:
		var pivot := Node3D.new(); pivot.position = Vector3(spec[0], 0.363, spec[1]); car.add_child(pivot)
		var spinner := Node3D.new(); pivot.add_child(spinner)
		var tire := MeshInstance3D.new(); var tm := CylinderMesh.new()
		tm.top_radius = 0.363; tm.bottom_radius = 0.363; tm.height = 0.24; tm.radial_segments = 28
		tire.mesh = tm; tire.material_override = mat(Color(0.05,0.05,0.06), 0.95)
		tire.rotation_degrees.z = 90; spinner.add_child(tire)
		var side := 1.0 if spec[0] > 0 else -1.0
		var hub := MeshInstance3D.new(); var hm := CylinderMesh.new()
		hm.top_radius = 0.20; hm.bottom_radius = 0.20; hm.height = 0.255; hm.radial_segments = 20
		hub.mesh = hm; hub.material_override = mat(Color(0.72,0.74,0.76), 0.35)
		hub.rotation_degrees.z = 90; spinner.add_child(hub)
		for i in 5:
			var spoke := box(spinner, Vector3(side*0.135, 0, 0), Vector3(0.03, 0.34, 0.075), Color(0.25,0.26,0.28))
			spoke.rotation_degrees.x = i * 72.0
			spoke.position = Vector3(side*0.135, sin(deg_to_rad(i*72.0))*0.0, 0)
		var cap := sphere(spinner, Vector3(side*0.14,0,0), 0.055, Color(0.15,0.15,0.16))
		wheels.append({"pivot": pivot, "spinner": spinner, "front": spec[2]})

func _add_glb(path: String, pos: Vector3, s: float) -> Node3D:
	var sc: PackedScene = load(path); var inst = sc.instantiate()
	inst.position = pos; inst.scale = Vector3.ONE * s; car.add_child(inst); return inst

func _build_road() -> void:
	box(self, Vector3(0, -0.06, 0), Vector3(300, 0.1, 300), Color(0.76, 0.68, 0.52))
	box(self, Vector3(0, 0.0, 0), Vector3(9, 0.04, 400), Color(0.16, 0.16, 0.17))
	box(self, Vector3(-4.3, 0.03, 0), Vector3(0.15, 0.01, 400), Color.WHITE)
	box(self, Vector3(4.3, 0.03, 0), Vector3(0.15, 0.01, 400), Color.WHITE)
	box(self, Vector3(-6.2, 0.09, 0), Vector3(3.4, 0.18, 400), Color(0.62, 0.6, 0.56))
	box(self, Vector3(6.2, 0.09, 0), Vector3(3.4, 0.18, 400), Color(0.62, 0.6, 0.56))
	# dashes + poles as MultiMesh: 2 draw calls instead of ~200
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new(); bm.size = Vector3(0.18, 0.01, 2.6); bm.material = mat(Color(0.95, 0.9, 0.7))
	mm.mesh = bm; mm.instance_count = 61
	for i in 61: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0.03, (i - 30) * 6.0)))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; add_child(mmi)
	var pm := MultiMesh.new(); pm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new(); cm.top_radius = 0.06; cm.bottom_radius = 0.06; cm.height = 5.2; cm.radial_segments = 6
	cm.material = mat(Color(0.35, 0.35, 0.38)); pm.mesh = cm; pm.instance_count = 13
	for i in 13: pm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-5.2, 2.6, (i - 6) * 28.0)))
	var pmi := MultiMeshInstance3D.new(); pmi.multimesh = pm; add_child(pmi)

func _build_kiosk() -> void:
	# exact AU4 «كشك المورا» model (sign/awning/shelves/fridge), not simplified boxes
	var inst = load("res://assets/kiosk_almora.glb").instantiate()
	inst.position = Vector3(7.6, 0.18, -6); inst.rotation_degrees.y = -90
	add_child(inst)

func set_status(t: String) -> void:
	if status: status.text = t

func _build_ui() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var font: Font = load("res://arabic.ttf")
	var theme := Theme.new(); theme.default_font = font; theme.default_font_size = 20
	var top := PanelContainer.new(); top.theme = theme; top.set_anchors_preset(Control.PRESET_TOP_WIDE); layer.add_child(top)
	var tv := VBoxContainer.new(); top.add_child(tv)
	var title := Label.new(); title.text = "ميكروباص مصر — تجربة الأنيميشن"
	title.add_theme_font_size_override("font_size", 22); title.layout_direction = Control.LAYOUT_DIRECTION_RTL; tv.add_child(title)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; status.layout_direction = Control.LAYOUT_DIRECTION_RTL; status.add_theme_font_size_override("font_size", 20); tv.add_child(status)
	speed_label = Label.new(); speed_label.layout_direction = Control.LAYOUT_DIRECTION_RTL; tv.add_child(speed_label)
	var scroll := ScrollContainer.new(); scroll.theme = theme
	scroll.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	var vp := get_viewport().get_visible_rect().size
	var panel_w: float = clamp(vp.x * 0.52, 230.0, 330.0)
	scroll.offset_top = 150; scroll.offset_right = panel_w; scroll.offset_bottom = -100; layer.add_child(scroll)
	var vb := VBoxContainer.new(); vb.custom_minimum_size.x = panel_w - 14; scroll.add_child(vb)
	var toggle := Button.new(); toggle.theme = theme; toggle.text = "الأزرار"
	toggle.set_anchors_preset(Control.PRESET_TOP_LEFT); toggle.position = Vector2(6, 104)
	toggle.custom_minimum_size = Vector2(120, 48); layer.add_child(toggle)
	toggle.pressed.connect(func(): scroll.visible = not scroll.visible)
	var defs := [
		[" حط المفتاح ودوّر", "_anim_ignition"], [" بطّل وشيل المفتاح", "_anim_ignition_off"],
		[" زجاج السواق ينزل", "_anim_window_down"], [" زجاج السواق يطلع", "_anim_window_up"],
		[" زجاج الراكب ينزل ويطلع", "_anim_window_pass"],
		[" خد سيجارة من العلبة (20)", "_anim_pack"], [" ولّع واشفط وانفخ", "_anim_smoke"],
		[" أجرة 10 بالظبط", "_anim_fare10"], [" دفع 20 والباقي 10", "_anim_fare20"],
		[" دفع 50 والباقي 40", "_anim_fare50"], [" دفع 100 والباقي 90", "_anim_fare100"],
		[" دفع 5+5", "_anim_fare55"], ["✋ مسكات الفلوس كلها", "_anim_money_grips"],
		[" كاسيت: راديو وأغاني وصوت", "_anim_cassette"], [" عدة الصوت ورا", "_anim_speakers"],
		[" باب السواق من بره", "_anim_driver_door_out"], [" باب السواق من جوه", "_anim_driver_door_in"],
		[" باب الركاب الجرار", "_anim_sliding"], [" ركوب الركاب", "_anim_boarding"],
		[" نزول ودفع عند الشباك", "_anim_alighting"], [" راكب أمامي واحد + فلوس", "_anim_front"],
		[" كشك المورا", "_anim_kiosk"],
		[" كل الشخصيات الـ13", "_anim_lineup"], [" الشخصية اللي بعدها", "_anim_lineup_next"], [" كاميرا مطاردة ورا", "_cam_chase"], [" كاميرا جوه عين السواق", "_cam_driver"],
		[" كاميرا جنب السواق", "_cam_beside"], [" كاميرا جوه ورا", "_cam_cabin"],
		[" كاميرا بره قدام", "_cam_front"], [" كاميرا فوق", "_cam_top"],
		[" كاميرا حرة + زوم", "_cam_free"], [" زوم +", "_zoom_in"], [" زوم -", "_zoom_out"],
		[" رجّع العربية", "_reset_car"],
	]
	for d in defs:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size.y = 52; b.layout_direction = Control.LAYOUT_DIRECTION_RTL
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(Callable(self, d[1])); vb.add_child(b)
	# touch driving
	var drive := HBoxContainer.new(); drive.theme = theme; drive.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	drive.offset_left = -430; drive.offset_top = -120; drive.offset_right = -8; drive.offset_bottom = -8
	layer.add_child(drive)
	for d in [["◀", "left"], ["▶", "right"], ["فرامل", "brake"], ["بنزين", "gas"]]:
		var b := Button.new(); b.text = d[0]; b.custom_minimum_size = Vector2(100, 104); b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)
		var key: String = d[1]; drive_buttons[key] = b
		b.button_down.connect(func(): touch[key] = true; b.modulate = Color(1.4,1.4,1.4))
		b.button_up.connect(func(): touch[key] = false; b.modulate = Color.WHITE)
		drive.add_child(b)

func step_driving(delta: float, gas: bool, brake: bool, left: bool, right: bool) -> void:
	if gas and not engine_on:
		engine_on = true; set_status("دارت تلقائي مع البنزين ✅")
	if gas:
		speed = min(speed + (7.5 if speed >= 0 else 12.0) * delta, 26.0)
	elif brake:
		speed = max(speed - (13.0 if speed > 0.2 else 5.0) * delta, -7.0)
	else:
		speed = move_toward(speed, 0.0, 2.2 * delta)
	var steer_target := ((1.0 if left else 0.0) - (1.0 if right else 0.0)) * 0.55
	steer_angle = move_toward(steer_angle, steer_target, 2.4 * delta)
	steer = steer_angle
	if abs(speed) > 0.02:
		# bicycle model: wheelbase 2.59m (measured axle z 1.32 / -1.27)
		car.rotation.y += speed / 2.59 * tan(steer_angle) * delta
		car.position += car.transform.basis.z * speed * delta
		car.position.x = clamp(car.position.x, -80, 80)
		car.position.z = clamp(car.position.z, -185, 185)
	wheel_spin += speed / 0.363 * delta
	for w in wheels:
		w.spinner.rotation.x = wheel_spin
		if w.front: w.pivot.rotation.y = steer_angle
	if steering_rim:
		steering_rim.transform = steering_base
		steering_rim.rotate_object_local(Vector3(0,0,1), -steer_angle * 2.2)

func _process(delta: float) -> void:
	var gas = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or touch.gas
	var brake = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or touch.brake
	var left = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or touch.left
	var right = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or touch.right
	step_driving(delta, gas, brake, left, right)
	if speed_label: speed_label.text = "السرعة %d كم/س — المحرك %s — السجاير %d" % [int(abs(speed) * 3.6), "شغال" if engine_on else "مطفي", pack_count]
	_update_camera(delta)

func _update_camera(_delta: float) -> void:
	var fwd := car.transform.basis.z; var rgt := car.transform.basis.x
	match cam_mode:
		"driver":
			cam.position = car.position + rgt*0.45 + Vector3(0,1.56,0) + fwd*1.38
			cam.look_at(cam.position + fwd*10 + Vector3(0,-0.4,0))
		"beside":
			cam.position = car.position + rgt*-0.20 + Vector3(0,1.58,0) + fwd*0.85
			cam.look_at(cam.position + fwd*10 + rgt*0.8 + Vector3(0,-0.5,0))
		"cabin":
			cam.position = car.position + Vector3(0,1.62,0) + fwd*-1.55
			cam.look_at(cam.position + fwd*10 + Vector3(0,-0.7,0))
		"chase":
			var want := car.position - fwd*10.5 + Vector3(0,4.2,0)
			cam.position = cam.position.lerp(want, 0.12) if cam.position.length() > 0.1 else want
			cam.look_at(car.position + fwd*6 + Vector3(0,1.2,0))
		"front":
			cam.position = car.position + fwd*9 + rgt*5 + Vector3(0,3.0,0)
			cam.look_at(car.position + Vector3(0,1.1,0))
		"top":
			cam.position = car.position + Vector3(0,24,0) - fwd*2
			cam.look_at(car.position, fwd)
		_: # free orbit + zoom, follows car
			var target := car.position + cam_offset + Vector3(0, 1.3, 0)
			cam.position = target + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
			cam.look_at(target)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT: dragging = event.pressed
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: cam_mode = "free"; cam_dist = clamp(cam_dist - 1.0, 3.0, 32.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: cam_mode = "free"; cam_dist = clamp(cam_dist + 1.0, 3.0, 32.0)
	if event is InputEventMouseMotion and dragging:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, -0.1, 1.25)
	if event is InputEventMagnifyGesture:
		cam_mode = "free"; cam_dist = clamp(cam_dist / event.factor, 3.0, 32.0)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		var modes := ["chase","driver","beside","cabin","front","top","free"]
		cam_mode = modes[(modes.find(cam_mode) + 1) % modes.size()]; set_status("كاميرا: " + cam_mode)
	if event is InputEventScreenDrag:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, -0.1, 1.25)

func wait(t: float) -> void: await get_tree().create_timer(t).timeout

func _anim_ignition() -> void:
	if busy: return; busy = true
	set_status("المفتاح بيخش ويلف… وبعدها الزجاج ينزل لوحده")
	await tween_arm_dirs(driver, "R", Vector3(0.10, -0.30, 1), Vector3(0, 0.05, 1)).finished
	if key_node:
		var tw := create_tween()
		tw.tween_property(key_node, "position:z", key_node.position.z + 0.12, 0.5)
		tw.tween_property(key_node, "rotation_degrees:z", 55.0, 0.6)
		await tw.finished
	engine_on = true; set_status("العربية دارت ✅ الزجاج بينزل لوحده لأكتر من النص")
	_anim_window_down(); busy = false

func _anim_ignition_off() -> void:
	engine_on = false; speed = 0
	if key_node:
		var tw := create_tween()
		tw.tween_property(key_node, "rotation_degrees:z", 0.0, 0.5)
		tw.tween_property(key_node, "position:z", key_node.position.z - 0.12, 0.5)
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
	tween_arm_dirs(driver, "R", Vector3(0.20, -0.35, 1), Vector3(-0.20, 0.25, 1))
	set_status("خد سيجارة من العلبة اللي نايمة على التابلوه، فاضل %d من 20" % pack_count)

func _anim_smoke() -> void:
	if busy: return; busy = true; cig.visible = true; lighter.visible = true
	set_status("السيجارة في البوق، بيولّع بالولاعة وهي في بوقه…")
	await tween_arm_dirs(driver, "L", Vector3(-0.45, -0.75, 0.55), Vector3(-0.55, 0.90, 0.30)).finished
	await tween_arm_dirs(driver, "R", Vector3(0.45, -0.75, 0.55), Vector3(0.55, 0.90, 0.30)).finished
	smoke.emitting = true; set_status("بيشفط… الجمرة مولعة")
	await wait(1.4)
	set_status("إيده راحت تستريح على الشباك متنية لجوه وبينفخ")
	await tween_arm_dirs(driver, "R", Vector3(0.12, -0.38, 1), Vector3(-0.05, 0.14, 1)).finished
	await tween_arm_dirs(driver, "L", Vector3(1.0, -0.20, 0.15), Vector3(-0.55, 0.50, 0.35)).finished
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
	passenger.root.position = Vector3(2.0, 0, 1.05) + car.position
	passenger.root.rotation_degrees.y = -90; pose_character(passenger, "standing")
	show_money(pay); set_status(label + " — الزبون واقف عند شباك السواق وبيمد إيده")
	await tween_arm_dirs(passenger, "L", Vector3(0.15, -0.15, 1), Vector3(0, -0.05, 1)).finished
	await tween_arm_dirs(driver, "L", Vector3(0.90, -0.25, 0.45), Vector3(0.95, 0, 0.30)).finished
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
	tween_arm_dirs(driver, "R", Vector3(0.30, -0.50, 0.80), Vector3(0.10, 0.75, 0.55))
	tween_arm_dirs(passenger, "L", Vector3(-0.30, -0.50, 0.80), Vector3(-0.10, 0.75, 0.55))
	set_status("كل العملات: 5 و10 و20 و50 و100 من ملفك، مسكة صوابع حوالين الورقة")

func _anim_cassette() -> void:
	set_status("إيد السواق على الكاسيت: راديو… أغاني… تقليب… وبتلف بكرة الصوت وترجع للدريكسيون")
	tween_arm_dirs(driver, "R", Vector3(0.15, -0.40, 1), Vector3(0, 0.10, 1))

func _anim_speakers() -> void:
	cam_offset = Vector3.ZERO; cam_yaw = 0.3; cam_pitch = 0.45; cam_dist = 8.0
	set_status("عدة الصوت ورا: لوح 2 دائري + 4 بيضاوي وبازوكا، من غير تداخل في الكرسي")

func _anim_driver_door_out() -> void:
	set_status("فتح باب السواق من المقبض بره وركوب (إجرائي للتجربة)")
	tween_arm_dirs(driver, "L", Vector3(1.0, -0.35, 0.30), Vector3(0.70, -0.20, 0.60))
func _anim_driver_door_in() -> void:
	set_status("قفل باب السواق من المقبض جوه (إجرائي للتجربة)")
	tween_arm_dirs(driver, "L", Vector3(1.0, -0.35, 0.30), Vector3(-0.40, 0.30, 0.70))

func _anim_sliding() -> void:
	if sliding_door:
		var target := sliding_x + 85.0 if abs(sliding_door.position.x - sliding_x) < 0.05 else sliding_x
		create_tween().tween_property(sliding_door, "position:x", target, 1.1)
	set_status("باب الركاب الجرار بيفتح ويقفل")

func _anim_boarding() -> void:
	_anim_sliding()
	passenger.root.position = car.position + Vector3(-2.4, 0, -0.2)
	passenger.root.rotation_degrees.y = 90; pose_character(passenger, "standing")
	var tw := create_tween(); tw.tween_property(passenger.root, "position", car.position + Vector3(-1.35, 0, -0.2), 1.2)
	tw.tween_callback(func():
		passenger.root.position = car.position + Vector3(0.0, -0.12, -0.35)
		passenger.root.rotation_degrees.y = 0; pose_character(passenger, "seated"))
	set_status("الركاب بيركبوا من الباب الجرار بحركات متنوعة (تجربة إجرائية)")

func _anim_alighting() -> void:
	_anim_sliding(); await wait(0.8); fare([50], [20, 20], "نزل ودفع 50 والباقي 40")

func _anim_front() -> void:
	show_money([10, 20, 5]); cam_yaw = 0.9; cam_dist = 7.0
	set_status("راكب واحد بس جنب السواق، والكرسي اللي جنب السواق مباشرة عليه الفلوس")

func _anim_kiosk() -> void:
	cam_offset = Vector3(7.5, 0, -6) - car.position; cam_yaw = -1.57; cam_pitch = 0.22; cam_dist = 6.0
	tween_arm_dirs(kiosk_seller, "R", Vector3(-0.30, -0.45, 0.85), Vector3(-0.10, 0.55, 0.60))
	set_status("كشك المورا والبائع واقف ورا الكاونتر")

func _anim_lineup() -> void:
	if lineup_chars.is_empty():
		set_status("بيحمّل الشخصيات الـ13…")
		for i in AU3.size():
			var ch = make_character(lineup_root, AU3[i][0], Vector3(-6.8, 0, -7.2 + i * 1.2), 90, "standing")
			var lab := Label3D.new(); lab.text = AU3[i][1]; lab.font_size = 48; lab.pixel_size = 0.0016
			lab.position = Vector3(0, 2.05, 0); lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lab.modulate = Color.WHITE; lab.outline_size = 10; ch.root.add_child(lab)
			lineup_chars.append(ch)
	lineup_on = not lineup_on
	lineup_root.visible = lineup_on
	if lineup_on:
		cam_offset = Vector3(-6.8, 0, 0) - car.position; cam_yaw = 1.57; cam_pitch = 0.28; cam_dist = 15.0
		set_status("كل الشخصيات الـ13 AU3 واقفين صف واحد على الرصيف (الظابط موجود بنسختين من الملفات)")
	else:
		_cam_out(); set_status("خفيت صف الشخصيات")

func _anim_lineup_next() -> void:
	if not lineup_on: _anim_lineup()
	lineup_idx = (lineup_idx + 1) % AU3.size()
	var ch: Dictionary = lineup_chars[lineup_idx]
	cam_offset = ch.root.position - car.position; cam_yaw = 1.57; cam_pitch = 0.18; cam_dist = 3.4
	set_status("شخصية %d من 13: %s" % [lineup_idx + 1, AU3[lineup_idx][1]])

func _cam_chase() -> void: cam_mode = "chase"; set_status("كاميرا مطاردة ورا العربية")
func _cam_driver() -> void: cam_mode = "driver"; set_status("كاميرا جوه من عين السواق")
func _cam_beside() -> void: cam_mode = "beside"; set_status("كاميرا جنب السواق")
func _cam_cabin() -> void: cam_mode = "cabin"; set_status("كاميرا جوه من ورا")
func _cam_front() -> void: cam_mode = "front"; set_status("كاميرا خارجية قدام")
func _cam_top() -> void: cam_mode = "top"; set_status("كاميرا من فوق")
func _cam_free() -> void: cam_mode = "free"; cam_offset = Vector3.ZERO; set_status("كاميرا حرة: اسحب للف، وقرّب بصابعين أو عجلة الماوس للزوم")
func _cam_out() -> void: _cam_chase()
func _zoom_in() -> void: cam_mode = "free"; cam_dist = clamp(cam_dist - 2.0, 3.0, 32.0)
func _zoom_out() -> void: cam_mode = "free"; cam_dist = clamp(cam_dist + 2.0, 3.0, 32.0)
func _reset_car() -> void:
	car.position = Vector3.ZERO; car.rotation = Vector3.ZERO; speed = 0
	set_status("رجعت العربية لمكانها")
