extends AIGoalStatic

func _init() -> void:
	id = "Wander"

func getScore() -> float:
	return 0.2

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.wander())
