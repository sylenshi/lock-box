extends Node3D
## 《末日值班室》LOCKBOX：第一人称移动、交互、背包和解谜流程，以及音效、压迫事件与结局。
## 坐标系：+Z 指向出口（北墙），+X 为东墙。出口门中心在 X=1。

const FONT := preload("res://assets/fonts/NotoSansCJKsc-Bold-subset.otf")
const LEVEL := preload("res://assets/models/escape_room_formal_90s_v2.glb")
const FP_ARMS := preload("res://assets/models/fp_arms_v1.glb")
const PLAYER_BODY := preload("res://assets/models/player_character_formal_90s_v2.glb")
const VIGNETTE := preload("res://assets/shaders/vignette.gdshader")
# 调试截图（--shots 等参数）输出目录：用户数据目录下的 shots/
const SHOT_DIR := "user://shots"

# 光照参数
const EMERG_COLOR := Color("#8FB4D9")
const EMERG_ENERGY := 2.4
const EMERG_AMBIENT := 0.032
const CEIL_COLOR := Color("#D6E6EC")
const CEIL_ENERGY := 1.9
const CEIL_AMBIENT := 0.09
const TONEMAP_EXPOSURE := 0.95
const FLASH_COLOR := Color("#E6EFE8")
const FLASH_ENERGY := 8.0
const ALARM_SECONDS := 45.0
const ALARM_RED := Color("#E02E24")

var level: Node3D
var player: CharacterBody3D
var emergency_light: SpotLight3D
var chair: Node3D
var corridor_light: OmniLight3D
var corridor_tube: MeshInstance3D
var emergency_fill: OmniLight3D
var ceiling_light: SpotLight3D
var ceiling_fill: OmniLight3D
var env: Environment
var fluorescent_meshes: Array[MeshInstance3D] = []
var door_pivot: Node3D
var drawer_node: Node3D
var padlock_meshes: Array[Node3D] = []
var locker_doors := {}
var key_nodes: Array[Node3D] = []
var card_nodes: Array[Node3D] = []
var reader_led: MeshInstance3D
var lamp_tube: MeshInstance3D
var flashlight: SpotLight3D
var flash_on := true
var flash_auto_off_done := false
var flash_time := 0.0
var crt_light: OmniLight3D
var crt_screen: MeshInstance3D
var power_led: MeshInstance3D
var alarm_lens: MeshInstance3D
var alarm_light: OmniLight3D
var alarm_active := false
var alarm_time := 0.0
var alarm_left := ALARM_SECONDS
var flicker_next := 0.0
var flicker_level := 1.0
var failed := false
var emerg_lens: MeshInstance3D
var interactables := {}  # kind -> StaticBody3D

var highlight_mat: StandardMaterial3D
var key_highlight_mat: StandardMaterial3D
var highlighted: Node = null

# UI
var hud: CanvasLayer
var prompt_label: Label
var message_label: Label
var inventory_box: HBoxContainer
var modal: Control
var modal_open := false
var pointer_lock_layer: CanvasLayer
var pointer_lock_overlay: ColorRect
var pointer_lock_title: Label
var pointer_lock_sub: Label
var has_captured_once := false
var modal_opened_frame := -1
var capture_click_frame := -1
var message_timer := 0.0
var objective_label: Label
var objective_bar: ColorRect
var timer_label: Label
var timer_caption: Label
var flash_hint: Label
var flash_hint_timer := 8.0
var vignette_mat: ShaderMaterial
var crosshair_dot: Control
var fp_arms: Node3D
var fp_anim: AnimationPlayer
var fp_busy := false
var body_model: Node3D
var body_fill: OmniLight3D
var body_anim: AnimationPlayer
var third_person := false
var arm_sway := Vector2.ZERO
var end_screen: Control

# v2：音效、拿卡前压迫事件、结局
var sfx := {}  # String -> AudioStreamPlayer
var alarm_player: AudioStreamPlayer
var modal_kind := ""
var pressure1_done := false
var pressure2_done := false
# 值班日志面板是否已经真正打开并显示（打开面板时 _open_modal 内部的那次 _close_modal 不算合上）
var log_panel_active := false
var pressure2_trigger_count := 0
var pressure3_done := false
var pressure4a_done := false
var pressure4b_done := false
var pressure1_timer := 6.0
var ending_active := false
var ending_phase := ""
var ending_index := -1
var ending_timer := 0.0
var ending_overlay: ColorRect
var ending_title: Label
var ending_body: Label
var ending_hint: Label
var ending_restart: Button
var win_banner: Label
var bottom_message_label: Label
var obj_bg: ColorRect
var vignette_layer: CanvasLayer
var ending_hud_hidden := false
var bottom_message_timer := 0.0
var crt_glow_energy := 0.35
var crt_emission_energy := 0.9

const ENDING_TITLE := "逃出来了"
const ENDING_PARAS := [
	"警报停了。你站在门外的走廊里。",
	"寻人启事上失踪的，是上一班值班员。本月 14 日之后，他没有再交班。照片被撕掉了一半，剩下的一半，认不出他后来的样子。",
	"出口门是从里面顶住的。那把椅子是他自己顶上去的。他把自己关在值班室里，在日志最后一页只留下一句：别开 2 号柜。",
	"2 号柜里没有他。柜里只有那张门禁卡。他不让后来的人打开，是因为拿走这张卡，警报就会响起，门会在倒计时结束时重新锁死。上一个没能走出去的人，就是他。",
	"你走出来了。身后的门合上，里面传来椅子腿刮过地面的声音。走廊尽头没有人。失踪的值班员，没有离开这间值班室。",
]
const ENDING_SEG_SEC := 2.2
const ENDING_OVERLAY_ALPHA := 0.55
# 结局第 5 段：只在句号后换行，避免自动换行把“值班员”拆成两行；文字本身不变
const ENDING_PARA5_DISPLAY := "你走出来了。身后的门合上，里面传来椅子腿刮过地面的声音。\n走廊尽头没有人。失踪的值班员，没有离开这间值班室。"
# 调试截图（--v2shots 参数）输出目录：用户数据目录下的 v2shots/
const V2_SHOT_DIR := "user://v2shots"

var keypad_target := ""
var keypad_value := ""
var keypad_display: Label

var autoplay := false
var pending_action := ""
var hand_shot_hold := false
const FLUOR_EMISSION := 6.0
const LOOKDOWN_BACK := 0.34
const LOOKDOWN_BACK_80 := 0.48
const LOOKDOWN_FOV := 125.0  # 视角优化时试过收回到 85，但低头约 60° 时胸口、腰带被裁出画面，与低头看身体冲突，故保留 125
const LOOKDOWN_OFF_TILT_DEG := 45.0
const LOOKDOWN_OFF_PIVOT_Y := 1.3
const LOOKDOWN_OFF_BACK_EXTRA := 0.10
# 断电低头时只放大鞋子网格（含鞋底），绕脚踝放大；站立姿态、补光 0.7、FOV 125 不变
const LOOKDOWN_SHOE_SCALE := 1.6

# fp_arms_swipe_v3：持卡姿势已烘焙进 fp_swipe_card，刷卡时不再用程序覆盖前臂、手腕、手指和 card_prop。


# 刷卡中段让持卡的左手整体平移靠近门禁读卡器：只平移左前臂，不改任何旋转，
# 手指、手腕与 card_prop 的相对持卡姿势保持 fp_swipe_card 烘焙的样子。
const SWIPE_REACH_OFFSET := Vector3(-0.02, -0.04, 0.0)


class SwipeReachModifier extends SkeletonModifier3D:
	var main: Node = null

	func _process_modification() -> void:
		if main:
			main._apply_swipe_reach()


func _ready() -> void:
	GameState.reset()
	GameState.message.connect(_show_message)
	GameState.changed.connect(_refresh_inventory)
	_build_level()
	_build_lighting()
	_build_player()
	_setup_render_clarity()
	get_viewport().size_changed.connect(_setup_render_clarity)
	_build_hud()
	_build_pointer_lock_overlay()
	_update_pointer_lock_overlay()
	_apply_power()
	_update_objective()
	_setup_audio()
	var args := OS.get_cmdline_user_args()
	if "--autoplay" in args:
		autoplay = true
		player.external_control = true
		_run_autoplay()
	elif "--shots" in args:
		autoplay = true
		player.external_control = true
		_run_shots()
	elif "--live" in args:
		autoplay = true
		player.external_control = true
		_run_live()
	elif "--formalqa" in args:
		autoplay = true
		player.external_control = true
		_run_formalqa()
	elif "--v2shots" in args:
		autoplay = true
		player.external_control = true
		_run_v2shots()


# ---------------------------------------------------------------- 场景

func _build_level() -> void:
	level = LEVEL.instantiate()
	level.name = "Graybox"
	add_child(level)

	door_pivot = level.get_node("A02_ExitDoor")
	drawer_node = level.get_node("A06_LockedDrawer")
	for n in ["A06_Padlock_Body", "A06_Padlock_Shackle"]:
		var p := drawer_node.get_node_or_null(n)
		if p:
			padlock_meshes.append(p)
	for i in [1, 2, 3]:
		locker_doors[i] = level.get_node("A07_Locker%d_Door" % i)
	key_nodes = [level.get_node("A10_Locker2Key"), level.get_node("A10_Locker2Key_Shaft")]
	# 钥匙按真实尺寸只有约 7 厘米，抽屉里几乎看不见；灰盒阶段放大到 2 倍便于发现
	for k in key_nodes:
		k.scale = Vector3.ONE * 2.0
	card_nodes = [level.get_node("A11_AccessCard"), level.get_node("A11_AccessCard_Stripe")]
	for cn in card_nodes:
		if cn is MeshInstance3D:
			cn.scale = Vector3(1.7, 1.7, 1.7)
			var ccm := StandardMaterial3D.new()
			ccm.albedo_color = Color("#F4F1E6")
			ccm.emission_enabled = true
			ccm.emission = Color("#F4F1E6")
			ccm.emission_energy_multiplier = 0.8
			cn.material_override = ccm
	reader_led = level.get_node("A03_CardReader_LED")
	lamp_tube = level.get_node("A01_CeilingLamp_Tube")
	emerg_lens = level.get_node("EMERG_Light_Lens")
	for c in level.find_children("A12_*", "MeshInstance3D", true, false):
		if str(c.name).begins_with("A12_FluorescentMark"):
			fluorescent_meshes.append(c)
		elif str(c.name).begins_with("A12_Glow_"):
			# 外圈光晕网格：会造成笔画外一圈更亮的“双轮廓”，隐藏，只保留笔画主体
			(c as MeshInstance3D).visible = false

	# 交互绑定：kind, 提示, 带碰撞的网格, 需要高亮的网格
	_bind("door", "出口门", "A02_ExitDoor_Mesh", [door_pivot])
	_bind("reader", "刷门禁卡", "A03_CardReader", [level.get_node("A03_CardReader"), reader_led])
	_bind("power", "配电箱", "A04_PowerBox", [level.get_node("A04_PowerBox"), level.get_node("A04_Keypad")])
	_bind("drawer", "抽屉（挂锁）", "A06_LockedDrawer_Front", [drawer_node])
	_bind("log", "值班日志", "A09_DutyLog", [level.get_node("A09_DutyLog"), level.get_node("A09_DutyLog_Cover")])
	_bind("key", "2 号柜钥匙", "A10_Locker2Key", key_nodes)
	_bind("card", "门禁卡", "A11_AccessCard", card_nodes)
	_bind("poster", "寻人启事", "A13_MissingPoster", [level.get_node("A13_MissingPoster")])
	for i in [1, 2, 3]:
		_bind("locker%d" % i, "%d 号柜" % i, "A07_Locker%d_DoorPanel" % i, [locker_doors[i]])

	# 钥匙和门禁卡初始藏在抽屉 / 柜子里，不可见也不可交互
	_set_group_active(key_nodes, false)
	_set_group_active(card_nodes, false)

	# 椅子顶在出口门内侧，保留碰撞，玩家不能穿过去；开门时再把它推到一边
	chair = level.get_node("A08_Chair")

	# 通关触发区
	var trig: Node3D = level.get_node("MARK_ExitTrigger")
	var area := Area3D.new()
	area.name = "ExitTrigger"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	# 触发区放在门外走廊里：z 从 4.9 到 5.6，玩家胶囊半径 0.3，要走到 z≈4.6 以后才算出门
	bs.size = Vector3(1.8, 3.0, 0.7)
	cs.shape = bs
	area.add_child(cs)
	area.position = Vector3(trig.position.x, 1.5, 5.25)
	area.body_entered.connect(_on_exit_entered)
	add_child(area)

	highlight_mat = StandardMaterial3D.new()
	highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight_mat.albedo_color = Color(0.72, 0.84, 1.0, 0.22)
	key_highlight_mat = StandardMaterial3D.new()
	key_highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	key_highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	key_highlight_mat.albedo_color = Color(1.0, 0.9, 0.45, 0.55)
	key_highlight_mat.emission_enabled = true
	key_highlight_mat.emission = Color(1.0, 0.85, 0.35)
	key_highlight_mat.emission_energy_multiplier = 1.5
	key_highlight_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	highlight_mat.cull_mode = BaseMaterial3D.CULL_DISABLED


func _find_mesh(name_: String) -> MeshInstance3D:
	var n := level.find_child(name_, true, false)
	return n as MeshInstance3D


func _bind(kind: String, prompt: String, collider_mesh: String, highlight: Array) -> void:
	var mesh := _find_mesh(collider_mesh)
	if mesh == null:
		push_error("missing mesh " + collider_mesh)
		return
	var body: StaticBody3D = null
	for c in mesh.get_children():
		if c is StaticBody3D:
			body = c
	if body == null:
		# 没有 -col 的物件补一个碰撞盒
		body = StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = mesh.mesh.get_aabb().size
		cs.shape = shape
		cs.position = mesh.mesh.get_aabb().get_center()
		body.add_child(cs)
		mesh.add_child(body)
	body.set_script(load("res://scripts/interactable.gd"))
	body.set("kind", kind)
	body.set("prompt", prompt)
	var meshes: Array = []
	for h in highlight:
		_collect_meshes(h, meshes)
	body.set("highlight_meshes", meshes)
	interactables[kind] = body


func _collect_meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect_meshes(c, out)


func _set_group_active(nodes: Array, active: bool) -> void:
	for n in nodes:
		n.visible = active
		for c in n.get_children():
			if c is StaticBody3D:
				for s in c.get_children():
					if s is CollisionShape3D:
						s.disabled = not active
				c.collision_layer = 1 if active else 0


func _build_lighting() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.005, 0.006, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.66, 0.85)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = TONEMAP_EXPOSURE
	env.tonemap_white = 4.0
	env.ssao_enabled = true
	env.ssao_radius = 0.6
	env.ssao_intensity = 2.5
	env.ssao_power = 1.6
	env.glow_enabled = true
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.85
	env.glow_intensity = 0.6
	# 极轻的冷暗空气雾，拉开前中远景层次
	env.fog_enabled = true
	env.fog_light_color = Color("#141C22")
	env.fog_density = 0.012
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)

	var em: Vector3 = level.get_node("MARK_EmergencyLight").position
	emergency_light = SpotLight3D.new()
	emergency_light.name = "EmergencySpot"
	emergency_light.light_color = EMERG_COLOR
	emergency_light.light_energy = EMERG_ENERGY
	emergency_light.spot_range = 6.5
	emergency_light.spot_angle = 48.0
	emergency_light.spot_angle_attenuation = 0.7
	emergency_light.spot_attenuation = 0.6
	emergency_light.shadow_enabled = true
	emergency_light.shadow_bias = 0.6
	emergency_light.shadow_normal_bias = 4.0
	add_child(emergency_light)
	emergency_light.position = em
	emergency_light.look_at(Vector3(-1.2, 0.3, -1.2), Vector3.UP)

	# 应急灯附近的少量散射，避免门口死黑
	emergency_fill = OmniLight3D.new()
	emergency_fill.light_color = EMERG_COLOR
	emergency_fill.light_energy = 0.35
	emergency_fill.omni_range = 6.0
	emergency_fill.position = em + Vector3(0, -0.2, -0.2)
	add_child(emergency_fill)

	var cm: Vector3 = level.get_node("MARK_CeilingLight").position
	ceiling_light = SpotLight3D.new()
	ceiling_light.name = "CeilingSpot"
	ceiling_light.light_color = CEIL_COLOR
	ceiling_light.light_energy = CEIL_ENERGY
	ceiling_light.spot_range = 6.0
	ceiling_light.spot_angle = 85.0
	ceiling_light.spot_attenuation = 0.5
	ceiling_light.shadow_enabled = true
	ceiling_light.shadow_bias = 0.6
	ceiling_light.shadow_normal_bias = 4.0
	add_child(ceiling_light)
	ceiling_light.position = cm
	ceiling_light.look_at(cm + Vector3(0, -1, 0), Vector3.FORWARD)

	ceiling_fill = OmniLight3D.new()
	ceiling_fill.light_color = CEIL_COLOR
	ceiling_fill.light_energy = 1.0
	ceiling_fill.omni_range = 7.5
	ceiling_fill.omni_attenuation = 1.2
	ceiling_fill.shadow_enabled = true
	ceiling_fill.position = Vector3(cm.x, 2.2, cm.z)  # 补光放在风管下方，避免被管道挡住
	add_child(ceiling_fill)

	# 门外走廊的冷光
	var out := OmniLight3D.new()
	out.light_color = Color(0.7, 0.8, 0.95)
	out.light_energy = 0.6
	out.omni_range = 3.0
	out.position = Vector3(1.0, 2.5, 5.0)
	add_child(out)
	corridor_light = out

	# 门外走廊：v3 模型已经带了尽头墙、天花板、踢脚线和走廊灯具，灯光放在 MARK_CorridorLight
	corridor_tube = level.get_node("A15_CorridorLamp_Tube")
	var mk: Node3D = level.get_node("MARK_CorridorLight")
	corridor_light.position = mk.position

	# CRT 监控屏微光：暗青绿点光源，只勾勒桌面北角
	# D01_CRT_Screen 挂在 D01_CRT_Root 下，不是 level 的直接子节点，需要递归查找
	crt_screen = level.find_child("D01_CRT_Screen", true, false) as MeshInstance3D
	print("[CRT] screen node=", crt_screen)
	var crt_mk: Node3D = level.get_node_or_null("MARK_CRTLight")
	crt_light = OmniLight3D.new()
	crt_light.name = "CRTGlow"
	crt_light.light_color = Color("#4E8A78")
	crt_glow_energy = 0.35
	crt_light.light_energy = crt_glow_energy
	crt_light.omni_range = 1.4
	crt_light.omni_attenuation = 1.6
	add_child(crt_light)
	if crt_mk:
		crt_light.position = crt_mk.position
	if crt_screen:
		var cs := StandardMaterial3D.new()
		cs.albedo_color = Color("#1B2A26")
		cs.emission_enabled = true
		cs.emission = Color("#4E8A78")
		cs.emission_energy_multiplier = 0.9
		crt_screen.material_override = cs

	# 待机指示灯：配电箱与读卡器暗红
	power_led = level.get_node_or_null("A04_PowerBox_LED")
	_set_led(power_led, Color("#D9483B"), 1.6)
	_set_led(reader_led, Color("#D9483B"), 1.6)

	# 告警灯：北门左上角，平时不亮
	alarm_lens = level.get_node_or_null("D15_AlarmBeacon_Lens")
	var am: Node3D = level.get_node_or_null("MARK_AlarmLight")
	alarm_light = OmniLight3D.new()
	alarm_light.name = "AlarmLight"
	alarm_light.light_color = ALARM_RED
	alarm_light.light_energy = 0.0
	alarm_light.omni_range = 4.5
	alarm_light.omni_attenuation = 0.9
	alarm_light.shadow_enabled = true
	add_child(alarm_light)
	alarm_light.position = am.position if am else Vector3(0.18, 2.48, 3.65)
	_set_led(alarm_lens, Color(0.25, 0.06, 0.05), 0.0)

	# 荧光材质
	for m in fluorescent_meshes:
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.3, 1.7, 0.65)
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.emission_enabled = true
		fm.emission = Color("#B8F26A")
		fm.emission_energy_multiplier = FLUOR_EMISSION
		m.material_override = fm

	# 日志纸面略微提亮，断电时也看得清
	var pages: MeshInstance3D = level.get_node("A09_DutyLog_Pages")
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.92, 0.9, 0.82)
	pm.emission_enabled = true
	pm.emission = Color(0.9, 0.88, 0.8)
	pm.emission_energy_multiplier = 0.12
	pages.material_override = pm


func _set_led(m: MeshInstance3D, color: Color, energy: float) -> void:
	if m == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = energy
	m.material_override = mat


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(load("res://scripts/player.gd"))
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	col.shape = cap
	col.position.y = 0.85
	player.add_child(col)
	var cam := Camera3D.new()
	cam.name = "Camera3D"
	cam.position.y = 1.6
	cam.fov = 75
	player.add_child(cam)
	var ray := RayCast3D.new()
	ray.name = "RayCast3D"
	ray.target_position = Vector3(0, 0, -2.6)
	ray.collide_with_areas = false
	cam.add_child(ray)
	add_child(player)
	var spawn: Vector3 = level.get_node("SPAWN_Player").position
	player.position = spawn + Vector3(0, 0.05, 0)
	player.rotation.y = PI  # 默认朝 -Z，转 180° 面向出口 +Z
	ray.add_exception(player)

	# 手电筒：挂在镜头上，窄光束，断电默认开启
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = FLASH_COLOR
	flashlight.light_energy = FLASH_ENERGY
	flashlight.spot_range = 10.0
	flashlight.spot_angle = 17.0
	flashlight.spot_angle_attenuation = 4.0
	flashlight.spot_attenuation = 0.7
	flashlight.shadow_enabled = true
	flashlight.shadow_bias = 0.3
	flashlight.shadow_normal_bias = 2.0
	flashlight.light_cull_mask = 0xFFFFF ^ 4
	cam.add_child(flashlight)
	flashlight.position = Vector3(0.18, -0.16, -0.05)
	flashlight.visible = flash_on
	player.interacted.connect(_on_interacted)
	_build_character()
	player.slot_pressed.connect(func(i): GameState.select_slot(i))


# ---------------------------------------------------------------- UI

func _build_hud() -> void:
	# 暗角放在 HUD 下面一层，不影响文字可读性
	var vl := CanvasLayer.new()
	vignette_layer = vl
	vl.layer = 0
	add_child(vl)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_mat = ShaderMaterial.new()
	vignette_mat.shader = VIGNETTE
	vignette_mat.set_shader_parameter("strength", 0.45)
	vig.material = vignette_mat
	vl.add_child(vig)

	hud = CanvasLayer.new()
	hud.layer = 1
	add_child(hud)

	# 中心准心：带深色描边的小十字 + 中心点，锚定画面正中（与交互射线一致），亮墙和暗处都可见
	var ch := Crosshair.new()
	crosshair_dot = ch
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.offset_left = -14.0
	ch.offset_top = -14.0
	ch.offset_right = 14.0
	ch.offset_bottom = 14.0
	ch.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ch.grow_vertical = Control.GROW_DIRECTION_BOTH
	hud.add_child(ch)

	# 交互提示：准星正下方
	prompt_label = Label.new()
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 18)
	prompt_label.add_theme_color_override("font_color", Color(0.86, 0.91, 0.93, 0.92))
	prompt_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	prompt_label.add_theme_constant_override("shadow_offset_x", 1)
	prompt_label.add_theme_constant_override("shadow_offset_y", 1)
	prompt_label.position = Vector2(340, 384)
	prompt_label.size = Vector2(600, 28)
	hud.add_child(prompt_label)

	# 左上角当前目标：细竖条 + 单行文案
	obj_bg = ColorRect.new()
	obj_bg.color = Color(0.04, 0.055, 0.07, 0.45)
	obj_bg.position = Vector2(24, 24)
	obj_bg.size = Vector2(470, 36)
	obj_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(obj_bg)
	objective_bar = ColorRect.new()
	objective_bar.color = Color("#DCE8EE")
	objective_bar.position = Vector2(24, 24)
	objective_bar.size = Vector2(3, 36)
	objective_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(objective_bar)
	objective_label = Label.new()
	objective_label.add_theme_font_size_override("font_size", 16)
	objective_label.add_theme_color_override("font_color", Color(0.863, 0.91, 0.933, 0.88))
	objective_label.position = Vector2(38, 30)
	objective_label.size = Vector2(450, 26)
	hud.add_child(objective_label)

	# 场景短句提示，放在目标下方
	message_label = Label.new()
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 18)
	message_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.82, 0.95))
	message_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	message_label.add_theme_constant_override("shadow_offset_x", 1)
	message_label.add_theme_constant_override("shadow_offset_y", 1)
	message_label.position = Vector2(26, 70)
	message_label.size = Vector2(620, 60)
	hud.add_child(message_label)

	# 顶部中央倒计时，仅告警阶段显示
	timer_caption = Label.new()
	timer_caption.text = "紧急逃离"
	timer_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_caption.add_theme_font_size_override("font_size", 15)
	timer_caption.add_theme_color_override("font_color", Color("#FF4D45"))
	timer_caption.position = Vector2(540, 18)
	timer_caption.size = Vector2(200, 22)
	timer_caption.visible = false
	hud.add_child(timer_caption)
	timer_label = Label.new()
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.add_theme_font_size_override("font_size", 44)
	timer_label.add_theme_color_override("font_color", Color("#FF4D45"))
	timer_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	timer_label.add_theme_constant_override("shadow_offset_x", 2)
	timer_label.add_theme_constant_override("shadow_offset_y", 2)
	timer_label.position = Vector2(540, 38)
	timer_label.size = Vector2(200, 56)
	timer_label.visible = false
	hud.add_child(timer_label)

	# 右下角极淡的手电提示，数秒后淡出
	flash_hint = Label.new()
	flash_hint.text = "[F] 手电"
	flash_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flash_hint.add_theme_font_size_override("font_size", 15)
	flash_hint.add_theme_color_override("font_color", Color(0.86, 0.91, 0.93, 0.42))
	flash_hint.position = Vector2(1060, 682)
	flash_hint.size = Vector2(190, 24)
	hud.add_child(flash_hint)

	inventory_box = HBoxContainer.new()
	inventory_box.position = Vector2(24, 680)
	inventory_box.add_theme_constant_override("separation", 8)
	hud.add_child(inventory_box)
	_refresh_inventory()


func _setup_render_clarity() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.msaa_3d = Viewport.MSAA_2X
	var dpr := 1.0
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("window.devicePixelRatio || 1.0", true)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			dpr = float(v)
	else:
		dpr = float(DisplayServer.screen_get_scale())
	if dpr > 1.5:
		vp.scaling_3d_scale = clampf(1.5 / dpr, 0.5, 1.0)
	else:
		vp.scaling_3d_scale = 1.0


func _build_pointer_lock_overlay() -> void:
	pointer_lock_layer = CanvasLayer.new()
	pointer_lock_layer.layer = 5
	add_child(pointer_lock_layer)

	pointer_lock_overlay = ColorRect.new()
	pointer_lock_overlay.color = Color(0.02, 0.035, 0.05, 0.58)
	pointer_lock_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pointer_lock_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pointer_lock_overlay.gui_input.connect(_on_pointer_lock_overlay_gui_input)
	pointer_lock_layer.add_child(pointer_lock_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer_lock_overlay.add_child(center)

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.08, 0.105, 0.9)
	sb.border_color = Color(0.56, 0.71, 0.85, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	pointer_lock_title = Label.new()
	pointer_lock_title.text = "点击画面进入游戏"
	pointer_lock_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pointer_lock_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer_lock_title.add_theme_font_size_override("font_size", 26)
	pointer_lock_title.add_theme_color_override("font_color", Color(0.92, 0.96, 0.98, 0.98))
	vbox.add_child(pointer_lock_title)

	pointer_lock_sub = Label.new()
	pointer_lock_sub.text = "锁定鼠标视角 · 按 Esc 释放"
	pointer_lock_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pointer_lock_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer_lock_sub.add_theme_font_size_override("font_size", 16)
	pointer_lock_sub.add_theme_color_override("font_color", Color(0.75, 0.84, 0.89, 0.82))
	vbox.add_child(pointer_lock_sub)


func _should_show_pointer_lock_overlay() -> bool:
	if autoplay or modal_open or failed or ending_active or GameState.won:
		return false
	return Input.mouse_mode != Input.MOUSE_MODE_CAPTURED


func _update_pointer_lock_overlay() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		has_captured_once = true
		if pointer_lock_overlay:
			pointer_lock_overlay.visible = false
		return
	var show_mask := _should_show_pointer_lock_overlay()
	if pointer_lock_overlay:
		pointer_lock_overlay.visible = show_mask
		if show_mask and pointer_lock_title:
			pointer_lock_title.text = "点击画面继续游戏" if has_captured_once else "点击画面进入游戏"


func _on_pointer_lock_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		capture_click_frame = Engine.get_process_frames()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _update_objective() -> void:
	if objective_label == null:
		return
	var text := ""
	if GameState.won:
		text = "已逃出值班室"
	elif failed:
		text = "逃生失败"
	elif alarm_active:
		text = "警报触发！立即刷卡逃出值班室"
	elif GameState.power_on:
		if GameState.locker2_open and not GameState.has_item("card"):
			text = "拿取 2 号柜里的门禁卡"
		elif GameState.has_item("key"):
			text = "用钥匙打开 2 号储物柜"
		else:
			text = "调查墙面异常线索，打开 2 号储物柜"
	elif GameState.has_item("log"):
		text = "前往北墙配电箱，恢复房间供电"
	else:
		text = "搜查值班室，找到配电箱密码"
	objective_label.text = text
	var alert := alarm_active and not GameState.won
	objective_bar.color = Color("#FF4D45") if alert else Color("#DCE8EE")
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.38, 0.95) if alert else Color(0.863, 0.91, 0.933, 0.88))


func _refresh_inventory() -> void:
	for c in inventory_box.get_children():
		c.queue_free()
	var title := Label.new()
	for i in GameState.inventory.size():
		var l := Label.new()
		var nm: String = GameState.ITEM_NAMES[GameState.inventory[i]]
		l.text = ("[%d %s]" if i == GameState.selected else " %d %s ") % [i + 1, nm]
		if i == GameState.selected:
			l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		inventory_box.add_child(l)
	_update_objective()
	# 提示文字随状态变化
	if interactables.has("drawer"):
		interactables["drawer"].set("prompt", "抽屉" if GameState.drawer_open else "抽屉（挂锁）")


func _show_bottom_message(text: String, duration: float) -> void:
	if bottom_message_label == null:
		bottom_message_label = Label.new()
		bottom_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bottom_message_label.add_theme_font_size_override("font_size", 20)
		bottom_message_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.82, 0.95))
		bottom_message_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		bottom_message_label.add_theme_constant_override("shadow_offset_x", 1)
		bottom_message_label.add_theme_constant_override("shadow_offset_y", 1)
		bottom_message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom_message_label.position = Vector2(140, 630)
		bottom_message_label.size = Vector2(1000, 36)
		hud.add_child(bottom_message_label)
	bottom_message_label.text = text
	bottom_message_label.visible = true
	bottom_message_timer = duration
	if autoplay:
		print("[BOTTOM_MSG] ", text)


func _show_message(text: String) -> void:
	message_label.text = text
	message_timer = 5.0
	if autoplay:
		print("[MSG] ", text)


func _set_highlight(t: Node) -> void:
	if t == highlighted:
		return
	if highlighted and is_instance_valid(highlighted):
		for m in highlighted.get("highlight_meshes"):
			if is_instance_valid(m):
				m.material_overlay = null
	highlighted = t
	if t:
		for m in t.get("highlight_meshes"):
			if is_instance_valid(m) and m.visible:
				m.material_overlay = key_highlight_mat if t.get("kind") == "key" else highlight_mat


func _process(delta: float) -> void:
	_update_flashlight(delta)
	_update_character(delta)
	_update_alarm(delta)
	_update_pressure(delta)
	_update_ending(delta)
	_update_pointer_lock_overlay()
	if bottom_message_timer > 0.0:
		bottom_message_timer -= delta
		if bottom_message_timer <= 0.0 and bottom_message_label:
			bottom_message_label.visible = false
			bottom_message_label.text = ""
	if flash_hint and flash_hint_timer > -2.0:
		flash_hint_timer -= delta
		if flash_hint_timer < 2.0:
			flash_hint.modulate.a = clampf(flash_hint_timer / 2.0, 0.0, 1.0)
	if message_timer > 0.0:
		message_timer -= delta
		if message_timer <= 0.0 and not GameState.won:
			message_label.text = ""
	if modal_open or GameState.won or failed or ending_active or _should_show_pointer_lock_overlay():
		prompt_label.text = ""
		_set_highlight(null)
		_set_crosshair(false)
		return
	var t = player.get_target()
	_set_highlight(t)
	prompt_label.text = ("[E] " + str(t.get("prompt"))) if t else ""
	# 对准可交互物时准星微亮、微扩
	if t:
		_set_crosshair(true)
	else:
		_set_crosshair(false)


func _input(event: InputEvent) -> void:
	if modal_open and event is InputEventKey and event.pressed and not event.echo:
		if Engine.get_process_frames() <= modal_opened_frame:
			return
		if event.physical_keycode == KEY_E or event.physical_keycode == KEY_ESCAPE:
			_close_modal()
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V and not modal_open and not failed:
			_toggle_view()
			return
		if event.physical_keycode == KEY_F and not modal_open and not GameState.won and not failed and not ending_active:
			flash_on = not flash_on
			flashlight.visible = flash_on
			_play_sfx("flashlight_toggle")
			return
		if (failed or ending_phase == "done") and event.physical_keycode == KEY_R:
			get_tree().reload_current_scene()
			return
		if ending_active and ending_phase == "text" and event.physical_keycode == KEY_E:
			_ending_advance()
			return
		if event.physical_keycode == KEY_ESCAPE:
			if modal_open:
				_close_modal()
			elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif modal_open and keypad_target != "":
			var k: int = event.physical_keycode
			if k >= KEY_0 and k <= KEY_9:
				_keypad_press(str(k - KEY_0))
			elif k >= KEY_KP_0 and k <= KEY_KP_9:
				_keypad_press(str(k - KEY_KP_0))
			elif k == KEY_BACKSPACE:
				_keypad_press("←")
			elif k == KEY_ENTER or k == KEY_KP_ENTER:
				_keypad_press("确认")
	if ending_active and ending_phase == "text" and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_ending_advance()
		return


func _open_modal(content: Control) -> void:
	modal_opened_frame = Engine.get_process_frames()
	_close_modal()
	if pointer_lock_overlay:
		pointer_lock_overlay.visible = false
	# 打开面板时清掉上一条提示，避免旧的“密码错误。”留在屏幕上
	message_label.text = ""
	message_timer = 0.0
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(bg)
	var panel := PanelContainer.new()
	bg.add_child(panel)
	panel.add_child(content)
	await get_tree().process_frame
	panel.position = (Vector2(1280, 720) - panel.size) / 2.0
	modal = bg
	modal_open = true
	player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_modal() -> void:
	# 只有“已经打开并显示的日志面板”被合上才算；打开面板时内部调用的关闭此时 log_panel_active 仍为 false
	var was_log := log_panel_active and modal_open and modal != null and is_instance_valid(modal)
	log_panel_active = false
	if modal and is_instance_valid(modal):
		modal.queue_free()
	modal = null
	modal_open = false
	keypad_target = ""
	modal_kind = ""
	if player:
		player.input_locked = false
	if not autoplay and not ending_active:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_pointer_lock_overlay()
	if was_log:
		_pressure_event2_log_close()


func _show_text_panel(title: String, body: String) -> void:
	var is_log := title == "值班日志"
	modal_kind = "log" if is_log else "text"
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(520, 0)
	v.add_theme_constant_override("separation", 12)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 28)
	v.add_child(t)
	var b := Label.new()
	b.text = body
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 20)
	v.add_child(b)
	var close := Button.new()
	close.text = "关闭（E / Esc）"
	close.pressed.connect(_close_modal)
	v.add_child(close)
	_open_modal(v)
	# _open_modal 会先执行内部的 _close_modal 再在 await 处返回，所以在这里标记日志已打开
	# 注意：_open_modal 内部的 _close_modal 会把 modal_kind 清空，所以这里用打开前记下的 is_log 判断
	if is_log:
		log_panel_active = true


func _show_keypad(target: String, title: String) -> void:
	modal_kind = "keypad"
	keypad_value = ""
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	keypad_display = Label.new()
	keypad_display.text = "_ _ _ _" if target == "power" else "_ _ _"
	keypad_display.add_theme_font_size_override("font_size", 36)
	keypad_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(keypad_display)
	var grid := GridContainer.new()
	grid.columns = 3
	v.add_child(grid)
	for s in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "←", "0", "确认"]:
		var b := Button.new()
		b.text = s
		b.custom_minimum_size = Vector2(90, 56)
		b.pressed.connect(_keypad_press.bind(s))
		grid.add_child(b)
	var cancel := Button.new()
	cancel.text = "取消（E / Esc）"
	cancel.pressed.connect(_close_modal)
	v.add_child(cancel)
	_open_modal(v)
	keypad_target = target


func _keypad_press(s: String) -> void:
	var max_len := 4 if keypad_target == "power" else 3
	if s == "←":
		keypad_value = keypad_value.left(maxi(0, keypad_value.length() - 1))
		_play_sfx("keypad_beep")
	elif s == "确认":
		_play_sfx("keypad_beep")
		_submit_code(keypad_target, keypad_value)
		return
	elif keypad_value.length() < max_len:
		keypad_value += s
		_play_sfx("keypad_beep")
	if keypad_display and is_instance_valid(keypad_display):
		keypad_display.text = keypad_value if keypad_value != "" else ("_ _ _ _" if max_len == 4 else "_ _ _")


func _submit_code(target: String, code: String) -> void:
	if target == "power":
		if code == "2317":
			_close_modal()
			GameState.power_on = true
			GameState.changed.emit()
			_pressure_event3_power_on()
		else:
			GameState.say("密码错误。")
			keypad_value = ""
			if keypad_display and is_instance_valid(keypad_display):
				keypad_display.text = "_ _ _ _"
	elif target == "drawer":
		if code == "314":
			_close_modal()
			GameState.drawer_unlocked = true
			GameState.drawer_open = true
			GameState.changed.emit()
			_open_drawer_visual()
			_play_hand("fp_pull_drawer")
			_play_sfx("drawer_open")
			GameState.say("挂锁打开了，抽屉滑开，里面有一把钥匙。")
			_pressure_event4a_drawer()
		else:
			GameState.say("密码错误。")
			keypad_value = ""
			if keypad_display and is_instance_valid(keypad_display):
				keypad_display.text = "_ _ _"


# ---------------------------------------------------------------- 交互逻辑

func _on_interacted(t: Node) -> void:
	if modal_open or GameState.won or failed or pending_action != "":
		return
	if Engine.get_process_frames() <= capture_click_frame + 1 or _should_show_pointer_lock_overlay():
		return
	var kind: String = t.get("kind")
	_play_hand_for(kind)
	match kind:
		"log":
			if not GameState.has_item("log"):
				GameState.add_item("log")
				_play_sfx("pickup")
			_show_text_panel("值班日志", "3 日：一切正常，交接顺利。\n4 日：交接密码是末班车到站时间 2317。\n……\n（字迹越来越潦草）\n背面写着：柜子总数 3。\n\n最后一页只有一句：别开 2 号柜。")
		"power":
			if GameState.power_on:
				GameState.say("配电箱已经恢复供电。")
			else:
				pending_action = "power_keypad"
				_show_power_keypad_after_hand()
		"drawer":
			if not GameState.drawer_open:
				_show_keypad("drawer", "抽屉挂锁（3 位）")
			elif _group_visible(key_nodes):
				GameState.say("抽屉里的钥匙还没拿走。")
			else:
				GameState.say("抽屉是空的。")
		"key":
			GameState.add_item("key")
			_set_group_active(key_nodes, false)
			_play_sfx("pickup")
			GameState.say("拿到了 2 号柜钥匙。")
		"locker1", "locker3":
			var idx := int(kind.right(1))
			if not locker_doors[idx].has_meta("opened"):
				locker_doors[idx].set_meta("opened", true)
				create_tween().tween_property(locker_doors[idx], "rotation_degrees:y", -100.0, 0.6).set_trans(Tween.TRANS_QUAD)
				_play_sfx("locker_open")
				GameState.say("%d 号柜里只有些杂物。" % idx)
			else:
				GameState.say("%d 号柜里只有些杂物。" % idx)
		"locker2":
			if GameState.locker2_open:
				GameState.say("柜子里有一张门禁卡。" if _group_visible(card_nodes) else "柜子是空的。")
			elif GameState.selected_item() == "key":
				GameState.locker2_open = true
				GameState.remove_item("key")
				GameState.changed.emit()
				create_tween().tween_property(locker_doors[2], "rotation_degrees:y", -110.0, 0.7).set_trans(Tween.TRANS_QUAD)
				_set_group_active(card_nodes, true)
				_play_sfx("locker_open")
				GameState.say("用钥匙打开了 2 号柜。")
				_pressure_event4b_locker2()
			elif GameState.has_item("key"):
				GameState.say("2 号柜锁着。先在背包里按数字键选中钥匙。")
			else:
				GameState.say("2 号柜锁着，需要钥匙。")
		"card":
			GameState.add_item("card")
			_set_group_active(card_nodes, false)
			_play_sfx("pickup")
			_start_alarm()
		"reader":
			if GameState.door_open:
				GameState.say("门已经开了。")
			elif GameState.selected_item() == "card":
				pending_action = "swipe"
				_swipe_and_open()
			elif GameState.has_item("card"):
				GameState.say("读卡器没有反应。先在背包里按数字键选中门禁卡。")
			else:
				GameState.say("门禁锁着，需要门禁卡。")
		"door":
			if GameState.door_open:
				GameState.say("门开着，走出去吧。")
			else:
				GameState.say("出口门被门禁锁住了，试试旁边的读卡器。")
		"poster":
			_show_text_panel("寻人启事", "失踪日期：本月 14 日\n照片被撕掉了一半。")


func _group_visible(nodes: Array) -> bool:
	return nodes.size() > 0 and nodes[0].visible


func _open_drawer_visual() -> void:
	for p in padlock_meshes:
		p.visible = false
	# 抽屉向 +X 滑出，钥匙跟着抽屉一起出来
	var tw := create_tween()
	tw.tween_property(drawer_node, "position:x", drawer_node.position.x + 0.38, 0.6).set_trans(Tween.TRANS_QUAD)
	for k in key_nodes:
		create_tween().tween_property(k, "position:x", k.position.x + 0.38, 0.6).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): _set_group_active(key_nodes, true))


func _open_exit() -> void:
	GameState.door_open = true
	GameState.changed.emit()
	# 门向走廊一侧打开，避免撞到顶门的椅子
	create_tween().tween_property(door_pivot, "rotation_degrees:y", -100.0, 0.9).set_trans(Tween.TRANS_QUAD)
	# 门向外打开后，顶门的椅子被推到门洞西侧，扶正并转一点角度，碰撞保留
	var ctw := create_tween().set_parallel(true)
	ctw.tween_property(chair, "position", Vector3(0.05, 0.0, 3.25), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ctw.tween_property(chair, "quaternion", Quaternion(Vector3.UP, deg_to_rad(-25.0)), 0.9).set_trans(Tween.TRANS_QUAD)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.1, 0.9, 0.2)
	lm.emission_enabled = true
	lm.emission = Color(0.1, 0.9, 0.2)
	lm.emission_energy_multiplier = 2.0
	reader_led.material_override = lm
	_play_sfx("card_swipe")
	GameState.say("嘀——门禁通过，出口门打开了。")


func _apply_power() -> void:
	if alarm_active:
		return
	var on := GameState.power_on
	# 恢复供电后自动关掉手电，避免窄光束把南墙荧光记号冲白；玩家仍可用 F 再打开
	if on and flash_on and not flash_auto_off_done:
		flash_on = false
		flash_auto_off_done = true
		if flashlight:
			flashlight.visible = false
	env.fog_light_color = Color("#1E2830") if on else Color("#141C22")
	ceiling_light.visible = on
	ceiling_fill.visible = on
	# 走廊灯：断电时只有很弱的冷光，通电后亮起来
	corridor_light.light_energy = 1.6 if on else 0.35
	var ct := StandardMaterial3D.new()
	if on:
		ct.albedo_color = Color(0.8, 0.86, 0.92)
		ct.emission_enabled = true
		ct.emission = Color(0.75, 0.84, 0.95)
		ct.emission_energy_multiplier = 1.4
	else:
		ct.albedo_color = Color(0.25, 0.27, 0.28)
	corridor_tube.material_override = ct
	emergency_light.visible = not on
	emergency_fill.visible = not on
	for m in fluorescent_meshes:
		m.visible = on
	env.ambient_light_energy = CEIL_AMBIENT if on else EMERG_AMBIENT
	env.ambient_light_color = Color(0.75, 0.8, 0.85) if on else Color(0.45, 0.58, 0.8)
	# 灯管发光
	var tm := StandardMaterial3D.new()
	if on:
		tm.albedo_color = CEIL_COLOR
		tm.emission_enabled = true
		tm.emission = CEIL_COLOR
		tm.emission_energy_multiplier = 2.0
	else:
		tm.albedo_color = Color(0.25, 0.27, 0.28)
	lamp_tube.material_override = tm
	var em := StandardMaterial3D.new()
	em.albedo_color = EMERG_COLOR
	if not on:
		em.emission_enabled = true
		em.emission = EMERG_COLOR
		em.emission_energy_multiplier = 1.5
	emerg_lens.material_override = em


func _on_exit_entered(body: Node) -> void:
	if body == player and GameState.door_open and not GameState.won and not failed:
		GameState.won = true
		alarm_active = false
		if alarm_player:
			alarm_player.stop()
		player.input_locked = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		timer_label.visible = false
		timer_caption.visible = false
		vignette_mat.set_shader_parameter("alarm", 0.0)
		_update_objective()
		print("[WIN] escaped at ", player.global_position, " alarm_left=", snappedf(alarm_left, 0.1))
		_begin_ending()




# ---------------------------------------------------------------- 人物：第一人称双手与全身

func _build_character() -> void:
	var cam: Camera3D = player.camera
	cam.near = 0.02
	fp_arms = FP_ARMS.instantiate()
	fp_arms.name = "FPArms"
	cam.add_child(fp_arms)
	fp_arms.position = Vector3(0, 0.16, 0.04)
	var skr := fp_arms.find_child("Skeleton3D", true, false) as Skeleton3D
	if skr:
		var reach := SwipeReachModifier.new()
		reach.name = "SwipeReachModifier"
		reach.main = self
		skr.add_child(reach)
	fp_anim = fp_arms.find_child("AnimationPlayer", true, false)
	if fp_anim:
		fp_anim.get_animation("fp_idle").loop_mode = Animation.LOOP_LINEAR
		fp_anim.animation_finished.connect(_on_fp_anim_finished)
		fp_anim.play("fp_idle")
	_set_shadows(fp_arms, false)
	for m in fp_arms.find_children("*", "MeshInstance3D", true, false):
		m.layers = 4
	var arm_fill := OmniLight3D.new()
	arm_fill.name = "ArmFill"
	arm_fill.light_color = Color(0.72, 0.80, 0.86)
	arm_fill.light_energy = 0.55
	arm_fill.omni_range = 1.6
	arm_fill.omni_attenuation = 0.6
	arm_fill.shadow_enabled = false
	arm_fill.light_cull_mask = 4
	cam.add_child(arm_fill)
	arm_fill.position = Vector3(0.0, -0.05, -0.15)

	body_model = PLAYER_BODY.instantiate()
	body_model.name = "PlayerBody"
	player.add_child(body_model)
	# 第一人称每帧会把 rotation 设为 ZERO：低头时看到的是自己胸前（口袋/拉链），与实测一致
	body_model.rotation = Vector3.ZERO
	body_model.position = Vector3.ZERO
	for m in body_model.find_children("*", "MeshInstance3D", true, false):
		m.layers = 2
	body_fill = OmniLight3D.new()
	body_fill.name = "BodyFill"
	body_fill.light_color = Color(0.82, 0.88, 0.92)
	body_fill.light_energy = 1.15
	body_fill.omni_range = 2.4
	body_fill.shadow_enabled = false
	body_fill.light_cull_mask = 2
	body_fill.visible = false
	cam.add_child(body_fill)
	body_fill.position = Vector3(0.0, -0.2, -0.45)
	var body_sk := body_model.find_child("Skeleton3D", true, false) as Skeleton3D
	if body_sk:
		var shoe_mod := ShoeScaleModifier.new()
		shoe_mod.name = "ShoeScaleModifier"
		shoe_mod.main = self
		body_sk.add_child(shoe_mod)
	body_anim = body_model.find_child("AnimationPlayer", true, false)
	if body_anim:
		body_anim.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		body_anim.get_animation("walk").loop_mode = Animation.LOOP_LINEAR
		body_anim.play("idle")
	_set_head_visible(false)


func _set_shadows(n: Node, on: bool) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_shadows(c, on)


func _set_head_visible(show: bool) -> void:
	if body_model == null:
		return
	for n in body_model.find_children("PC_*", "MeshInstance3D", true, false):
		var nm := String(n.name)
		if nm.begins_with("PC_Head") or nm.begins_with("PC_Hair") or nm.begins_with("PC_Brow") or nm.begins_with("PC_Ear") or nm.begins_with("PC_Nose") or nm.begins_with("PC_Neck"):
			n.visible = show


func _play_hand_for(kind: String) -> void:
	match kind:
		"power":
			if not GameState.power_on:
				_play_hand("fp_open_powerbox")
		"locker2":
			if not GameState.locker2_open and GameState.selected_item() == "key":
				_play_hand("fp_unlock_locker2")
		"card":
			_play_hand("fp_pickup_card")
		"reader":
			if not GameState.door_open and GameState.selected_item() == "card":
				_play_hand("fp_swipe_card")


func _play_hand(anim_name: String) -> void:
	if fp_anim == null or third_person:
		return
	if not fp_anim.has_animation(anim_name):
		return
	fp_busy = true
	fp_anim.play(anim_name)


func _on_fp_anim_finished(anim_name: StringName) -> void:
	if String(anim_name) == "fp_idle":
		return
	fp_busy = false
	if fp_anim:
		fp_anim.play("fp_idle")


func _toggle_view() -> void:
	third_person = not third_person
	var cam: Camera3D = player.camera
	if third_person:
		if fp_arms:
			fp_arms.visible = false
		_set_head_visible(true)
		# 出生点背后是南墙，检查机位放在人物前方，回头看全身
		cam.position = Vector3(0.35, 1.7, -2.8)
		cam.rotation = Vector3(deg_to_rad(-6), PI, 0)
	else:
		if fp_arms:
			fp_arms.visible = true
		_set_head_visible(false)
		cam.position = Vector3(0, 1.6, 0)
		cam.rotation = Vector3.ZERO



func _show_power_keypad_after_hand() -> void:
	# 等开箱手部过中段再弹面板，避免盖住手
	var wait := 0.72
	if fp_anim and fp_anim.has_animation("fp_open_powerbox"):
		wait = maxf(0.72, fp_anim.get_animation("fp_open_powerbox").length * 0.68)
	await get_tree().create_timer(wait).timeout
	if pending_action != "power_keypad":
		return
	pending_action = ""
	if GameState.power_on or GameState.won or failed:
		return
	_show_keypad("power", "配电箱密码（4 位）")


func _swipe_and_open() -> void:
	# 真实刷卡：卡在 0.33–0.60s 可见；开门推迟到中段之后，截图才能拍到持卡
	var wait := 0.55
	if fp_anim and fp_anim.has_animation("fp_swipe_card"):
		wait = maxf(0.55, fp_anim.get_animation("fp_swipe_card").length * 0.52)
	await get_tree().create_timer(wait).timeout
	if pending_action != "swipe":
		return
	pending_action = ""
	if GameState.door_open or GameState.won or failed:
		return
	if GameState.selected_item() != "card":
		return
	_open_exit()


func _apply_swipe_reach() -> void:
	if fp_anim == null or fp_arms == null:
		return
	if String(fp_anim.assigned_animation) != "fp_swipe_card" or not fp_anim.is_playing():
		return
	var sk := fp_arms.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return
	var fi := sk.find_bone("forearm.L")
	if fi < 0:
		return
	var anim_len := fp_anim.get_animation("fp_swipe_card").length
	var t := fp_anim.current_animation_position / maxf(anim_len, 0.001)
	var w := smoothstep(0.10, 0.32, t) * (1.0 - smoothstep(0.62, 0.86, t))
	if w <= 0.001:
		return
	# 偏移定义在骨架空间，换算到 forearm.L 父骨骼空间后叠加
	var parent := sk.get_bone_parent(fi)
	var off := SWIPE_REACH_OFFSET
	if parent >= 0:
		off = sk.get_bone_global_pose(parent).basis.inverse() * off
	sk.set_bone_pose_position(fi, sk.get_bone_pose_position(fi) + off * w)


var lookdown_shoe_w := 0.0


class ShoeScaleModifier extends SkeletonModifier3D:
	# 动画每帧会重写骨骼姿势，所以在骨架修改阶段（动画之后）再放大脚骨，鞋子和鞋底随之绕脚踝放大
	var main: Node = null

	func _process_modification() -> void:
		if main == null:
			return
		var w: float = main.lookdown_shoe_w
		var s: float = lerpf(1.0, main.LOOKDOWN_SHOE_SCALE, w)
		var sk := get_skeleton()
		if sk == null:
			return
		for side in ["L", "R"]:
			var bi := sk.find_bone("foot." + side)
			if bi >= 0:
				sk.set_bone_pose_scale(bi, Vector3.ONE * s)


func _apply_lookdown_shoe_scale(pose_w: float) -> void:
	lookdown_shoe_w = pose_w


func _update_character(delta: float) -> void:
	if fp_arms and fp_arms.visible:
		# 双手跟着镜头轻微晃动，不完全锁死
		var moving := Vector2(player.velocity.x, player.velocity.z).length() > 0.3
		var target := Vector2.ZERO
		if moving:
			target = Vector2(sin(player.bob_time * 0.5) * 0.012, sin(player.bob_time) * 0.016)
		else:
			target = Vector2(sin(flash_time * 1.1) * 0.004, sin(flash_time * 1.6) * 0.005)
		arm_sway = arm_sway.lerp(target, clampf(delta * 8.0, 0.0, 1.0))
		fp_arms.position = Vector3(arm_sway.x, 0.16 + arm_sway.y, 0.04)
	if body_model and not third_person:
		# 身体留在脚下：不前移、不转身。向后 0.22m 避免胸口近裁成灰板。
		# 平视 FOV=75。低头 FOV 加宽到 108：去掉后 60° 只剩鞋尖，无法同时看到胸口/腰带/腿/鞋。
		body_model.visible = true
		body_model.rotation = Vector3.ZERO
		var pitch_deg := -rad_to_deg(player.camera.rotation.x)
		var back := lerpf(LOOKDOWN_BACK, LOOKDOWN_BACK_80, clampf((pitch_deg - 60.0) / 20.0, 0.0, 1.0))
		body_model.position = Vector3(0.0, 0.0, back)
		# 断电低头：身体绕胸口高度（局部 y=1.3）向前倾 25°，让腿和鞋朝镜头方向摆近、在画面中变大，
		# 胸口、衣摆、腰带仍留在画面下沿（30° 起渐入，60° 到满）；通电、平视保持原位原姿态
		var pose_w := 0.0 if GameState.power_on else smoothstep(30.0, 60.0, pitch_deg)
		var look_rot := deg_to_rad(LOOKDOWN_OFF_TILT_DEG) * pose_w
		body_model.rotation.x = look_rot
		var look_piv := Vector3(0.0, LOOKDOWN_OFF_PIVOT_Y, 0.0)
		body_model.position += look_piv - Basis(Vector3.RIGHT, look_rot) * look_piv
		# pose4：撤回 pose3 抬腿，保持站立。断电低头时身体整体向后挪 0.10m（相对镜头前移），
		# 前倾由 25° 加到 45°，让站立的鞋离镜头近一些、鞋面多露一点；胸口、衣摆、腰带仍在画面下沿
		body_model.position.z += LOOKDOWN_OFF_BACK_EXTRA * pose_w
		_apply_lookdown_shoe_scale(pose_w)
		var down := clampf((-rad_to_deg(player.camera.rotation.x) - 40.0) / 20.0, 0.0, 1.0)
		player.camera.fov = lerpf(75.0, LOOKDOWN_FOV, down)
		if body_fill:
			body_fill.visible = true
			# 断电且低头时（down：约 40° 起、60° 到 1）身体补光由 0.7 过渡到更高值；通电、断电平视保持 0.7
			var _fill_boost := 0.0 if GameState.power_on else down
			body_fill.light_energy = 0.7  # 断电低头不再额外加身体补光（原上限 4.0），腿部保持接近袖口的深蓝灰
	elif body_model and third_person:
		body_model.visible = true
		body_model.rotation = Vector3.ZERO
		body_model.position = Vector3.ZERO
		if body_fill:
			body_fill.visible = false
	if body_anim and body_model:
		var moving_body := Vector2(player.velocity.x, player.velocity.z).length() > 0.3
		var want := "walk" if moving_body else "idle"
		if body_anim.current_animation != want:
			body_anim.play(want)


# ---------------------------------------------------------------- 手电筒与警报

func _update_flashlight(delta: float) -> void:
	if flashlight == null:
		return
	flash_time += delta
	# 轻微手持晃动
	flashlight.rotation.x = sin(flash_time * 1.6) * 0.010
	flashlight.rotation.y = sin(flash_time * 1.1 + 0.7) * 0.014
	flashlight.light_energy = FLASH_ENERGY * (0.97 + 0.03 * sin(flash_time * 7.3))


func _start_alarm() -> void:
	if alarm_active:
		return
	alarm_active = true
	alarm_time = 0.0
	alarm_left = ALARM_SECONDS
	flicker_next = 0.0
	timer_label.visible = true
	timer_caption.visible = true
	_set_led(alarm_lens, ALARM_RED, 3.0)
	GameState.say("……你不该打开 2 号柜。")
	message_timer = 2.5
	_update_objective()
	print("[ALARM] started")
	if alarm_player:
		alarm_player.play()


func _update_alarm(delta: float) -> void:
	if not alarm_active or GameState.won or failed:
		return
	alarm_time += delta
	alarm_left -= delta
	var secs := int(ceil(maxf(alarm_left, 0.0)))
	timer_label.text = "%02d:%02d" % [secs / 60, secs % 60]

	# 主灯压暗到约 30%，并做 1.5–3 Hz 的不规则频闪
	if alarm_time >= flicker_next:
		flicker_level = randf_range(0.78, 1.0) if randf() > 0.28 else 0.55
		flicker_next = alarm_time + randf_range(0.17, 0.34)
	var pulse := 0.55 + 0.45 * sin(alarm_time * TAU * 0.8)
	ceiling_light.visible = true
	ceiling_fill.visible = true
	emergency_light.visible = false
	emergency_fill.visible = false
	ceiling_light.light_energy = CEIL_ENERGY * 0.35 * flicker_level
	ceiling_fill.light_energy = 1.1 * 0.35 * flicker_level
	env.ambient_light_energy = 0.16
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	# 红灯慢脉冲
	alarm_light.light_energy = 0.28 + 0.38 * pulse
	_set_led(alarm_lens, ALARM_RED, 1.5 + 2.5 * pulse)
	var tm := StandardMaterial3D.new()
	tm.albedo_color = CEIL_COLOR
	tm.emission_enabled = true
	tm.emission = CEIL_COLOR
	tm.emission_energy_multiplier = 0.3 + 1.2 * flicker_level
	lamp_tube.material_override = tm
	vignette_mat.set_shader_parameter("strength", 0.52 + 0.06 * pulse)
	vignette_mat.set_shader_parameter("alarm", 0.10 + 0.06 * pulse)
	if secs <= 10:
		timer_label.modulate.a = 0.6 + 0.4 * absf(sin(alarm_time * 6.0))

	if alarm_left <= 0.0:
		_fail()


func _fail() -> void:
	failed = true
	alarm_active = false
	player.input_locked = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	timer_label.text = "00:00"
	_update_objective()
	print("[FAIL] countdown reached zero")

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.0, 0.0, 0.78)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(bg)
	var title := Label.new()
	title.text = "逃生失败"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color("#FF4D45"))
	title.position = Vector2(340, 240)
	title.size = Vector2(600, 70)
	bg.add_child(title)
	var sub := Label.new()
	sub.text = "倒计时结束，门禁彻底锁死。"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 20)
	sub.position = Vector2(340, 320)
	sub.size = Vector2(600, 32)
	bg.add_child(sub)
	var btn := Button.new()
	btn.text = "重新开始（R）"
	btn.position = Vector2(540, 380)
	btn.size = Vector2(200, 48)
	btn.pressed.connect(func(): get_tree().reload_current_scene())
	bg.add_child(btn)
	end_screen = bg



# ---------------------------------------------------------------- v2：音效 / 压迫 / 结局


func _setup_audio() -> void:
	var names := [
		"flashlight_toggle", "keypad_beep", "drawer_open", "locker_open", "pickup",
		"card_swipe", "door_knock", "crt_buzz", "busy_tone", "fluo_start",
		"metal_clink", "locker_thud", "alarm_chirp", "door_close", "chair_scrape",
	]
	for n in names:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_" + n
		p.bus = "Master"
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			p.stream = load(path)
		add_child(p)
		sfx[n] = p
	alarm_player = AudioStreamPlayer.new()
	alarm_player.name = "SFX_alarm_loop"
	alarm_player.bus = "Master"
	var ap := "res://assets/audio/alarm_loop.wav"
	if ResourceLoader.exists(ap):
		var stream: AudioStream = load(ap)
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)
		alarm_player.stream = stream
	add_child(alarm_player)


func _play_sfx(name_: String) -> void:
	if not sfx.has(name_):
		return
	var p: AudioStreamPlayer = sfx[name_]
	if p and p.stream:
		p.play()


func _update_pressure(delta: float) -> void:
	if GameState.won or failed or ending_active or GameState.has_item("card"):
		return
	if not pressure1_done and not GameState.power_on:
		pressure1_timer -= delta
		if pressure1_timer <= 0.0:
			_pressure_event1_knock()


func _pressure_event1_knock() -> void:
	if pressure1_done or GameState.power_on or GameState.has_item("card"):
		return
	pressure1_done = true
	print("[PRESSURE1] knock")
	_play_sfx("door_knock")
	# 应急灯降到一半，0.25 秒后恢复；椅子不动；不出字；不改目标
	var e0 := emergency_light.light_energy
	var f0 := emergency_fill.light_energy
	emergency_light.light_energy = e0 * 0.5
	emergency_fill.light_energy = f0 * 0.5
	await get_tree().create_timer(0.25).timeout
	if not GameState.power_on and not alarm_active:
		emergency_light.light_energy = EMERG_ENERGY
		emergency_fill.light_energy = 0.35
		# 恢复镜片发光到断电标准
		var em := StandardMaterial3D.new()
		em.albedo_color = EMERG_COLOR
		em.emission_enabled = true
		em.emission = EMERG_COLOR
		em.emission_energy_multiplier = 1.5
		if emerg_lens:
			emerg_lens.material_override = em


func _pressure_event2_log_close() -> void:
	if pressure2_done or GameState.has_item("card"):
		return
	pressure2_done = true
	pressure2_trigger_count += 1
	print("[PRESSURE2] log close #", pressure2_trigger_count, " t=", Time.get_ticks_msec(), " modal_open=", modal_open)
	_play_sfx("crt_buzz")
	# 等日志面板和暗色遮罩真正从画面上移除（queue_free 在帧末生效）后，再开始屏幕熄灭计时
	await get_tree().process_frame
	print("[PRESSURE2] blackout start t=", Time.get_ticks_msec(), " modal_open=", modal_open)
	# CRT 微光熄灭 0.4 秒
	var saved_e := crt_light.light_energy if crt_light else crt_glow_energy
	if crt_light:
		crt_light.light_energy = 0.0
	if crt_screen and crt_screen.material_override is StandardMaterial3D:
		(crt_screen.material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
	# 忙音稍后（0.12 秒）
	get_tree().create_timer(0.12).timeout.connect(func() -> void: _play_sfx("busy_tone"))
	# 按实际经过时间计 0.4 秒：帧率很低时 SceneTreeTimer 逐段等待会多等帧，这里每帧检查经过时间
	var t_off := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_off < 400:
		await get_tree().process_frame
	if crt_light:
		crt_light.light_energy = saved_e
	print("[PRESSURE2] restore t=", Time.get_ticks_msec())
	if crt_screen:
		var cs := StandardMaterial3D.new()
		cs.albedo_color = Color("#1B2A26")
		cs.emission_enabled = true
		cs.emission = Color("#4E8A78")
		cs.emission_energy_multiplier = crt_emission_energy
		crt_screen.material_override = cs
	# 这句显示在画面下方 2.0 秒后消失，不走左上角的 message_label
	_show_bottom_message("值班室里只剩电流声。", 2.0)


func _pressure_event3_power_on() -> void:
	# 通电瞬间：顶灯闪两下再落到标准亮度；荧光记号按现有规则出现；只用现有句
	print("[PRESSURE3] power on flash")
	_play_sfx("fluo_start")
	# 先套用通电状态（荧光记号出现），再闪顶灯
	_apply_power()
	GameState.say("咔哒——灯亮了。南墙上好像有什么东西在发光。")
	if not pressure3_done:
		pressure3_done = true
		# 闪两下：每次约 0.12 秒（暗→亮）
		for _i in 2:
			ceiling_light.light_energy = CEIL_ENERGY * 0.15
			ceiling_fill.light_energy = 1.1 * 0.15
			await get_tree().create_timer(0.12).timeout
			ceiling_light.light_energy = CEIL_ENERGY
			ceiling_fill.light_energy = 1.1
			await get_tree().create_timer(0.12).timeout
		# 落到标准
		if not alarm_active:
			_apply_power()
		await get_tree().create_timer(0.15).timeout
		_play_sfx("metal_clink")


func _pressure_event4a_drawer() -> void:
	if pressure4a_done or GameState.has_item("card"):
		return
	pressure4a_done = true
	print("[PRESSURE4A] drawer / locker thud")
	# 挂锁弹开之后柜内闷响；2 号柜门轻震 ≤2° 后回关闭
	await get_tree().create_timer(0.15).timeout
	_play_sfx("locker_thud")
	var door: Node3D = locker_doors[2]
	if door and not GameState.locker2_open:
		var base_y: float = door.rotation_degrees.y
		var base_pos: Vector3 = door.position
		# 柜门枢轴在北侧（靠 1 号柜一侧），门板沿 -Z 伸出；绕 Y 轴转动时自由边主要沿 X（朝向玩家）移动，
		# 正对柜门看几乎只是远近变化，所以再叠加沿门面方向（局部 Z）的小幅来回位移，让两侧门缝和门边左右抖动。
		# 位移只在事件期间存在，结束后回到原位；不打开柜子，Y 轴角度始终 <=2 度。
		# 节奏：两侧各到最大幅度并短暂停一下，来回两次再衰减回原位，让“震了一下”的来回更清楚。
		# 幅度不变（Z 最大 0.026 m，Y 最大 1.8°），[角度, Z 位移, 过渡时长, 停顿时长]。
		var shake := [
			[1.8, 0.026, 0.06, 0.05],
			[-1.8, -0.026, 0.09, 0.05],
			[1.8, 0.026, 0.09, 0.05],
			[-1.6, -0.022, 0.09, 0.04],
			[0.8, 0.010, 0.07, 0.0],
			[0.0, 0.0, 0.07, 0.0],
		]
		var tw := create_tween()
		for k in shake:
			tw.tween_property(door, "rotation_degrees:y", base_y + float(k[0]), float(k[2]))
			tw.parallel().tween_property(door, "position:z", base_pos.z + float(k[1]), float(k[2]))
			if float(k[3]) > 0.0:
				tw.tween_interval(float(k[3]))
		tw.tween_callback(func() -> void:
			door.rotation_degrees.y = base_y
			door.position = base_pos
			print("[PRESSURE4A] shake end rot_y=", door.rotation_degrees.y, " pos=", door.position, " locker2_open=", GameState.locker2_open))
	# 约 1 秒后再显示压迫句 2 秒
	await get_tree().create_timer(1.0).timeout
	if not GameState.has_item("card"):
		GameState.say("2 号柜里响了一下。")
		message_timer = 2.0


func _pressure_event4b_locker2() -> void:
	if pressure4b_done or GameState.has_item("card"):
		return
	pressure4b_done = true
	print("[PRESSURE4B] locker open chirp")
	# 柜门金属声已在调用方播放；之后短提示音；告警灯红亮 0.3 秒后熄灭；不启动警报
	await get_tree().create_timer(0.35).timeout
	_play_sfx("alarm_chirp")
	_set_led(alarm_lens, ALARM_RED, 2.2)
	if alarm_light:
		alarm_light.light_energy = 0.55
	await get_tree().create_timer(0.3).timeout
	if not alarm_active:
		_set_led(alarm_lens, Color(0.25, 0.06, 0.05), 0.0)
		if alarm_light:
			alarm_light.light_energy = 0.0


func _begin_ending() -> void:
	ending_active = true
	ending_phase = "hold"
	ending_timer = 1.5
	ending_index = -1
	# 中间下方显示通关句
	if win_banner == null:
		win_banner = Label.new()
		win_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		win_banner.add_theme_font_size_override("font_size", 22)
		win_banner.add_theme_color_override("font_color", Color(0.95, 0.93, 0.82, 0.95))
		win_banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		win_banner.add_theme_constant_override("shadow_offset_x", 1)
		win_banner.add_theme_constant_override("shadow_offset_y", 1)
		win_banner.position = Vector2(140, 620)
		win_banner.size = Vector2(1000, 40)
		hud.add_child(win_banner)
	win_banner.text = "警报解除。你逃出了值班室。"
	win_banner.visible = true
	message_label.text = ""
	print("[ENDING] hold 1.5s")


func _set_ending_hud_hidden(hide: bool) -> void:
	# 结局出字期间藏掉准心、左上角目标、左下角背包、手电提示和第一人称双手（含手电筒）
	ending_hud_hidden = hide
	for c in [crosshair_dot, objective_label, objective_bar, obj_bg, inventory_box, flash_hint, message_label, prompt_label]:
		if c:
			c.visible = not hide
	if fp_arms:
		fp_arms.visible = not hide


func _update_ending(delta: float) -> void:
	if not ending_active:
		return
	if ending_phase == "hold":
		ending_timer -= delta
		if ending_timer <= 0.0:
			_ending_show_overlay()
	elif ending_phase == "text":
		ending_timer -= delta
		if ending_timer <= 0.0:
			_ending_advance()


func _ending_show_overlay() -> void:
	ending_phase = "text"
	ending_index = -1
	if win_banner:
		win_banner.visible = false
	ending_overlay = ColorRect.new()
	# 暗幕下要能看出走廊的墙和地面，暗幕不透明度由 0.72 降到 0.55（只作用于结局暗幕，不改光照标准）
	ending_overlay.color = Color(0, 0, 0, ENDING_OVERLAY_ALPHA)
	ending_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ending_overlay)
	_set_ending_hud_hidden(true)
	ending_title = Label.new()
	ending_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_title.add_theme_font_size_override("font_size", 40)
	ending_title.add_theme_color_override("font_color", Color(0.93, 0.94, 0.96, 1.0))
	ending_title.position = Vector2(140, 160)
	ending_title.size = Vector2(1000, 56)
	ending_overlay.add_child(ending_title)
	ending_body = Label.new()
	ending_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_body.add_theme_font_size_override("font_size", 20)
	ending_body.add_theme_color_override("font_color", Color(0.90, 0.91, 0.93, 1.0))
	ending_body.position = Vector2(120, 240)
	ending_body.size = Vector2(1040, 280)
	ending_overlay.add_child(ending_body)
	ending_hint = Label.new()
	ending_hint.text = "E / 左键 继续"
	ending_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending_hint.add_theme_font_size_override("font_size", 14)
	ending_hint.add_theme_color_override("font_color", Color(0.7, 0.72, 0.75, 0.55))
	ending_hint.position = Vector2(140, 560)
	ending_hint.size = Vector2(1000, 28)
	ending_overlay.add_child(ending_hint)
	_ending_show_segment()


func _ending_show_segment() -> void:
	ending_timer = ENDING_SEG_SEC
	if ending_index < 0:
		ending_title.text = ENDING_TITLE
		ending_body.text = ""
		ending_body.modulate.a = 0.0
		ending_title.modulate = Color(1, 1, 1, 0)
		var tw := create_tween()
		tw.tween_property(ending_title, "modulate:a", 1.0, 0.45)
	else:
		ending_title.text = ENDING_TITLE
		ending_title.modulate = Color(1, 1, 1, 1)
		ending_body.text = ENDING_PARA5_DISPLAY if ending_index == 4 else ENDING_PARAS[ending_index]
		ending_body.modulate = Color(1, 1, 1, 0)
		var tw2 := create_tween()
		tw2.tween_property(ending_body, "modulate:a", 1.0, 0.4)
		if ending_index == 4:
			_ending_play_door_sounds()




func _ending_play_door_sounds() -> void:
	_play_sfx("door_close")
	await get_tree().create_timer(0.35).timeout
	_play_sfx("chair_scrape")


func _ending_advance() -> void:
	if ending_phase != "text":
		return
	if ending_index < 4:
		ending_index += 1
		_ending_show_segment()
	else:
		_ending_finish()


func _ending_finish() -> void:
	ending_phase = "done"
	ending_timer = 9999.0
	if ending_hint:
		ending_hint.visible = false
	if ending_restart == null:
		ending_restart = Button.new()
		ending_restart.text = "重新开始（R）"
		ending_restart.position = Vector2(540, 600)
		ending_restart.size = Vector2(200, 48)
		ending_restart.pressed.connect(func(): get_tree().reload_current_scene())
		if ending_overlay:
			ending_overlay.add_child(ending_restart)
		else:
			hud.add_child(ending_restart)
	ending_restart.visible = true
	print("[ENDING] done, press R")


# ---------------------------------------------------------------- 自动化试玩与截图

func _aim_at(p: Vector3) -> void:
	var cam: Camera3D = player.camera
	var from := cam.global_position
	var d := (p - from).normalized()
	player.rotation.y = atan2(-d.x, -d.z)
	cam.rotation = Vector3(asin(clampf(d.y, -1, 1)), 0, 0)


func _walk_to(target: Vector3, timeout := 8.0) -> void:
	var t := 0.0
	while t < timeout:
		var d := target - player.global_position
		d.y = 0
		if d.length() < 0.15:
			break
		player.velocity.x = d.normalized().x * 3.0
		player.velocity.z = d.normalized().z * 3.0
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	player.velocity.x = 0
	player.velocity.z = 0
	var left := target - player.global_position
	left.y = 0
	if left.length() > 0.2:
		player.global_position = Vector3(target.x, player.global_position.y, target.z)
		await get_tree().physics_frame


func _try_interact(expect_kind: String) -> Node:
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.ray.force_raycast_update()
	var t = player.get_target()
	if t == null:
		var c = player.ray.get_collider()
		print("[AUTOPLAY] no target, expected ", expect_kind, " collider=", c, " parent=", c.get_parent().name if c else "-", " pos=", player.global_position)
		return null
	print("[AUTOPLAY] looking at ", t.get_parent().name, " kind=", t.get("kind"), " expect=", expect_kind)
	_on_interacted(t)
	await get_tree().process_frame
	return t


func _shot(name_: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	img.save_png("%s/%s.png" % [SHOT_DIR, name_])
	print("[SHOT] ", name_)


func _look_target_name() -> String:
	player.ray.force_raycast_update()
	var t = player.get_target()
	return str(t.get("kind")) if t else "-"



func _freeze_hand_mid(anim_name: String, mid := 0.45) -> void:
	if fp_anim == null or not fp_anim.has_animation(anim_name):
		return
	hand_shot_hold = true
	fp_anim.play(anim_name)
	var anim_res: Animation = fp_anim.get_animation(anim_name)
	fp_anim.seek(anim_res.length * mid, true)
	fp_anim.pause()
	var sk := fp_arms.find_child("Skeleton3D", true, false) as Skeleton3D if fp_arms else null
	if sk == null:
		return
	# 中段道具强制可见
	for bone_name in ["card_prop", "key_prop"]:
		var bi := sk.find_bone(bone_name)
		if bi < 0:
			continue
		var need := anim_name == "fp_swipe_card" or anim_name == "fp_pickup_card"
		if bone_name == "key_prop":
			need = anim_name == "fp_unlock_locker2"
		if need:
			sk.set_bone_pose_scale(bi, Vector3.ONE)
	# 刷卡中段：左前臂外移一点，避免挡住读卡器/准星，但不收回成待机握拳
	if anim_name == "fp_swipe_card":
		var fi := sk.find_bone("forearm.L")
		if fi >= 0:
			var p := sk.get_bone_pose_position(fi)
			# 更靠左、略低，保留持卡高度
			sk.set_bone_pose_position(fi, Vector3(-0.20, -0.34, -0.12))
		if fp_arms:
			# 整臂稍右移，给准星/读卡器让出中心
			fp_arms.position = Vector3(0.04, 0.14, 0.02)

func _run_shots() -> void:
	# qa_fix2：真实交互调试截图（非摆拍 seek）
	await get_tree().create_timer(0.8).timeout
	await _shot("qa_fix2_spawn_poweroff")

	# 低头看身体：脚下原点、只隐藏头；FOV 75→108 + 身体后移 0.22（去后 60° 只剩鞋尖，故保留）
	GameState.power_on = true
	_apply_power()
	player.position = Vector3(0, 0.05, -3.0)
	player.rotation.y = PI
	player.camera.rotation = Vector3(deg_to_rad(-60), 0, 0)
	await get_tree().create_timer(0.35).timeout
	await _shot("qa_fix2_lookdown_60")
	player.camera.rotation = Vector3(deg_to_rad(-80), 0, 0)
	await get_tree().create_timer(0.35).timeout
	await _shot("qa_fix2_lookdown_80")
	player.camera.rotation = Vector3.ZERO

	# 断电左手确认
	GameState.power_on = false
	_apply_power()
	player.position = Vector3(0, 0.05, -3.0)
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	await _shot("qa_fix2_spawn_poweroff_hands")

	# —— 真实流程 ——
	# 读日志
	await _walk_to(Vector3(-1.6, 0, 0.8))
	_aim_at(Vector3(-2.65, 0.76, 0.8))
	await _try_interact("log")
	await get_tree().create_timer(0.25).timeout
	_close_modal()

	# 配电箱：真实按 E，面板出现前拍手中段
	await _walk_to(Vector3(-1.5, 0, 2.8))
	_aim_at(Vector3(-1.5, 1.4, 3.9))
	await _try_interact("power")
	# 截图流程接管：取消延迟弹面板，先拍到手再出面板
	pending_action = "shot_hold"
	await get_tree().create_timer(0.15).timeout
	_freeze_hand_mid("fp_open_powerbox", 0.38)
	await _shot("qa_fix2_hand_powerbox")
	hand_shot_hold = false
	if fp_anim and fp_anim.has_animation("fp_open_powerbox"):
		fp_anim.play()
	pending_action = ""
	_show_keypad("power", "配电箱密码（4 位）")
	await get_tree().create_timer(0.15).timeout
	_submit_code("power", "2317")
	await get_tree().create_timer(0.35).timeout

	# 抽屉：输入 314 后，抽屉拉开 + 拉抽屉动作中段
	await _walk_to(Vector3(-1.4, 0, 1.15))
	_aim_at(Vector3(-2.36, 0.52, 1.15))
	await _try_interact("drawer")
	await get_tree().create_timer(0.2).timeout
	_submit_code("drawer", "314")
	# 抽屉滑出 0.6s、拉抽屉动画 1.0s：约 0.45s 时抽屉已开、手在中段
	_aim_at(Vector3(-2.36, 0.55, 1.15))
	await get_tree().create_timer(0.35).timeout
	_freeze_hand_mid("fp_pull_drawer", 0.50)
	await _shot("qa_fix2_hand_drawer")
	hand_shot_hold = false
	if fp_anim and fp_anim.has_animation("fp_pull_drawer"):
		fp_anim.play()
	await get_tree().create_timer(0.5).timeout
	if key_nodes.size() > 0:
		_aim_at(key_nodes[0].global_position)
	await _try_interact("key")
	await get_tree().create_timer(0.2).timeout

	# 开 2 号柜：真实用钥匙
	await _walk_to(Vector3(1.6, 0, 0.5))
	_aim_at(Vector3(2.49, 1.0, 0.5))
	await _try_interact("locker2")
	await get_tree().create_timer(0.15).timeout
	_freeze_hand_mid("fp_unlock_locker2", 0.45)
	await _shot("qa_fix2_hand_locker2")
	hand_shot_hold = false
	if fp_anim and fp_anim.has_animation("fp_unlock_locker2"):
		fp_anim.play()
	# 等开锁动画结束、柜门打开，再拍目标文字（卡仍在）
	await get_tree().create_timer(0.7).timeout
	if fp_anim:
		fp_anim.play("fp_idle")
	_aim_at(Vector3(2.49, 1.15, 0.5))
	await get_tree().create_timer(0.2).timeout
	await _shot("qa_fix2_objective_take_card")

	# 拿门禁卡
	if card_nodes.size() > 0:
		_aim_at(card_nodes[0].global_position)
	if card_nodes.size() > 0:
		_aim_at(card_nodes[0].global_position)
	await _try_interact("card")
	await get_tree().create_timer(0.10).timeout
	_freeze_hand_mid("fp_pickup_card", 0.50)
	# 世界里的卡已被收起，但手部 card_prop 应在中段可见；镜头仍对准柜内
	_aim_at(Vector3(2.49, 1.15, 0.5))
	await _shot("qa_fix2_hand_card")
	hand_shot_hold = false
	if fp_anim and fp_anim.has_animation("fp_pickup_card"):
		fp_anim.play()
	await get_tree().create_timer(0.35).timeout

	# 刷卡：真实按 E，卡可见中段（开门前）
	await _walk_to(Vector3(1.75, 0, 2.9))
	_aim_at(Vector3(1.75, 1.2, 3.97))
	await _try_interact("reader")
	# 截图流程接管：取消延迟开门，先拍持卡中段
	pending_action = "shot_hold"
	await get_tree().create_timer(0.10).timeout
	# 稍退半步，避免左臂占满画面
	player.position = Vector3(1.75, 0.05, 2.55)
	_aim_at(Vector3(1.75, 1.25, 3.97))
	_freeze_hand_mid("fp_swipe_card", 0.42)
	await _shot("qa_fix2_hand_swipe")
	hand_shot_hold = false
	if fp_anim and fp_anim.has_animation("fp_swipe_card"):
		fp_anim.play()
	pending_action = ""
	_open_exit()
	await get_tree().create_timer(0.8).timeout
	await _walk_to(Vector3(1.0, 0, 5.0), 6.0)
	await get_tree().create_timer(0.3).timeout
	print("[FIX2] won=", GameState.won, " objective=", objective_label.text if objective_label else "-", " door=", GameState.door_open)
	get_tree().quit(0 if GameState.won else 1)



func _live_wait_anim(anim_name: String, mid := 0.45, timeout := 1.5) -> void:
	# 只读：等动画自然播到中段，不 seek、不暂停、不改骨骼
	var t := 0.0
	while t < timeout:
		if fp_anim and String(fp_anim.current_animation) == anim_name:
			if fp_anim.current_animation_position >= mid:
				break
		await get_tree().process_frame
		t += get_process_delta_time()
	var sk := fp_arms.find_child("Skeleton3D", true, false) as Skeleton3D if fp_arms else null
	if sk:
		print("[LIVE] anim=", fp_anim.current_animation, " pos=", snappedf(fp_anim.current_animation_position, 0.001),
			" modal=", modal_open, " pending=", pending_action,
			" card_scale=", sk.get_bone_pose_scale(sk.find_bone("card_prop")),
			" forearm.L=", sk.get_bone_pose_position(sk.find_bone("forearm.L")),
			" fp_arms.pos=", fp_arms.position, " player=", player.global_position)


func _live_lookdown_shots(suffix: String) -> void:
	# 只改镜头俯仰（等同玩家低头），不动玩家位置和朝向
	for p in [60, 80]:
		player.camera.rotation.x = deg_to_rad(-p)
		await get_tree().create_timer(0.5).timeout
		await _shot("qa_fix4_lookdown_%d%s" % [p, suffix])
	player.camera.rotation.x = 0.0
	await get_tree().create_timer(0.3).timeout


func _run_live() -> void:
	# qa_fix4：实机调试截图。真实交互 + 等待动画自然播放；只读截图，不 seek、不改骨骼/手臂节点
	await get_tree().create_timer(0.8).timeout

	# 断电（开局）：在出生点低头 60°/80°
	await _walk_to(Vector3(0, 0, -3.0))
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	await _live_lookdown_shots("_poweroff")

	await _walk_to(Vector3(-1.6, 0, 0.8))
	_aim_at(Vector3(-2.65, 0.76, 0.8))
	await _try_interact("log")
	await get_tree().create_timer(0.25).timeout
	_close_modal()

	# 配电箱通电
	await _walk_to(Vector3(-1.5, 0, 2.8))
	_aim_at(Vector3(-1.5, 1.4, 3.9))
	await _try_interact("power")
	var g := 0.0
	while not modal_open and g < 3.0:
		await get_tree().create_timer(0.05).timeout
		g += 0.05
	await get_tree().create_timer(0.1).timeout
	_submit_code("power", "2317")
	await get_tree().create_timer(0.6).timeout
	print("[LIVE] power_on=", GameState.power_on)

	# 通电：出生点低头 60°/80°
	await _walk_to(Vector3(0, 0, -3.0))
	player.rotation.y = PI
	await get_tree().create_timer(0.3).timeout
	await _live_lookdown_shots("")

	# 通电南墙荧光
	await _walk_to(Vector3(-0.2, 0, -1.6))
	_aim_at(Vector3(0.4, 1.6, -4.0))
	await get_tree().create_timer(0.4).timeout
	await _shot("qa_fix4_south_poweron")

	await _walk_to(Vector3(-1.4, 0, 1.15))
	_aim_at(Vector3(-2.36, 0.52, 1.15))
	await _try_interact("drawer")
	await get_tree().create_timer(0.2).timeout
	_submit_code("drawer", "314")
	await get_tree().create_timer(1.2).timeout
	if key_nodes.size() > 0:
		_aim_at(key_nodes[0].global_position)
	await _try_interact("key")
	await get_tree().create_timer(0.4).timeout

	await _walk_to(Vector3(1.6, 0, 0.5))
	_aim_at(Vector3(2.49, 1.0, 0.5))
	await _try_interact("locker2")
	await get_tree().create_timer(1.2).timeout
	if card_nodes.size() > 0:
		_aim_at(card_nodes[0].global_position)
	await _try_interact("card")
	await get_tree().create_timer(0.8).timeout

	# 刷卡：真实按 E，站在交互位置不动，等动画自然播到各时刻截连续帧
	await _walk_to(Vector3(1.75, 0, 2.9))
	_aim_at(Vector3(1.75, 1.2, 3.97))
	await _try_interact("reader")
	for tt in [0.25, 0.33, 0.42]:
		await _live_wait_anim("fp_swipe_card", tt)
		await _shot("qa_fix4_hand_swipe_live_%d" % int(round(tt * 100)))
		if is_equal_approx(tt, 0.33):
			var img := get_viewport().get_texture().get_image()
			img.save_png(SHOT_DIR + "/qa_fix4_hand_swipe_live.png")
			print("[SHOT] qa_fix4_hand_swipe_live")
		print("[SEQ] shot t=", tt, " pos=", snappedf(fp_anim.current_animation_position, 0.001), " pending=", pending_action, " door=", GameState.door_open)
	await get_tree().create_timer(1.2).timeout
	print("[LIVE] door_open=", GameState.door_open)
	await _walk_to(Vector3(1.0, 0, 5.0), 6.0)
	await get_tree().create_timer(0.3).timeout
	await _shot("qa_fix4_won")
	print("[LIVE] won=", GameState.won)
	get_tree().quit(0 if GameState.won else 1)


func _run_autoplay() -> void:
	await get_tree().create_timer(0.8).timeout
	await _shot("01_start_dark")
	# 顺序锁定检查
	await _walk_to(Vector3(1.75, 0, 2.9))
	_aim_at(Vector3(1.75, 1.2, 3.97))
	await _try_interact("reader")
	await _walk_to(Vector3(1.6, 0, 0.5))
	_aim_at(Vector3(2.49, 1.0, 0.5))
	await _try_interact("locker2")
	print("[AUTOPLAY] highlight target=", _look_target_name())
	await _shot("02_locker2_locked")
	# 1. 读日志
	await _walk_to(Vector3(-1.6, 0, 0.8))
	_aim_at(Vector3(-2.65, 0.76, 0.8))
	await _try_interact("log")
	await get_tree().create_timer(0.4).timeout
	await _shot("03_log")
	_close_modal()
	# 配电箱
	await _walk_to(Vector3(-1.5, 0, 2.8))
	_aim_at(Vector3(-1.5, 1.4, 3.9))
	await _try_interact("power")
	# 手部中段后才出面板
	var ap_guard := 0.0
	while pending_action == "power_keypad" and ap_guard < 1.5:
		await get_tree().create_timer(0.05).timeout
		ap_guard += 0.05
	await get_tree().create_timer(0.15).timeout
	await _shot("03b_power_keypad")
	_submit_code("power", "1111")
	_submit_code("power", "2317")
	await get_tree().create_timer(0.4).timeout
	await _shot("04_power_on")
	# 2. 荧光记号
	await _walk_to(Vector3(0.3, 0, -2.2))
	_aim_at(Vector3(0.4, 1.6, -4.0))
	await get_tree().create_timer(0.3).timeout
	await _shot("05_fluorescent")
	# 3. 抽屉
	await _walk_to(Vector3(-1.4, 0, 1.15))
	_aim_at(Vector3(-2.36, 0.52, 1.15))
	await _try_interact("drawer")
	await get_tree().create_timer(0.4).timeout
	_submit_code("drawer", "123")
	_submit_code("drawer", "314")
	await get_tree().create_timer(1.0).timeout
	await _shot("06_drawer_open")
	_aim_at(key_nodes[0].global_position)
	await _try_interact("key")
	# 开 2 号柜
	await _walk_to(Vector3(1.6, 0, 0.5))
	_aim_at(Vector3(2.49, 1.0, 0.5))
	await _try_interact("locker2")
	await get_tree().create_timer(1.0).timeout
	await _shot("07_locker2_open")
	_aim_at(card_nodes[0].global_position)
	await _try_interact("card")
	await get_tree().create_timer(0.6).timeout
	await _shot("v4_alarm_after_card")
	await get_tree().create_timer(0.45).timeout
	await _shot("v4_alarm_after_card_b")
	await get_tree().create_timer(0.45).timeout
	await _shot("v4_alarm_after_card_c")
	print("[AUTOPLAY] alarm objective=", objective_label.text, " timer=", timer_label.text)
	# 4. 刷卡
	await _walk_to(Vector3(1.75, 0, 2.9))
	_aim_at(Vector3(1.75, 1.2, 3.97))
	await _try_interact("reader")
	ap_guard = 0.0
	while pending_action == "swipe" and ap_guard < 1.5:
		await get_tree().create_timer(0.05).timeout
		ap_guard += 0.05
	await get_tree().create_timer(1.0).timeout
	await _shot("08_door_open")
	await _walk_to(Vector3(1.0, 0, 5.0), 6.0)
	_aim_at(Vector3(1.0, 1.4, 7.3))
	await get_tree().create_timer(0.5).timeout
	await _shot("09_won")
	print("[AUTOPLAY] endpos=", player.global_position, " done won=", GameState.won, " inventory=", GameState.inventory)
	get_tree().quit(0 if GameState.won else 1)


# ---- 调试截图：脚本驱动，摆机位截图，不改玩法 ----
func _fq_place(pos: Vector3, aim: Vector3) -> void:
	player.position = pos
	player.velocity = Vector3.ZERO
	player.rotation.y = PI
	player.camera.rotation = Vector3.ZERO
	_aim_at(aim)

func _fq_power(on: bool) -> void:
	GameState.power_on = on
	_apply_power()
	flash_on = not on
	if flashlight:
		flashlight.visible = flash_on

func _run_formalqa() -> void:
	await get_tree().create_timer(0.9).timeout
	_fq_power(false)
	_fq_place(Vector3(0, 0.05, -3.0), Vector3(1.0, 1.6, 4.0))
	await get_tree().create_timer(0.5).timeout
	await _shot("fq_01_spawn_poweroff")
	_fq_power(true)
	await get_tree().create_timer(0.6).timeout
	await _shot("fq_02_spawn_poweron")
	# 通电南墙
	_fq_place(Vector3(0.3, 0.05, -2.2), Vector3(0.4, 1.55, -4.0))
	await get_tree().create_timer(0.5).timeout
	await _shot("fq_03_south_poweron")
	# 断电南墙近照（手电）
	_fq_power(false)
	await get_tree().create_timer(0.6).timeout
	await _shot("fq_04_south_poweroff")
	# 断电手电照东墙钟面
	_fq_place(Vector3(1.1, 0.05, 1.75), Vector3(2.95, 2.15, 1.75))
	await get_tree().create_timer(0.5).timeout
	await _shot("fq_05_clock_poweroff")
	# 第三人称全身（断电 / 通电）
	_fq_place(Vector3(0, 0.05, -3.0), Vector3(1.0, 1.6, 4.0))
	_toggle_view()
	await get_tree().create_timer(0.5).timeout
	await _shot("fq_05b_thirdperson_poweroff")
	_fq_power(true)
	await get_tree().create_timer(0.5).timeout
	await _shot("fq_05c_thirdperson_poweron")
	_toggle_view()
	_fq_power(false)
	await get_tree().create_timer(0.4).timeout
	# 断电出生点低头
	_fq_place(Vector3(0, 0.05, -3.0), Vector3(1.0, 1.6, 4.0))
	for p in [60, 80]:
		player.camera.rotation.x = deg_to_rad(-p)
		await get_tree().create_timer(0.5).timeout
		print("[FQ] lookdown poweroff ", p, " pitch=", rad_to_deg(player.camera.rotation.x), " fov=", player.camera.fov, " body_pos=", body_model.position, " body_rot=", body_model.rotation)
		await _shot("fq_06_lookdown_%d_poweroff" % p)
	# 通电出生点低头
	_fq_power(true)
	player.camera.rotation = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	for p in [60, 80]:
		player.camera.rotation.x = deg_to_rad(-p)
		await get_tree().create_timer(0.5).timeout
		await _shot("fq_07_lookdown_%d_poweron" % p)
	player.camera.rotation = Vector3.ZERO
	# 真实交互流程：配电箱（先恢复断电，保证开箱手部动作真实触发）
	_fq_power(false)
	await get_tree().create_timer(0.4).timeout
	await _walk_to(Vector3(-1.6, 0, 0.8))
	_aim_at(Vector3(-2.65, 0.76, 0.8))
	await _try_interact("log")
	await get_tree().create_timer(0.25).timeout
	_close_modal()
	await _walk_to(Vector3(-1.5, 0, 2.8))
	_aim_at(Vector3(-1.5, 1.4, 3.9))
	await _try_interact("power")
	await _live_wait_anim("fp_open_powerbox", 0.35)
	await _shot("fq_08_powerbox_hand")
	var g := 0.0
	while not modal_open and g < 3.0:
		await get_tree().create_timer(0.05).timeout
		g += 0.05
	await get_tree().create_timer(0.1).timeout
	_submit_code("power", "2317")
	await get_tree().create_timer(0.6).timeout
	print("[FQ] power_on=", GameState.power_on)
	# 抽屉
	await _walk_to(Vector3(-1.4, 0, 1.15))
	_aim_at(Vector3(-2.36, 0.52, 1.15))
	await _try_interact("drawer")
	await get_tree().create_timer(0.2).timeout
	_submit_code("drawer", "314")
	await get_tree().create_timer(1.2).timeout
	if key_nodes.size() > 0:
		_aim_at(key_nodes[0].global_position)
	await get_tree().create_timer(0.3).timeout
	await _shot("fq_09_drawer_key")
	await _try_interact("key")
	await get_tree().create_timer(0.4).timeout
	# 2 号柜
	await _walk_to(Vector3(1.6, 0, 0.5))
	_aim_at(Vector3(2.49, 1.0, 0.5))
	await _try_interact("locker2")
	await get_tree().create_timer(1.2).timeout
	if card_nodes.size() > 0:
		_aim_at(card_nodes[0].global_position)
	await get_tree().create_timer(0.3).timeout
	await _shot("fq_10_locker2_card")
	await _try_interact("card")
	await get_tree().create_timer(0.8).timeout
	print("[FQ] alarm_active=", alarm_active)
	# 警报态：出生点朝出口
	_fq_place(Vector3(0, 0.05, -3.0), Vector3(1.0, 1.6, 4.0))
	for i in 6:
		await get_tree().create_timer(0.3).timeout
		await _shot("fq_11_alarm_spawn_%d" % i)
	# 警报态：柜子前朝北门/椅子
	_fq_place(Vector3(0.2, 0.05, 0.6), Vector3(1.0, 1.2, 4.0))
	for i in 4:
		await get_tree().create_timer(0.3).timeout
		await _shot("fq_12_alarm_exit_%d" % i)
	await _walk_to(Vector3(1.75, 0, 2.9))
	_aim_at(Vector3(1.75, 1.2, 3.97))
	await _try_interact("reader")
	await get_tree().create_timer(2.0).timeout
	print("[FQ] door_open=", GameState.door_open)
	await _walk_to(Vector3(1.0, 0, 5.0), 6.0)
	await get_tree().create_timer(0.3).timeout
	await _shot("fq_13_won")
	print("[FQ] won=", GameState.won)
	get_tree().quit(0 if GameState.won else 1)


func _set_crosshair(targeted: bool) -> void:
	var ch := crosshair_dot as Crosshair
	if ch and ch.targeted != targeted:
		ch.targeted = targeted
		ch.queue_redraw()


class Crosshair extends Control:
	## 小十字准心：先画深色描边，再画浅色十字与中心点；对准可交互物时变为淡青色
	var targeted := false

	func _draw() -> void:
		var c := size * 0.5
		var outline := Color(0.0, 0.0, 0.0, 0.85)
		var fill := Color(0.55, 0.95, 1.0, 1.0) if targeted else Color(0.97, 0.98, 1.0, 0.95)
		var gap := 3.0
		var arm := 6.0
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = c + d * gap
			var b: Vector2 = c + d * (gap + arm)
			draw_line(a, b, outline, 4.0, false)
		draw_circle(c, 2.6, outline)
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
			var a: Vector2 = c + d * gap
			var b: Vector2 = c + d * (gap + arm)
			draw_line(a, b, fill, 2.0, false)
		draw_circle(c, 1.4, fill)



func _v2_shot(name_: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [V2_SHOT_DIR, name_]
	img.save_png(path)
	print("[V2SHOT] ", path)


func _run_v2shots() -> void:
	DirAccess.make_dir_recursive_absolute(V2_SHOT_DIR)
	player.global_position = Vector3(0.0, 0.1, 0.0)
	await get_tree().create_timer(0.3).timeout
	# 事件1：等 6 秒敲门
	while not pressure1_done:
		await get_tree().process_frame
	await get_tree().create_timer(0.08).timeout
	await _v2_shot("pressure1_knock")
	# 事件2：第一次关日志
	GameState.add_item("log")
	_show_text_panel("值班日志", "测试关闭")
	await get_tree().create_timer(0.4).timeout
	_close_modal()
	await get_tree().create_timer(0.55).timeout
	await _v2_shot("pressure2_log_close")
	# 事件3：通电闪灯
	_submit_code("power", "2317")
	await get_tree().create_timer(0.18).timeout
	await _v2_shot("pressure3_power_flash")
	await get_tree().create_timer(0.7).timeout
	# 事件4a：开抽屉
	_submit_code("drawer", "314")
	await get_tree().create_timer(0.35).timeout
	await _v2_shot("pressure4a_drawer_locker_thud")
	await get_tree().create_timer(1.3).timeout
	await _v2_shot("pressure4a_message")
	# 事件4b：直接打开 2 号柜（不依赖射线）
	GameState.add_item("key")
	GameState.select_slot(GameState.inventory.find("key"))
	GameState.locker2_open = true
	GameState.remove_item("key")
	GameState.changed.emit()
	create_tween().tween_property(locker_doors[2], "rotation_degrees:y", -110.0, 0.7).set_trans(Tween.TRANS_QUAD)
	_set_group_active(card_nodes, true)
	_play_sfx("locker_open")
	GameState.say("用钥匙打开了 2 号柜。")
	_pressure_event4b_locker2()
	await get_tree().create_timer(0.45).timeout
	await _v2_shot("pressure4b_locker2_beacon")
	# 拿卡启动警报
	GameState.add_item("card")
	_set_group_active(card_nodes, false)
	_play_sfx("pickup")
	_start_alarm()
	await get_tree().create_timer(0.35).timeout
	# 刷卡开门
	GameState.select_slot(GameState.inventory.find("card"))
	_open_exit()
	await get_tree().create_timer(1.0).timeout
	# 走进走廊触发区
	var trig: Node3D = level.get_node("MARK_ExitTrigger")
	player.global_position = trig.global_position + Vector3(0.0, 0.1, 0.15)
	# 朝走廊方向（+Z）看：Godot 里 rotation.y = 0 朝向 -Z（回望值班室），故取 PI
	player.rotation.y = PI
	player.camera.rotation = Vector3.ZERO
	await get_tree().create_timer(0.5).timeout
	if not GameState.won:
		# 强制触发通关（若 Area 未碰到）
		_on_exit_entered(player)
		await get_tree().create_timer(0.2).timeout
	await _v2_shot("ending_hold_corridor")
	while ending_phase != "text" and ending_active:
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	# 确保标题已淡入
	if ending_title:
		ending_title.modulate.a = 1.0
	await _v2_shot("ending_title")
	while ending_index < 4 and ending_phase == "text":
		_ending_advance()
		await get_tree().create_timer(0.5).timeout
	if ending_body:
		ending_body.modulate.a = 1.0
	await _v2_shot("ending_para5")
	while ending_phase != "done" and ending_active:
		_ending_advance()
		await get_tree().create_timer(0.25).timeout
	await get_tree().create_timer(0.3).timeout
	await _v2_shot("ending_restart")
	print("[V2SHOTS] done won=", GameState.won, " p1=", pressure1_done, " p2=", pressure2_done, " p3=", pressure3_done, " p4a=", pressure4a_done, " p4b=", pressure4b_done, " alarm=", alarm_active, " phase=", ending_phase)
	get_tree().quit(0 if GameState.won and ending_phase == "done" else 1)
