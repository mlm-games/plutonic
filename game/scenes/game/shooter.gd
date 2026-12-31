class_name Shooter extends Node2D

signal planet_shot(planet: Planet)
signal next_planet_tier_changed(tier: int)

@onready var trajectory_line: Line2D = $TrajectoryLine
@onready var current_planet_holder: Node2D = $CurrentPlanetHolder
@onready var aim_indicator: Polygon2D = $AimIndicator

var current_planet: Planet = null
var next_planet_tier: int = 0:
	set(val):
		if next_planet_tier != val:
			next_planet_tier = val
			next_planet_tier_changed.emit(val)

var is_aiming := false
var aim_start_pos := Vector2.ZERO
var aim_current_pos := Vector2.ZERO
var _is_touch_aiming := false
var _aim_pointer_index := -1 # -1 = mouse; >= 0 = InputEventScreenTouch.index

# Controller support
var controller_aim_angle := -PI / 2 # starts upward toward center
var controller_power := 0.0
var controller_charging := false
var is_using_controller := false
const AIM_SPEED := 2.0 # Radians per second
const MAX_CONTROLLER_POWER := 1.0
const CHARGE_RATE := 0.8 # Power per second

const SHOOTER_DISTANCE := 480.0 # Distance from bubble center
const TRAJECTORY_SEGMENTS := 20
const TRAJECTORY_TIME := 0.8

# Keep system edge gestures (Android back / navigation bar) from starting or
# firing a slingshot shot. In the 1080x1920 viewport 84px is ~28dp on a 360dp
# phone, covering Android's back-gesture edge zone.
const EDGE_EXCLUSION_X := 84.0
const EDGE_EXCLUSION_Y := 64.0

func _ready() -> void:
	trajectory_line.visible = false
	
	if GameManager.pending_load_data.is_empty():
		next_planet_tier = _get_random_spawn_tier()
		_spawn_next_planet()
	else:
		next_planet_tier = _get_random_spawn_tier()
		# Will be overridden by restore_from_save

func _spawn_next_planet() -> void:
	# favor smaller ones (make it favor lager ones later in-game)
	current_planet = preload("res://game/scenes/game/planet.tscn").instantiate()
	current_planet.freeze = true
	current_planet.add_to_group("planets")
	current_planet_holder.add_child(current_planet)
	current_planet.tier = next_planet_tier

	next_planet_tier = _get_random_spawn_tier()

func _get_random_spawn_tier() -> int:
	var weights := [40, 30, 15, 10, 5] # Pluto, Moon, Mercury, Mars, Venus
	var total := 0
	for w in weights:
		total += w

	var roll := randi() % total
	var cumulative := 0
	for i in weights.size():
		cumulative += weights[i]
		if roll < cumulative:
			return i
	return 0

func restore_from_save(data: Dictionary) -> void:
	next_planet_tier = data.get("next_planet_tier", _get_random_spawn_tier())
	var curr_tier = data.get("current_planet_tier", -1)
	if curr_tier >= 0:
		if current_planet:
			current_planet.queue_free()
		current_planet = preload("res://game/scenes/game/planet.tscn").instantiate()
		current_planet.freeze = true
		current_planet.add_to_group("planets")
		current_planet_holder.add_child(current_planet)
		current_planet.tier = curr_tier
	else:
		_spawn_next_planet()
	next_planet_tier_changed.emit(next_planet_tier)

func get_next_planet_tier() -> int:
	return next_planet_tier

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]:
		cancel_aim()

func _is_in_edge_exclusion(pos: Vector2) -> bool:
	var vp_size := get_viewport_rect().size
	return (
		pos.x < EDGE_EXCLUSION_X
		or pos.x > vp_size.x - EDGE_EXCLUSION_X
		or pos.y < EDGE_EXCLUSION_Y
		or pos.y > vp_size.y - EDGE_EXCLUSION_Y
	)

func cancel_aim() -> void:
	_cancel_touch_aim()
	controller_charging = false
	controller_power = 0.0
	is_aiming = false
	trajectory_line.visible = false

func _cancel_touch_aim() -> void:
	_is_touch_aiming = false
	_aim_pointer_index = -1
	is_aiming = false
	trajectory_line.visible = false

func _input(event: InputEvent) -> void:
	if not GameManager.is_game_active or current_planet == null:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if not _is_in_edge_exclusion(mb.position):
				_start_touch_aim(mb.position, -1)
		elif _is_touch_aiming and _aim_pointer_index == -1:
			if _is_in_edge_exclusion(mb.position):
				_cancel_touch_aim()
			else:
				_release_touch_shot()

	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if not _is_in_edge_exclusion(st.position) and not _is_touch_aiming and not controller_charging:
				_start_touch_aim(st.position, st.index)
		elif _is_touch_aiming and _aim_pointer_index == st.index:
			if _is_in_edge_exclusion(st.position):
				_cancel_touch_aim()
			else:
				_release_touch_shot()

	elif event is InputEventMouseMotion:
		if _is_touch_aiming and _aim_pointer_index == -1:
			_update_touch_aim(event.position)

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if _is_touch_aiming and _aim_pointer_index == sd.index:
			_update_touch_aim(sd.position)

	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		is_using_controller = true

func _process(delta: float) -> void:
	if not GameManager.is_game_active or current_planet == null:
		return
	
	_handle_controller_input(delta)

func _handle_controller_input(delta: float) -> void:
	var aim_left := Input.is_action_pressed("aim_left")
	var aim_right := Input.is_action_pressed("aim_right")
	var charge_pressed := Input.is_action_pressed("charge_shot")
	
	if aim_left and not aim_right:
		controller_aim_angle -= AIM_SPEED * delta
		is_using_controller = true
	elif aim_right and not aim_left:
		controller_aim_angle += AIM_SPEED * delta
		is_using_controller = true
	
	controller_aim_angle = wrapf(controller_aim_angle, -PI, PI)
	
	if charge_pressed and not is_aiming:
		_cancel_touch_aim()
		controller_charging = true
		is_using_controller = true
		is_aiming = true
		trajectory_line.visible = true
	
	if controller_charging:
		if charge_pressed:
			controller_power = minf(controller_power + CHARGE_RATE * delta, MAX_CONTROLLER_POWER)
			_update_controller_trajectory()
		else:
			_release_controller_shot()
	
	if is_using_controller:
		aim_indicator.rotation = controller_aim_angle - rotation

func _simulate_trajectory(direction: Vector2, power: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var sim_pos := global_position
	var sim_vel := direction * C.SHOOT_FORCE * power
	var dt := TRAJECTORY_TIME / TRAJECTORY_SEGMENTS

	for i in TRAJECTORY_SEGMENTS:
		points.append(sim_pos - global_position) # Local coords
		sim_vel += C.gravity_acceleration(sim_pos) * dt
		sim_pos += sim_vel * dt

	return points

func _update_controller_trajectory() -> void:
	# Direction is independent of shooter position
	var direction := Vector2(cos(controller_aim_angle), sin(controller_aim_angle))
	var power := clampf(controller_power, 0.1, 1.0)

	trajectory_line.points = _simulate_trajectory(direction, power)

func _release_controller_shot() -> void:
	controller_charging = false
	is_aiming = false
	trajectory_line.visible = false
	
	var direction := Vector2(cos(controller_aim_angle), sin(controller_aim_angle))
	var power := clampf(controller_power, 0.1, 1.0)
	
	_shoot(direction, power)
	controller_power = 0.0

func _start_touch_aim(pos: Vector2, pointer_index: int) -> void:
	is_using_controller = false
	_is_touch_aiming = true
	_aim_pointer_index = pointer_index
	is_aiming = true
	aim_start_pos = pos
	aim_current_pos = pos
	trajectory_line.visible = true

func _update_touch_aim(pos: Vector2) -> void:
	aim_current_pos = pos
	_update_touch_trajectory()

func _release_touch_shot() -> void:
	_is_touch_aiming = false
	_aim_pointer_index = -1
	is_aiming = false
	trajectory_line.visible = false

	var direction := (aim_start_pos - aim_current_pos).normalized()
	var power := clampf(aim_start_pos.distance_to(aim_current_pos) / 200.0, 0.1, 1.0)

	if direction.length() < 0.1:
		##TESTING_ONLY: No real aim, shoots toward center
		#direction = (C.BUBBLE_CENTER - global_position).normalized()
		#power = 0.5
		return

	_shoot(direction, power)

func _shoot(direction: Vector2, power: float) -> void:
	if current_planet == null:
		return

	current_planet_holder.remove_child(current_planet)
	get_tree().current_scene.add_child(current_planet)
	current_planet.global_position = global_position

	var force := direction * C.SHOOT_FORCE * power * current_planet.mass
	current_planet.release_into_play()
	current_planet.apply_central_impulse(force)
	current_planet.apply_torque(-direction.x*C.SHOOT_ROT_MULT)
	current_planet.reparent(%PlanetHolder)

	planet_shot.emit(current_planet)
	current_planet = null

	get_tree().create_timer(0.3).timeout.connect(_spawn_next_planet)
	get_tree().create_timer(0.5).timeout.connect(GameManager.save_game_state)

func _update_touch_trajectory() -> void:
	var direction := (aim_start_pos - aim_current_pos).normalized()
	var power := clampf(aim_start_pos.distance_to(aim_current_pos) / 200.0, 0.1, 1.0)

	if direction.length() < 0.1:
		trajectory_line.clear_points()
		return

	trajectory_line.points = _simulate_trajectory(direction, power)

func set_shooter_angle(angle: float) -> void:
	var offset := Vector2(cos(angle), sin(angle)) * SHOOTER_DISTANCE
	global_position = C.BUBBLE_CENTER + offset
	rotation = angle + PI / 2 # Face toward center
	controller_aim_angle = angle + PI # toward bubble center
