extends AIGoalStatic

var hasThingsToDo:bool = false

func _init() -> void:
	id = "DressUp"
	importantGoal = true

func getScore() -> float:
	if(hasThingsToDo):
		return 2.0
	return 0.0

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.despawn())

func processVeryRare(_dt:float):
	pass
