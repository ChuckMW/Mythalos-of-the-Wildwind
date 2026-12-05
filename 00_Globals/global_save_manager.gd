extends Node

const SAVE_FILE : String = "user://save.sav"
const BACKUP_FILE : String = "user://save.sav.bak"
const TEMP_FILE : String = "user://save.sav.tmp"
const FALLBACK_LEVEL : String = "res://Levels/Area02/02.tscn"
const SAVE_VERSION : int = 2


signal game_loaded
signal game_saved


var current_save : Dictionary = {}


func _ready() -> void:
	current_save = _default_save()



func _default_save() -> Dictionary:
	return {
		version = SAVE_VERSION,
		scene_path = "",
		player = {
			level = 1,
			xp = 0,
			hp = 8,
			max_hp = 8,
			attack = 1,
			defense = 1,
			pos_x = 0,
			pos_y = 0,
			arrow_count = 10,
			bomb_count = 10
		},
		items = [],
		persistence = [],
		quests = [],
		abilities = [ "", "", "", "" ]
	}



## Reset the in-memory save to a fresh game state.
func reset_save() -> void:
	current_save = _default_save()



func has_save() -> bool:
	return FileAccess.file_exists( SAVE_FILE )



func save_game() -> bool:
	if PlayerManager.player == null:
		push_warning( "Cannot save without a player instance." )
		return false
	
	update_player_data()
	update_scene_path()
	update_item_data()
	update_quest_data()
	
	if str( current_save.get( "scene_path", "" ) ) == "":
		push_warning( "Cannot save outside of a level." )
		return false
	
	current_save.version = SAVE_VERSION
	var save_json : String = JSON.stringify( current_save, "\t" )
	
	var file := FileAccess.open( TEMP_FILE, FileAccess.WRITE )
	if file == null:
		push_error( "Could not open temporary save file: " + str( FileAccess.get_open_error() ) )
		return false
	file.store_string( save_json )
	file.close()
	
	# Keep one backup of the previous save before replacing it.
	if FileAccess.file_exists( SAVE_FILE ):
		DirAccess.copy_absolute( SAVE_FILE, BACKUP_FILE )
	
	var err : Error = DirAccess.rename_absolute( TEMP_FILE, SAVE_FILE )
	if err != OK:
		# Some platforms refuse to overwrite an existing file.
		DirAccess.remove_absolute( SAVE_FILE )
		err = DirAccess.rename_absolute( TEMP_FILE, SAVE_FILE )
	if err != OK:
		push_error( "Could not finish writing save file: " + str( err ) )
		return false
	
	game_saved.emit()
	return true



func load_game() -> bool:
	var raw : Dictionary = _read_save_data( SAVE_FILE )
	if raw.is_empty():
		raw = _read_save_data( BACKUP_FILE )
		if raw.is_empty():
			push_warning( "No valid save file found." )
			PlayerHud.queue_notification( "Load Failed", "No valid save file found." )
			return false
		push_warning( "Primary save was corrupt; loaded the backup instead." )
	
	current_save = _merge_save( raw )
	
	var scene_path : String = str( current_save.get( "scene_path", "" ) )
	if scene_path == "" or not ResourceLoader.exists( scene_path ):
		push_warning( "Saved level is missing; loading the fallback level." )
		scene_path = FALLBACK_LEVEL
	
	# The save stores an exact position, so stop PlayerSpawn from overriding it.
	PlayerManager.player_spawned = true
	
	LevelManager.load_new_level( scene_path, "", Vector2.ZERO )
	
	await LevelManager.level_load_started
	
	var p : Player = PlayerManager.player
	if p == null:
		push_error( "Failed to load save: player instance is missing." )
		return false
	
	PlayerManager.set_player_position( Vector2( current_save.player.pos_x, current_save.player.pos_y ) )
	PlayerManager.set_health( int( current_save.player.hp ), int( current_save.player.max_hp ) )
	
	p.level = int( current_save.player.level )
	p.xp = int( current_save.player.xp )
	p.attack = int( current_save.player.attack )
	p.defense = int( current_save.player.defense )
	p.arrow_count = int( current_save.player.arrow_count )
	p.bomb_count = int( current_save.player.bomb_count )
	
	PlayerManager.INVENTORY_DATA.parse_save_data( current_save.items )
	QuestManager.current_quests = current_save.quests
	
	await LevelManager.level_loaded
	
	game_loaded.emit()
	return true



func _read_save_data( path : String ) -> Dictionary:
	if not FileAccess.file_exists( path ):
		return {}
	
	var file := FileAccess.open( path, FileAccess.READ )
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	
	if text.strip_edges() == "":
		return {}
	
	var json := JSON.new()
	var err : Error = json.parse( text )
	if err != OK:
		push_error( "Save file is corrupt at line %d: %s" % [ json.get_error_line(), json.get_error_message() ] )
		return {}
	if not json.data is Dictionary:
		push_error( "Save file did not contain a dictionary." )
		return {}
	
	return json.data as Dictionary



## Fill in any values missing from an older or partially corrupt save.
func _merge_save( raw : Dictionary ) -> Dictionary:
	var save := _default_save()
	
	var raw_player = raw.get( "player", {} )
	if raw_player is Dictionary:
		for key in [ "level", "xp", "hp", "max_hp", "attack", "defense", "arrow_count", "bomb_count" ]:
			if raw_player.has( key ):
				save.player[ key ] = int( raw_player[ key ] )
		for key in [ "pos_x", "pos_y" ]:
			if raw_player.has( key ):
				save.player[ key ] = float( raw_player[ key ] )
	
	if raw.get( "scene_path", "" ) is String:
		save.scene_path = raw.scene_path
	if raw.get( "items", [] ) is Array:
		save.items = raw.items
	if raw.get( "persistence", [] ) is Array:
		save.persistence = raw.persistence
	if raw.get( "quests", [] ) is Array:
		save.quests = raw.quests
	
	var raw_abilities = raw.get( "abilities", [] )
	if raw_abilities is Array:
		save.abilities = []
		for i in 4:
			save.abilities.append( str( raw_abilities[ i ] ) if i < raw_abilities.size() else "" )
	
	save.version = SAVE_VERSION
	return save



func update_player_data() -> void:
	var p : Player = PlayerManager.player
	if p == null:
		return
	current_save.player.hp = p.hp
	current_save.player.max_hp = p.max_hp
	current_save.player.pos_x = p.global_position.x
	current_save.player.pos_y = p.global_position.y
	current_save.player.level = p.level
	current_save.player.xp = p.xp
	current_save.player.attack = p.attack
	current_save.player.defense = p.defense
	current_save.player.arrow_count = p.arrow_count
	current_save.player.bomb_count = p.bomb_count
	current_save.abilities = p.player_abilities.abilities



func update_scene_path() -> void:
	var p : String = ""
	for c in get_tree().root.get_children():
		if c is Level:
			p = c.scene_file_path
	if p != "":
		current_save.scene_path = p



func update_item_data() -> void:
	current_save.items = PlayerManager.INVENTORY_DATA.get_save_data()



func update_quest_data() -> void:
	current_save.quests = QuestManager.current_quests



func add_persistent_value( value : String ) -> void:
	if check_persistent_value( value ) == false:
		current_save.persistence.append( value )
	pass

func remove_persistent_value( value : String ) -> void:
	var p = current_save.persistence as Array
	p.erase( value )
	pass

func check_persistent_value( value : String ) -> bool:
	var p = current_save.persistence as Array
	return p.has( value )
