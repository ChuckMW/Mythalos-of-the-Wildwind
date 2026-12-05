## QUEST MANAGER - GLOBAL SCRIPT
extends Node

signal quest_updated( q )

const QUEST_DATA_LOCATION : String = "res://quests/"

var quests : Array[ Quest ]
var current_quests : Array = []


func _ready() -> void:
	#gather all quests
	gather_quest_data()
	pass



func gather_quest_data() -> void:
	# Gather all quest resources and add to quests array
	var quest_files : PackedStringArray = DirAccess.get_files_at( QUEST_DATA_LOCATION )
	quests.clear()
	for q in quest_files:
		if not q.ends_with( ".tres" ):
			continue
		quests.append( load( QUEST_DATA_LOCATION + "/" + q ) as Quest )
		pass
	pass



## Remove all quest progress. Used when starting a new game.
func reset() -> void:
	current_quests.clear()



# Update the status of a quest
func update_quest( _title : String, _completed_step : String = "", _is_complete : bool = false ) -> void:
	var step : String = _completed_step.strip_edges().to_lower()
	var quest_index : int = get_quest_index_by_title( _title )
	var new_quest : bool = quest_index == -1
	var q : Dictionary
	
	if new_quest:
		# Out-of-order progress is possible (for example, picking up a quest
		# item before talking to the quest giver), so starting a quest with a
		# step records that step instead of dropping it and soft-locking.
		q = {
			title = _title,
			is_complete = false,
			completed_steps = []
		}
		current_quests.append( q )
		PlayerHud.queue_notification( "Quest Started", _title )
	else:
		q = current_quests[ quest_index ]
		# Completed quests are immutable; this also prevents rewards from
		# being handed out more than once.
		if q.is_complete:
			return
	
	if step != "" and q.completed_steps.has( step ) == false:
		q.completed_steps.append( step )
	
	if _is_complete:
		q.is_complete = true
	
	quest_updated.emit( q )
	
	if q.is_complete:
		PlayerHud.queue_notification( "Quest Complete!", _title )
		disperse_quest_rewards( find_quest_by_title( _title ) )
	elif new_quest == false and step != "":
		PlayerHud.queue_notification( "Quest Updated", _title + ": " + _completed_step )
	pass



func disperse_quest_rewards( _q : Quest ) -> void:
	if _q == null:
		push_warning( "Tried to give rewards for a quest that does not exist." )
		return
	
	# Give XP and item rewards to player
	var _message : String = str( _q.reward_xp ) + "xp"
	PlayerManager.reward_xp( _q.reward_xp )
	for reward in _q.reward_items:
		if reward == null or reward.item == null:
			continue
		if reward.quantity <= 0:
			# Negative quantities consume an item (e.g. a quest turn-in).
			PlayerManager.INVENTORY_DATA.add_item( reward.item, reward.quantity )
			continue
		if PlayerManager.INVENTORY_DATA.add_item( reward.item, reward.quantity ):
			_message += ", " + reward.item.name + " x" + str( reward.quantity )
		else:
			PlayerHud.queue_notification( "Inventory Full", reward.item.name + " reward was not added." )
	
	PlayerHud.queue_notification( "Quest Rewards Received!", _message )
	pass



# Provide a quest and return the current quest associated with it
func find_quest( _quest : Quest ) -> Dictionary:
	if _quest == null:
		return { title = "not found", is_complete = false, completed_steps = [''] }
	for q in current_quests:
		if str( q.get( "title", "" ) ).to_lower() == _quest.title.to_lower():
			return q
	return { title = "not found", is_complete = false, completed_steps = [''] }



# Take title and find associated Quest resource
func find_quest_by_title( _title : String ) -> Quest:
	for q in quests:
		if q.title.to_lower() == _title.to_lower():
			return q
	return null


# Find quest by title name, and return index in Current Quests array
func get_quest_index_by_title( _title : String ) -> int:
	for i in current_quests.size():
		if str( current_quests[ i ].get( "title", "" ) ).to_lower() == _title.to_lower():
			return i
	# Return a -1 if we didn't find a quest with
	# a matching title in our arry
	return -1



func sort_quests() -> void:
	var active_quests : Array = []
	var completed_quests : Array = []
	for q in current_quests:
		if q.is_complete:
			completed_quests.append( q )
		else:
			active_quests.append( q )
	
	active_quests.sort_custom( sort_quests_ascending )
	completed_quests.sort_custom( sort_quests_ascending )
	
	current_quests = active_quests
	current_quests.append_array( completed_quests )
	
	pass


func sort_quests_ascending( a, b ):
	if a.title < b.title:
		return true
	return false
