extends Node


var music_audio_player_count : int = 2
var current_music_player : int = 0
var music_players : Array[ AudioStreamPlayer ] = []
var music_bus : String = "Music"

var music_fade_duration : float = 0.5

var _active_music_tweens : Array[ Tween ] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in music_audio_player_count:
		var player = AudioStreamPlayer.new()
		add_child( player )
		player.bus = music_bus
		music_players.append( player )
		player.volume_db = -40


func play_music( _audio : AudioStream ) -> void:
	if _audio == music_players[ current_music_player ].stream:
		return

	_kill_music_tweens()

	current_music_player += 1
	if current_music_player >= music_audio_player_count:
		current_music_player = 0

	var current_player : AudioStreamPlayer = music_players[ current_music_player ]
	current_player.stream = _audio
	play_and_fade_in( current_player )

	var old_player_index : int = ( current_music_player + music_audio_player_count - 1 ) % music_audio_player_count
	var old_player : AudioStreamPlayer = music_players[ old_player_index ]
	fade_out_and_stop( old_player )



func play_and_fade_in( player : AudioStreamPlayer ) -> void:
	player.stop()
	player.volume_db = -40
	player.play( 0 )
	var tween : Tween = create_tween()
	tween.tween_property( player, 'volume_db', 0, music_fade_duration )
	_track_music_tween( tween )
	pass


func fade_out_and_stop( player : AudioStreamPlayer ) -> void:
	var tween : Tween = create_tween()
	tween.tween_property( player, 'volume_db', -40, music_fade_duration )
	tween.tween_callback( player.stop )
	_track_music_tween( tween )
	pass


func _track_music_tween( tween : Tween ) -> void:
	_active_music_tweens.append( tween )
	tween.finished.connect( _forget_music_tween.bind( tween ) )


func _forget_music_tween( tween : Tween ) -> void:
	_active_music_tweens.erase( tween )


func _kill_music_tweens() -> void:
	for tween in _active_music_tweens:
		if tween and tween.is_valid():
			tween.kill()
	_active_music_tweens.clear()


