extends Sprite2D

const FRAME_COUNT : int = 128

@onready var weapon_below: Sprite2D = $Sprite2D_Weapon_Below
@onready var weapon_above: Sprite2D = $Sprite2D_Weapon_Above

var default_texture : Texture2D


func _ready() -> void:
	default_texture = texture
	PlayerManager.INVENTORY_DATA.equipment_changed.connect( _on_equipment_changed )
	SaveManager.game_loaded.connect( _on_equipment_changed )
	_on_equipment_changed()
	pass



func _process( _delta: float ) -> void:
	weapon_below.frame = frame
	weapon_above.frame = frame + FRAME_COUNT
	pass



func _on_equipment_changed() -> void:
	var equipment : Array[ SlotData ] = PlayerManager.INVENTORY_DATA.equipment_slots()
	
	texture = default_texture
	var armor : EquipableItemData = null
	if equipment.size() > 0 and equipment[ 0 ]:
		armor = equipment[ 0 ].item_data as EquipableItemData
	if armor and armor.sprite_texture:
		texture = armor.sprite_texture
	
	var weapon_texture : Texture2D = null
	if equipment.size() > 1 and equipment[ 1 ]:
		var weapon : EquipableItemData = equipment[ 1 ].item_data as EquipableItemData
		if weapon:
			weapon_texture = weapon.sprite_texture
	weapon_below.texture = weapon_texture
	weapon_above.texture = weapon_texture
	pass
