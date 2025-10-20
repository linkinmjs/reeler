extends Node2D

@onready var canción: AudioStreamPlayer = $AudioCanción
@onready var logo: Sprite2D = $Logo
"res://OUTPUTS/"
# ================== Shake continuo / single ==================
var _shake_active := false
var _shake_tween: Tween
var _base_pos: Vector2
var _base_rot: float

# ================== Grabador/Reproductor =====================
@export var record_mode := true                     # true = ensayo con audio (graba); false = render Movie Maker (reproduce)
@export var recording_file := "res://OUTPUTS/take1.json"   # archivo de la toma (press/release con timestamps)

var _timeline: Array = []   # cada item: { "t": float, "action": String, "phase": String } ; phase ∈ {"press","release"}
var _next_idx := 0
const _EPS := 0.0005

func _ready() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN) # o WINDOW_MODE_MAXIMIZED
	get_tree().root.content_scale_size = Vector2i(1080, 1920) # fuerza tamaño lógico del viewport
	
	if record_mode:
		start_recording()
	elif  not record_mode:
		load_recording()
	#canción.play(0.0)
	animate_logo_modify_size(Vector2(50, 50))

func _process(_delta: float) -> void:
	# Reproducción de eventos grabados (para Movie Maker / render offline)
	if not record_mode and _next_idx < _timeline.size():
		var t := canción.get_playback_position()
		while _next_idx < _timeline.size() and (t + _EPS) >= float(_timeline[_next_idx]["t"]):
			_dispatch(_timeline[_next_idx])
			_next_idx += 1

	# Si querés seguir mostrando el tiempo en consola, descomenta:
	# print(canción.get_playback_position())

func _unhandled_input(event: InputEvent) -> void:
	
	if event.is_action_pressed("esc"):
		close_app()
	
	# ---- Q: escala (press/release) ----
	if event.is_action_pressed("q"):
		animate_logo_modify_size(Vector2.ONE)
		if record_mode: _record("q", "press")
	if event.is_action_released("q"):
		animate_logo_modify_size(Vector2(50, 50))
		if record_mode: _record("q", "release")

	# ---- E: shake sostenido (press/release) ----
	if event.is_action_pressed("e"):
		animate_logo_shake_start()
		if record_mode: _record("e", "press")
	if event.is_action_released("e"):
		animate_logo_shake_stop()
		if record_mode: _record("e", "release")

	# ---- W: shake “golpe” único (solo press) ----
	if event.is_action_pressed("w"):
		animate_logo_single_shake()
		if record_mode: _record("w", "press")

# ================== API de grabación / reproducción ==========
func start_recording() -> void:
	record_mode = true
	_timeline.clear()
	_next_idx = 0
	# si querés forzar desde 0:
	# canción.stop()
	# canción.play(0.0)

func stop_and_save_recording() -> void:
	var f := FileAccess.open(recording_file, FileAccess.WRITE)
	if f:
		var data := { "events": _timeline }
		f.store_string(JSON.stringify(data))
		f.close()

func load_recording() -> void:
	var f := FileAccess.open(recording_file, FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("events"):
			_timeline = parsed["events"]
			_timeline.sort_custom(func(a, b): return a["t"] < b["t"])
			_next_idx = 0

func start_playback() -> void:
	record_mode = false
	_next_idx = 0
	# Resetea estado visual y shakes
	animate_logo_shake_stop()
	animate_logo_modify_size(Vector2(50, 50))
	# Si querés forzar desde 0:
	# canción.stop()
	# canción.play(0.0)

func _record(action: String, phase: String) -> void:
	_timeline.append({
		"t": canción.get_playback_position(),
		"action": action,
		"phase": phase
	})

func _dispatch(ev: Dictionary) -> void:
	var action := String(ev.get("action", ""))
	var phase := String(ev.get("phase", ""))

	match action:
		"q":
			if phase == "press":
				animate_logo_modify_size(Vector2.ONE)
			elif phase == "release":
				animate_logo_modify_size(Vector2(50, 50))
		"e":
			if phase == "press":
				animate_logo_shake_start()
			elif phase == "release":
				animate_logo_shake_stop()
		"w":
			if phase == "press":
				animate_logo_single_shake()

# ================== Tus animaciones ==========================
func animate_logo_single_shake() -> void:
	var base_pos: Vector2 = logo.position
	var base_rot: float = logo.rotation
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var strength_pos := 6.0        # píxeles de sacudida
	var strength_rot := 3.0        # grados de giro
	var steps := 12                # cantidad de “temblores”
	var step_time := 0.015         # duración de cada mini-tween

	var t := create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	for i in steps:
		var offset := Vector2(
			rng.randf_range(-strength_pos, strength_pos),
			rng.randf_range(-strength_pos, strength_pos)
		)
		var rot := deg_to_rad(rng.randf_range(-strength_rot, strength_rot))
		t.tween_property(logo, "position", base_pos + offset, step_time)
		t.parallel().tween_property(logo, "rotation", base_rot + rot, step_time)

	# Vuelve suavemente a su lugar
	t.tween_property(logo, "position", base_pos, step_time)
	t.parallel().tween_property(logo, "rotation", base_rot, step_time)

func animate_logo_modify_size(final_val: Vector2) -> void:
	create_tween().tween_property(logo, "scale", final_val, 0.2)

func animate_logo_shake_start() -> void:
	if _shake_active:
		return
	_shake_active = true
	_base_pos = logo.position
	_base_rot = logo.rotation
	_run_logo_shake_cycle()

func _run_logo_shake_cycle() -> void:
	if not _shake_active:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var strength_pos := 6.0    # píxeles
	var strength_rot := 3.0    # grados
	var steps := 10            # mini-temblores por ciclo
	var step_time := 0.012     # duración de cada mini-temblor

	_shake_tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	for i in steps:
		var offset := Vector2(
			rng.randf_range(-strength_pos, strength_pos),
			rng.randf_range(-strength_pos, strength_pos)
		)
		var rot := deg_to_rad(rng.randf_range(-strength_rot, strength_rot))
		_shake_tween.tween_property(logo, "position", _base_pos + offset, step_time)
		_shake_tween.parallel().tween_property(logo, "rotation", _base_rot + rot, step_time)

	# al terminar el ciclo, si sigue activo, repite
	_shake_tween.finished.connect(_run_logo_shake_cycle)

func animate_logo_shake_stop() -> void:
	if not _shake_active:
		return
	_shake_active = false
	if is_instance_valid(_shake_tween):
		_shake_tween.kill()
	var t := create_tween()
	t.tween_property(logo, "position", _base_pos, 0.06)
	t.parallel().tween_property(logo, "rotation", _base_rot, 0.06)

func close_app() -> void:
	stop_and_save_recording()
	await get_tree().create_timer(1.0).timeout # Wait for 2 seconds
	get_tree().quit()
