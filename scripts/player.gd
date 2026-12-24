extends CharacterBody3D
## 第一人称玩家：WASD 移动，鼠标视角，E 或左键交互

signal interacted(target: Node)
signal slot_pressed(index: int)

const SPEED := 3.2
const SPRINT := 5.0
const MOUSE_SENS := 0.0011  # 原 0.0022，降为约一半，转向更稳、便于对准拾取物
const REACH := 2.6

@onready var camera: Camera3D = $Camera3D
@onready var ray: RayCast3D = $Camera3D/RayCast3D

var input_locked := false
var external_control := false  # 自动化试玩时由 main.gd 直接给速度
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var bob_time := 0.0
var bob_amount := 0.0


func _ready() -> void:
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not input_locked:
		rotate_y(-event.relative.x * MOUSE_SENS)
		camera.rotate_x(-event.relative.y * MOUSE_SENS)
		camera.rotation.x = clampf(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))
	if input_locked:
		return
	if event.is_action_pressed("interact"):
		if not external_control and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return
		var t := get_target()
		if t:
			interacted.emit(t)
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_1 and k <= KEY_5:
			slot_pressed.emit(k - KEY_1)


func get_target() -> Node:
	if ray.is_colliding():
		var c := ray.get_collider()
		if c and c.has_method("get") and c.get("kind") != null and c.get("kind") != "":
			return c
	return null


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	if external_control:
		move_and_slide()
		_update_bob(delta)
		return
	var dir := Vector3.ZERO
	if not input_locked:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var speed := SPRINT if Input.is_action_pressed("sprint") else SPEED
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()
	_update_bob(delta)


func _update_bob(delta: float) -> void:
	# 走路时轻微上下起伏与左右摆动，停下后回到原位
	var moving := Vector2(velocity.x, velocity.z).length() > 0.3 and is_on_floor() and not external_control
	bob_amount = move_toward(bob_amount, 1.0 if moving else 0.0, delta * 4.0)
	if moving:
		bob_time += delta * (9.0 if Input.is_action_pressed("sprint") else 7.0)
	camera.position.y = 1.6 + sin(bob_time) * 0.012 * bob_amount
	camera.position.x = cos(bob_time * 0.5) * 0.007 * bob_amount
