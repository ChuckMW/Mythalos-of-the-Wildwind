class_name State_Lift extends State

@export var lift_audio : AudioStream

@onready var carry : State = $"../Carry"

var start_anim_late : bool = false


## What happens when the player enters this State?
func enter() -> void:
	player.update_animation( "lift" )
	if start_anim_late == true:
		player.animation_player.seek( 0.2 )
	if not player.animation_player.animation_finished.is_connected( state_complete ):
		player.animation_player.animation_finished.connect( state_complete )
	player.audio.stream = lift_audio
	player.audio.play()
	pass


## What happens when the player exits this State?
func exit() -> void:
	start_anim_late = false
	if player.animation_player.animation_finished.is_connected( state_complete ):
		player.animation_player.animation_finished.disconnect( state_complete )
	pass


## What happens during the _process update in this State?
func process( _delta : float ) -> State:
	player.velocity = Vector2.ZERO
	return null


## What happens during the _physics_process update in this State?
func physics( _delta : float ) -> State:
	return null


## What happens with input events in this State?
func handle_input( _event: InputEvent ) -> State:
	return null



func state_complete( _a : String ) -> void:
	if state_machine.current_state != self:
		return
	if player.animation_player.animation_finished.is_connected( state_complete ):
		player.animation_player.animation_finished.disconnect( state_complete )
	state_machine.change_state( carry )
	pass
