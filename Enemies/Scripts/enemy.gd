
class_name Enemy extends CharacterBody2D


signal direction_changed( new_direction : Vector2 )
signal enemy_damaged( hurt_box : HurtBox )
signal enemy_destroyed( hurt_box : HurtBox )



# Unique ID for persistence (set in editor per enemy instance)
@export var persistent_id : String = ""

# Static dictionary to track killed enemies in runtime (session only)
static var _killed_enemies := {}

const DIR_4 = [ Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP ]

@export var hp : int = 3
@export var xp_reward : int = 1

var cardinal_direction : Vector2 = Vector2.DOWN
var direction : Vector2 = Vector2.ZERO
var player : Player
var invulnerable : bool = false

@onready var animation_player : AnimationPlayer = $AnimationPlayer
@onready var sprite : Sprite2D = $Sprite2D
@onready var hit_box : HitBox = $HitBox
@onready var state_machine : EnemyStateMachine = $EnemyStateMachine



# Called when the node enters the scene tree for the first time.

func _ready():
	print("[Enemy] _ready for id:", persistent_id)
	# If persistent_id is set and enemy is marked killed in this session, remove self
	if persistent_id != "" and _killed_enemies.has(persistent_id):
		print("[Enemy] Enemy already killed this session, queue_free:", persistent_id)
		queue_free()
		return
	state_machine.initialize(self)
	player = PlayerManager.player
	hit_box.damaged.connect(_take_damage)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass


func _physics_process(_delta):
	move_and_slide()


func set_direction( _new_direction : Vector2 ) -> bool:
	direction = _new_direction
	if direction == Vector2.ZERO:
		return false
	
	var direction_id : int = int( round(
			( direction + cardinal_direction * 0.1 ).angle()
			/ TAU * DIR_4.size()
	))
	var new_dir = DIR_4[ direction_id ]
	
	if new_dir == cardinal_direction:
		return false
	
	cardinal_direction = new_dir
	direction_changed.emit( new_dir )
	sprite.scale.x = -1 if cardinal_direction == Vector2.LEFT else 1
	return true


func update_animation( state : String ) -> void:
	animation_player.play( state + "_" + anim_direction() )
	pass


func anim_direction() -> String:
	if cardinal_direction == Vector2.DOWN:
		return "down"
	elif cardinal_direction == Vector2.UP:
		return "up"
	else:
		return "side"



func _take_damage(hurt_box : HurtBox) -> void:
	if invulnerable == true:
		return
	hp -= hurt_box.damage
	PlayerManager.shake_camera()
	EffectManager.damage_text(hurt_box.damage, global_position + Vector2(0,-36))
	if hp > 0:
		enemy_damaged.emit(hurt_box)
	else:
		# Mark as killed in runtime persistence if ID is set
		if persistent_id != "":
			print("[Enemy] Marking killed for id (session only):", persistent_id)
			_killed_enemies[persistent_id] = true
		enemy_destroyed.emit(hurt_box)
