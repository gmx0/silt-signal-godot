extends Node3D

const CYAN = Color("#7cf5e2")
const AMBER = Color("#ffbe61")
const CORAL = Color("#fd7188")
const SHIFT = 14.0
var pilot: Node3D
var cam: Camera3D
var overlay: PanelContainer
var overlay_title: Label
var overlay_body: Label
var info: Label
var banner: Label
var hp_bar: ProgressBar
var enemies: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var phase := "lobby"
var wave := 1
var hp := 100.0
var left := SHIFT
var shot := 0.0
var spawn := 0.0
var interval := 0.53
var radius := 7.0
var force := 1
var cooldown := 0.0
var dash := 0.0
var invul := 0.0
var serial := 0
var kills := 0
var move_dir := Vector3.FORWARD
var elapsed := 0.0

func solid(tone: Color, glow := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tone
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if glow:
		mat.emission_enabled = true
		mat.emission = tone
	return mat

func shape(parent: Node3D, mesh: Mesh, at: Vector3, tone: Color, glow := false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = solid(tone, glow)
	item.position = at
	parent.add_child(item)
	return item

func box(parent: Node3D, size: Vector3, at: Vector3, tone: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return shape(parent,m,at,tone)

func _ready() -> void:
	build_world()
	build_hud()
	refresh()

func build_world() -> void:
	box(self,Vector3(23,0.2,23),Vector3(0,-0.2,0),Color("#0a2028"))
	for x in range(-10,11,2):
		for z in range(-10,11,2):
			box(self,Vector3(1.96,0.04,1.96),Vector3(x,-0.095,z),
				Color("#183840") if (x+z)%4 == 0 else Color("#15323a"))
	for s in [-1,1]:
		box(self,Vector3(22,0.24,0.22),Vector3(0,0,11*s),Color("#167478"))
		box(self,Vector3(0.22,0.24,22),Vector3(11*s,0,0),Color("#167478"))
		for t in [-1,1]:
			var point := Vector3(11*s,0,11*t)
			box(self,Vector3(0.65,2.3,0.65),point+Vector3.UP,Color("#204e57"))
			box(self,Vector3(0.7,0.24,0.7),point+2.3*Vector3.UP,AMBER)
	for i in range(16):
		var a := TAU*i/16.0
		var slab := box(self,Vector3(0.46,0.025,0.14),Vector3(sin(a)*2.5,-0.055,cos(a)*2.5),Color("#378e8d"))
		slab.rotation.y = a
	pilot = Node3D.new()
	add_child(pilot)
	var body := CapsuleMesh.new()
	body.radius = 0.34
	body.height = 1.20
	shape(pilot,body,Vector3(0,0.68,0),Color("#3ac7be"))
	box(pilot,Vector3(0.56,0.17,0.42),Vector3(0,1.02,-0.16),Color("#d0fff0"))
	box(pilot,Vector3(0.22,0.48,0.24),Vector3(0,0.61,0.27),Color("#edb65a"))
	cam = Camera3D.new()
	cam.fov = 67
	add_child(cam)
	update_camera(1.0)

func label(text: String, pixels: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",pixels)
	l.add_theme_color_override("font_color",color)
	return l

func build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var top := PanelContainer.new()
	layer.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 16
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.025,0.073,0.09,0.97)
	back.set_corner_radius_all(11)
	back.content_margin_left = 18
	back.content_margin_right = 18
	back.content_margin_top = 10
	back.content_margin_bottom = 10
	top.add_theme_stylebox_override("panel",back)
	var hud := VBoxContainer.new()
	top.add_child(hud)
	info = label("",22,CYAN)
	hud.add_child(info)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(0,10)
	hp_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = CYAN
	hp_bar.add_theme_stylebox_override("fill",fill)
	hud.add_child(hp_bar)
	banner = label("WASD / arrows  Move     SPACE  Dash     Auto pulse targets the nearest attacker     R  Reset",17,Color("#d5e8e7"))
	layer.add_child(banner)
	banner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	banner.offset_bottom = -16
	banner.offset_top = -52
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay = PanelContainer.new()
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.offset_left = -285
	overlay.offset_right = 285
	overlay.offset_top = -104
	overlay.offset_bottom = 104
	overlay.add_theme_stylebox_override("panel",back)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay.add_child(stack)
	overlay_title = label("",44,CYAN)
	stack.add_child(overlay_title)
	overlay_body = label("",21,Color("#d5e8e7"))
	overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(overlay_body)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_ENTER:
			if phase == "lobby":
				restart()
		KEY_R: restart()
		KEY_SPACE:
			if phase == "run" and cooldown <= 0:
				var direction := movement()
				if direction != Vector3.ZERO:
					move_dir = direction
				dash = 0.24
				invul = 0.32
				cooldown = 2.2
		KEY_1, KEY_2, KEY_3:
			if phase == "pick":
				choose(event.keycode - KEY_0)

func movement() -> Vector3:
	return Vector3(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		0,
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	).normalized()

func restart() -> void:
	clean_field()
	phase = "run"
	wave = 1
	hp = 100
	interval = 0.53
	radius = 7
	force = 1
	dash = 0
	invul = 0
	cooldown = 0
	serial = 0
	kills = 0
	elapsed = 0
	pilot.position = Vector3.ZERO
	pilot.rotation = Vector3.ZERO
	move_dir = Vector3.FORWARD
	update_camera(1.0)
	start_wave()
	refresh()

func clean_field() -> void:
	for e in enemies:
		e.node.queue_free()
	enemies.clear()
	for fx in effects:
		fx.node.queue_free()
	effects.clear()

func start_wave() -> void:
	phase = "run"
	left = SHIFT
	spawn = 0.24
	shot = 0.06

func choose(choice: int) -> void:
	match choice:
		1: interval *= 0.70
		2: force += 1; radius += 0.65
		3: hp = minf(100,hp+48)
	wave += 1
	start_wave()
	refresh()

func update_camera(delta: float) -> void:
	var origin := pilot.position
	cam.position = cam.position.lerp(origin + Vector3(0,3.35,5.4),minf(1,delta*11))
	cam.look_at(origin + Vector3(0,0.68,-2.8))

func _physics_process(delta: float) -> void:
	if phase != "run":
		return
	step(delta,movement())
	refresh()

func step(dt: float, direction: Vector3) -> void:
	elapsed += dt
	cooldown = maxf(0,cooldown-dt)
	invul = maxf(0,invul-dt)
	if dash > 0:
		dash -= dt
		direction = move_dir
	elif direction != Vector3.ZERO:
		move_dir = direction
	if direction != Vector3.ZERO:
		pilot.position += direction*(12.7 if dash>0 else 5.65)*dt
		pilot.position.x = clampf(pilot.position.x,-10.5,10.5)
		pilot.position.z = clampf(pilot.position.z,-10.5,10.5)
		pilot.rotation.y = atan2(-direction.x,-direction.z)
	update_camera(dt)
	spawn -= dt
	if spawn <= 0 and enemies.size() < 42:
		spawn_enemy()
		spawn = 0.85 - 0.17*wave
	shot -= dt
	if shot <= 0:
		fire()
		shot = interval
	for e in enemies:
		var foe: Node3D = e.node
		var offset := pilot.position - foe.position
		foe.position += offset.normalized()*float(e.speed)*dt
		if offset.length_squared() < 0.72 and invul <= 0:
			hp = maxf(0,hp - float(e.hurt))
			invul = 0.34
	for i in range(effects.size()-1,-1,-1):
		effects[i].ttl -= dt
		if effects[i].ttl <= 0:
			effects[i].node.queue_free()
			effects.remove_at(i)
	if hp <= 0:
		phase = "lost"
		return
	left -= dt
	if left <= 0:
		clean_field()
		phase = "won" if wave == 3 else "pick"

func spawn_enemy() -> void:
	serial += 1
	var angle := float(serial)*2.399963
	var from := pilot.position + Vector3(cos(angle),0,sin(angle))*8.8
	from.x = clampf(from.x,-10.4,10.4)
	from.z = clampf(from.z,-10.4,10.4)
	if from.distance_to(pilot.position) < 6:
		from = pilot.position.move_toward(Vector3.ZERO,6.4)
		if from.distance_to(pilot.position) < 6:
			from = Vector3(-9,0,0)
	var foe := Node3D.new()
	add_child(foe)
	foe.position = from
	var heavy := serial % (6 - wave) == 0
	var m := SphereMesh.new()
	m.radial_segments = 10
	m.rings = 5
	m.radius = 0.49 if heavy else 0.32
	m.height = 1.0 if heavy else 0.62
	shape(foe,m,Vector3.UP*m.radius,AMBER if heavy else CORAL)
	box(foe,Vector3(0.26,0.07,0.67),Vector3.UP*m.radius,Color("#421f32"))
	enemies.append({"node":foe,"hp":3 if heavy else 1,
		"speed":(2.05 if heavy else 2.85)+0.18*wave,"hurt":18 if heavy else 10})

func fire() -> void:
	var index := -1
	var best := radius*radius
	for i in enemies.size():
		var dist := pilot.position.distance_squared_to(enemies[i].node.position)
		if dist < best:
			best = dist
			index = i
	if index < 0:
		return
	var target: Node3D = enemies[index].node
	var a := pilot.position + Vector3(0,0.75,0)
	var b := target.position + Vector3(0,0.48,0)
	var beam := box(self,Vector3(0.09,0.09,a.distance_to(b)),(a+b)*0.5,CYAN)
	beam.look_at(b)
	effects.append({"node":beam,"ttl":0.13})
	enemies[index].hp -= force
	if enemies[index].hp <= 0:
		kills += 1
		target.queue_free()
		enemies.remove_at(index)

func refresh() -> void:
	hp_bar.value = hp
	info.text = "SILT SIGNAL    /    SURGE %d / 3       %02ds       SUIT %03d       DASH %s       CLEARED %02d" % [
		wave,maxi(0,ceili(left)),roundi(hp),"READY" if cooldown <= 0 else "%.1fs"%cooldown,kills]
	overlay.visible = phase != "run"
	match phase:
		"lobby":
			overlay_title.text = "SILT SIGNAL"
			overlay_body.text = "Keep the relay alive for three surges. Your suit fires automatically; keep moving so the silt never closes in. Upgrade between surges.\n\nENTER   Start shift"
		"pick":
			overlay_title.text = "SURGE %d CLEARED"%wave
			overlay_body.text = "Install one module to start the next surge.\n\n1   Quick Coil   /   Faster pulses\n2   Deep Coil    /   Extra damage and range\n3   Patch Kit     /   Restore 48 suit points"
		"lost":
			overlay_title.text = "SIGNAL LOST"
			overlay_body.text = "The silt overwhelmed your suit on surge %d.\nTry cutting across the field before you get boxed in.\n\nR   Try again"%wave
		"won":
			overlay_title.text = "SIGNAL LOCKED"
			overlay_body.text = "Three surges crossed. The relay is live.\nYou cleared %d silt forms.\n\nR   Run another shift"%kills
