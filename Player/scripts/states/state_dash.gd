class_name State_Dash extends State

@export var move_speed : float = 200.0
@export var effect_delay : float = 0.1
@export var dash_audio : AudioStream

@onready var idle: State = $"../Idle"

var direction : Vector2 = Vector2.ZERO
var next_state : State = null
var effect_timer : float = 0
var dash_started : bool = false
var was_invulnerable : bool = false


func _ready():
	pass # Replace with function body.



## What happens when the player enters this State?
func enter() -> void:
	dash_started = false
	was_invulnerable = player.invulnerable
	next_state = null
	
	# Only allow dash if Ninja Suit is equipped (armor slot)
	var equipment : Array = PlayerManager.INVENTORY_DATA.equipment_slots()
	if equipment.size() > 0 and equipment[0] and equipment[0].item_data and equipment[0].item_data.name == "Ninja Suit":
		dash_started = true
		player.invulnerable = true
		player.update_animation( "dash" )
		if not player.animation_player.animation_finished.is_connected( _on_animation_finished ):
			player.animation_player.animation_finished.connect( _on_animation_finished )
		direction = player.direction
		if direction == Vector2.ZERO:
			direction = player.cardinal_direction * -1
		if dash_audio:
			player.audio.stream = dash_audio
			player.audio.play()
		effect_timer = 0
	else:
		# If not equipped, immediately return to idle
		next_state = idle
		player.update_animation("idle")
	pass


## What happens when the player exits this State?
func exit() -> void:
	if dash_started:
		player.invulnerable = was_invulnerable
	if player.animation_player.animation_finished.is_connected( _on_animation_finished ):
		player.animation_player.animation_finished.disconnect( _on_animation_finished )
	dash_started = false
	next_state = null
	pass


## What happens during the _process update in this State?
func process( _delta : float ) -> State:
	player.velocity = direction * move_speed
	effect_timer -= _delta
	if effect_timer < 0:
		effect_timer = effect_delay
		spawn_effect()
	return next_state


## What happens during the _physics_process update in this State?
func physics( _delta : float ) -> State:
	return null


## What happens with input events in this State?
func handle_input( _event: InputEvent ) -> State:
	return null



func _on_animation_finished( _anim_name : String ) -> void:
	if _anim_name.begins_with( "dash" ):
		next_state = idle
	pass


func spawn_effect() -> void:
	var effect : Node2D = Node2D.new()
	player.get_parent().add_child( effect )
	effect.global_position = player.global_position - Vector2( 0, 0.1 )
	effect.modulate = Color( 1.5, 0.2, 1.25, 0.75 )
	
	var sprite_copy : Sprite2D = player.sprite.duplicate()
	effect.add_child( sprite_copy )
	
	var tween : Tween = create_tween()
	tween.set_ease( Tween.EASE_OUT )
	tween.tween_property( effect, "modulate", Color( 1,1,1,0.0 ), 0.2 )
	tween.chain().tween_callback( effect.queue_free )
	pass
