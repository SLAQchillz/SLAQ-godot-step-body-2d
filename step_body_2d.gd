## SLAQ StepBody2D
## Step-based movement in a 2D environment based on direct vector input

extends Node2D

signal direction_changed(Vector2)


@export_group("Movement Settings")
@export var step_distance	: float = 128.0
@export var hold_time 		: float = 0.12
@export var step_time		: float = 0.15
@export var accel_transition: Tween.TransitionType	= Tween.TRANS_QUAD
@export var accel_ease		: Tween.EaseType		= Tween.EASE_IN

@export_group("Debugging")
@export var print_console_messages : bool = false

var hold_timer : float = 0.0

var was_input_this_frame : bool = false
var current_input_dir	: Vector2 = Vector2.ZERO
var last_input_dir		: Vector2 = Vector2.ZERO
var buffered_dir		: Vector2 = Vector2.ZERO

var is_first_step		: bool = true
var target_position		: Vector2 = Vector2.ZERO

enum State { IDLE, PRECOMMIT, STEPPING }
var state : State = State.IDLE


func _physics_process(delta: float) -> void:
	match state:
		State.IDLE:
			_process_idle(delta)
		State.PRECOMMIT:
			_process_precommit(delta)
		State.STEPPING:
			pass


func _process(delta: float) -> void:
	_update_input_state()


func _accept_input_dir(dir: Vector2):
	last_input_dir = dir
	was_input_this_frame = true


func _on_step_finished():
	if print_console_messages:
		prints(self, "step finished at position:", self.global_position, "target position was:", target_position)
	
	if buffered_dir != Vector2.ZERO:
		is_first_step = false
		_start_step(buffered_dir)
	else:
		is_first_step = true
		state = State.IDLE
		self.direction_changed.emit(Vector2.ZERO)


func _process_idle(delta: float):
	if buffered_dir != Vector2.ZERO:
		hold_timer = 0.0
		state = State.PRECOMMIT


func _process_precommit(delta):
	if buffered_dir == Vector2.ZERO:
		state = State.IDLE
		return
	
	hold_timer += delta
	if hold_timer >= hold_time:
		_start_step(buffered_dir)


func _start_step(dir: Vector2):
	state = State.STEPPING
	
	var start_pos = self.global_position
	var end_pos = start_pos + dir * step_distance
	target_position = end_pos
	
	var tween = self.create_tween()
	
	if is_first_step:
		self.direction_changed.emit(dir)
		
		tween.tween_property(self, "global_position", end_pos, step_time) \
				.set_trans(accel_transition) \
				.set_ease(accel_ease)
	else:
		tween.tween_property(self, "global_position", end_pos, step_time) \
				.set_trans(Tween.TRANS_LINEAR)
	tween.finished.connect(_on_step_finished)


func _update_input_state():
	if was_input_this_frame:
		var d = last_input_dir
		if d == Vector2.ZERO:
			current_input_dir = Vector2.ZERO
		else:
			if abs(d.x) > abs(d.y):
				current_input_dir = Vector2(sign(d.x), 0)
			else:
				current_input_dir = Vector2(0, sign(d.y))
	else:
		current_input_dir = Vector2.ZERO
	
	if current_input_dir != buffered_dir and print_console_messages:
		prints(self, "buffered new direction:", buffered_dir)
	
	buffered_dir = current_input_dir
	was_input_this_frame = false
