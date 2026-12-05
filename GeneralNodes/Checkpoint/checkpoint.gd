class_name Checkpoint extends Area2D

signal checkpoint_reached

@export var checkpoint_id : String = ""
@export var auto_save : bool = true
@export var respawn_offset : Vector2 = Vector2.ZERO

var _is_saving : bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	body_entered.connect( _on_body_entered )


func _on_body_entered( body : Node2D ) -> void:
	if body is not Player:
		return
	if _is_saving:
		return

	if auto_save:
		_is_saving = true
		PlayerManager.player_spawned = true
		PlayerManager.set_player_position( global_position + respawn_offset )

		if SaveManager.save_game():
			PlayerHud.queue_notification( "Checkpoint", "Progress saved." )
		else:
			PlayerHud.queue_notification( "Checkpoint", "Could not save progress." )

		_is_saving = false

	checkpoint_reached.emit( checkpoint_id )


func checkpoint_key() -> String:
	if not checkpoint_id.is_empty():
		return checkpoint_id
	var scene_path : String = ""
	if get_tree().current_scene:
		scene_path = get_tree().current_scene.scene_file_path
	return scene_path + "/" + name
