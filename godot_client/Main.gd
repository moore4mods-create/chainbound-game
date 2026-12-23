extends Node2D

const GRAVITY := 900.0
const SWING_LENGTH := 180.0
const RUN_SPEED := 220.0
const JUMP_SPEED := 430.0
const COURSE_END := 14000.0

var player: RigidBody2D
var partner: RigidBody2D
var chain: Line2D
var anchor: StaticBody2D
var course: Node2D
var camera: Camera2D
var next_platform_x := 800.0
var swing_joint: PinJoint2D
var anchor_position := Vector2.ZERO
var elapsed := 0.0

func _ready() -> void:
	randomize()
	_build_world()
	_build_players()
	_build_ui()

func _build_world() -> void:
	course = Node2D.new()
	add_child(course)

	var sky := ColorRect.new()
	sky.position = Vector2(-1000, -900)
	sky.size = Vector2(COURSE_END + 3000, 1800)
	sky.color = Color("#18263f")
	sky.z_index = -20
	add_child(sky)

	_add_platform(-300, 520, 1700)
	next_platform_x = 1400
	while next_platform_x < COURSE_END:
		var width := randf_range(260, 520)
		_add_platform(next_platform_x, randf_range(420, 610), width)
		next_platform_x += width + randf_range(180, 330)

func _add_platform(x: float, y: float, width: float) -> void:
	var platform := StaticBody2D.new()
	platform.position = Vector2(x, y)
	course.add_child(platform)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, 36)
	shape.shape = rect
	platform.add_child(shape)

	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		Vector2(-width * 0.5, -18), Vector2(width * 0.5, -18),
		Vector2(width * 0.5, 18), Vector2(-width * 0.5, 18)
	])
	visual.color = Color("#5f728f")
	platform.add_child(visual)

func _build_players() -> void:
	player = _make_player(Vector2(0, 400), Color("#49b6ff"))
	partner = _make_player(Vector2(55, 400), Color("#ff7aa2"))

	chain = Line2D.new()
	chain.width = 7
	chain.default_color = Color("#d8dde8")
	chain.z_index = 10
	add_child(chain)

	camera = Camera2D.new()
	camera.position = Vector2(0, 250)
	camera.enabled = true
	add_child(camera)

func _make_player(pos: Vector2, body_color: Color) -> RigidBody2D:
	var body := RigidBody2D.new()
	body.position = pos
	body.gravity_scale = 1.0
	body.lock_rotation = true
	body.linear_damp = 0.12
	add_child(body)

	var collision := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 18
	capsule.height = 38
	collision.shape = capsule
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.polygon = PackedVector2Array([
		Vector2(-20, -32), Vector2(20, -32), Vector2(20, 32),
		Vector2(8, 32), Vector2(8, 48), Vector2(-8, 48),
		Vector2(-8, 32), Vector2(-20, 32)
	])
	visual.color = body_color
	body.add_child(visual)
	return body

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var label := Label.new()
	label.text = "A/D or arrows: move  •  Space: jump  •  E: swing  •  Q: release"
	label.position = Vector2(20, 20)
	ui.add_child(label)

func _process(delta: float) -> void:
	elapsed += delta
	_update_movement(delta)
	_update_chain()
	camera.global_position = Vector2(player.global_position.x + 220, 250)

func _update_movement(delta: float) -> void:
	var direction := 0.0
	if Input.is_action_pressed("ui_left"): direction -= 1
	if Input.is_action_pressed("ui_right"): direction += 1
	if direction != 0:
		player.apply_central_force(Vector2(direction * RUN_SPEED * 18, 0))

	if Input.is_action_just_pressed("ui_accept"):
		player.apply_central_impulse(Vector2(0, -JUMP_SPEED))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_E: _start_swing()
			KEY_Q: _stop_swing()

func _start_swing() -> void:
	if swing_joint != null:
		return
	var candidates := course.get_children()
	var best := Vector2(player.global_position.x, -100)
	var best_distance := INF
	for platform in candidates:
		if platform is StaticBody2D:
			var p := platform.global_position
			var dx := absf(p.x - player.global_position.x)
			if p.y < player.global_position.y and dx < 900:
				var d := player.global_position.distance_to(p)
				if d < best_distance:
					best_distance = d
					best = p
	if best_distance > SWING_LENGTH * 2.5:
		best = player.global_position + Vector2(0, -SWING_LENGTH)
	anchor_position = best
	swing_joint = PinJoint2D.new()
	swing_joint.position = best
	swing_joint.node_a = get_path_to(player)
	add_child(swing_joint)

func _stop_swing() -> void:
	if swing_joint:
		swing_joint.queue_free()
		swing_joint = null

func _update_chain() -> void:
	chain.clear_points()
	chain.add_point(player.global_position)
	chain.add_point(player.global_position.move_toward(partner.global_position, 28))
	chain.add_point(partner.global_position)
