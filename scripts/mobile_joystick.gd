extends Control

signal vector_changed(value: Vector2)

var active_pointer := -1
var stick_vector := Vector2.ZERO
var knob_offset := Vector2.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(168, 168)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var outer_radius := minf(size.x, size.y) * 0.46
	var knob_radius := outer_radius * 0.38
	draw_circle(center, outer_radius, Color(0.08, 0.09, 0.08, 0.48))
	draw_arc(center, outer_radius, 0.0, TAU, 48, Color(0.76, 0.72, 0.61, 0.72), 3.0, true)
	draw_circle(center + knob_offset, knob_radius, Color(0.56, 0.53, 0.44, 0.78))
	draw_arc(center + knob_offset, knob_radius, 0.0, TAU, 32, Color(0.94, 0.91, 0.82, 0.9), 2.0, true)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and active_pointer == -1:
			active_pointer = event.index
			_update_stick(event.position)
			accept_event()
		elif not event.pressed and event.index == active_pointer:
			active_pointer = -1
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag and event.index == active_pointer:
		_update_stick(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and active_pointer == -1:
			active_pointer = 0
			_update_stick(event.position)
			accept_event()
		elif not event.pressed and active_pointer == 0:
			active_pointer = -1
			_reset_stick()
			accept_event()
	elif event is InputEventMouseMotion and active_pointer == 0:
		_update_stick(event.position)
		accept_event()

func _update_stick(pointer_position: Vector2) -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.38
	var offset := pointer_position - center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	knob_offset = offset
	stick_vector = offset / radius
	vector_changed.emit(stick_vector)
	queue_redraw()

func _reset_stick() -> void:
	stick_vector = Vector2.ZERO
	knob_offset = Vector2.ZERO
	vector_changed.emit(Vector2.ZERO)
	queue_redraw()
