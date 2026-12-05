class_name InventoryData extends Resource

const DEFAULT_RESOURCE : String = "res://GUI/pause_menu/inventory/player_inventory.tres"

signal equipment_changed
signal ability_acquired( ability : AbilityItemData )

@export var slots : Array[ SlotData ]
var equipment_slot_count : int = 4


func _init() -> void:
	connect_slots()
	pass



func inventory_slots() -> Array[ SlotData ]:
	return slots.slice( 0, -equipment_slot_count )



func equipment_slots() -> Array[ SlotData ]:
	return slots.slice( -equipment_slot_count, slots.size() )



func add_item( item : ItemData, count : int = 1 ) -> bool:
	if item == null:
		return false
	if count == 0:
		return true
	# Negative counts are used by content to consume an item on turn-in.
	if count < 0:
		return use_item( item, -count )
	
	if item is AbilityItemData:
		ability_acquired.emit( item )
		return true
	
	for s in slots:
		if s:
			if s.item_data == item:
				s.quantity += count
				return true
	
	for i in inventory_slots().size():
		if slots[ i ] == null:
			var new = SlotData.new()
			new.item_data = item
			new.quantity = count
			slots[ i ] = new
			new.changed.connect( slot_changed )
			return true
	
	push_warning( "Inventory was full! Could not add item: " + item.name )
	return false


func connect_slots() -> void:
	for s in slots:
		if s:
			if not s.changed.is_connected( slot_changed ):
				s.changed.connect( slot_changed )


func disconnect_slots() -> void:
	for s in slots:
		if s:
			if s.changed.is_connected( slot_changed ):
				s.changed.disconnect( slot_changed )


## Restore the inventory to the state stored in player_inventory.tres.
func reset_to_default() -> void:
	var fresh : InventoryData = ResourceLoader.load(
			DEFAULT_RESOURCE, "", ResourceLoader.CACHE_MODE_IGNORE
	) as InventoryData
	if fresh == null:
		push_error( "Could not load default inventory: " + DEFAULT_RESOURCE )
		return
	
	disconnect_slots()
	slots.clear()
	for s in fresh.slots:
		if s:
			var copy : SlotData = SlotData.new()
			copy.item_data = s.item_data
			copy.quantity = s.quantity
			slots.append( copy )
		else:
			slots.append( null )
	connect_slots()
	equipment_changed.emit()


func slot_changed() -> void:
	if Engine.is_editor_hint():
		return
	for s in slots:
		if s:
			if s.quantity < 1:
				s.changed.disconnect( slot_changed )
				var index = slots.find( s )
				slots[ index ] = null
				emit_changed()
	pass



## Gather the inventory into an array
func get_save_data() -> Array:
	var item_save : Array = []
	for i in slots.size():
		item_save.append( item_to_save( slots[i] ) )
	return item_save


## Convert each inventory item into a dictionary
func item_to_save( slot : SlotData ) -> Dictionary:
	var result = { item = "", quantity = 0 }
	if slot != null:
		result.quantity = slot.quantity
		if slot.item_data != null:
			result.item = slot.item_data.resource_path
	return result




func parse_save_data( save_data : Array ) -> void:
	var array_size = slots.size()
	disconnect_slots()
	slots.clear()
	slots.resize( array_size )
	var count : int = mini( save_data.size(), array_size )
	for i in count:
		slots[ i ] = item_from_save( save_data[ i ] )
	connect_slots()
	equipment_changed.emit()



func item_from_save( save_object : Dictionary ) -> SlotData:
	var item_path : String = str( save_object.get( "item", "" ) )
	if item_path == "":
		return null
	var item : ItemData = load( item_path ) as ItemData
	if item == null:
		push_warning( "Save data references a missing item: " + item_path )
		return null
	var new_slot : SlotData = SlotData.new()
	new_slot.item_data = item
	new_slot.quantity = int( save_object.get( "quantity", 0 ) )
	return new_slot



func use_item( item : ItemData, count : int = 1 ) -> bool:
	for s in slots:
		if s:
			if s.item_data == item and s.quantity >= count:
				s.quantity -= count
				return true
	return false


func swap_items_by_index( i1 : int, i2 : int ) -> void:
	var temp : SlotData = slots[ i1 ]
	slots[ i1 ] = slots[ i2 ]
	slots[ i2 ] = temp
	pass


func equip_item( slot : SlotData ) -> void:
	if slot == null or not slot.item_data is EquipableItemData:
		return
	
	var item : EquipableItemData = slot.item_data
	var slot_index : int = slots.find( slot )
	var equipment_index : int = slots.size() - equipment_slot_count # 20
	
	match item.type:
		EquipableItemData.Type.ARMOR:
			equipment_index += 0
			pass
		EquipableItemData.Type.WEAPON:
			equipment_index += 1 # 21
			pass
		EquipableItemData.Type.AMULET:
			equipment_index += 2 # 22
			pass
		EquipableItemData.Type.RING:
			equipment_index += 3 # 23
			pass
	
	var unequiped_slot : SlotData = slots[ equipment_index ]
	
	slots[ slot_index ] = unequiped_slot
	slots[ equipment_index ] = slot
	
	equipment_changed.emit()
	PauseMenu.focused_item_changed( unequiped_slot )
	pass



func get_attack_bonus() -> int:
	return get_equipment_bonus( EquipableItemModifier.Type.ATTACK )

func get_attack_bonus_diff( item : EquipableItemData ) -> int:
	var before : int = get_attack_bonus()
	var after : int = get_equipment_bonus( EquipableItemModifier.Type.ATTACK, item )
	return after - before

func get_defense_bonus() -> int:
	return get_equipment_bonus( EquipableItemModifier.Type.DEFENSE )

func get_defense_bonus_diff( item : EquipableItemData ) -> int:
	var before : int = get_defense_bonus()
	var after : int = get_equipment_bonus( EquipableItemModifier.Type.DEFENSE, item )
	return after - before


func get_equipment_bonus( bonus_type : EquipableItemModifier.Type, compare : EquipableItemData = null ) -> int:
	var bonus : int = 0
	var equipment : Array[ SlotData ] = equipment_slots()
	
	for i in equipment.size():
		var s : SlotData = equipment[ i ]
		var e : EquipableItemData = ( s.item_data as EquipableItemData ) if s else null
		# Equipment slots store armour, weapon, amulet, ring in that order,
		# so an empty slot still needs to be compared against the matching
		# item type when previewing stats.
		if compare:
			if e != null and e.type == compare.type:
				e = compare
			elif e == null and _equipment_slot_type( i ) == compare.type:
				e = compare
		if e == null:
			continue
		for m in e.modifiers:
			if m and m.type == bonus_type:
				bonus += m.value
	
	return bonus



func _equipment_slot_type( index : int ) -> EquipableItemData.Type:
	match index:
		0:
			return EquipableItemData.Type.ARMOR
		1:
			return EquipableItemData.Type.WEAPON
		2:
			return EquipableItemData.Type.AMULET
		_:
			return EquipableItemData.Type.RING


func get_item_held_quantity( _item : ItemData ) -> int:
	for slot in slots:
		if slot:
			if slot.item_data:
				if slot.item_data == _item:
					return slot.quantity
	return 0
