extends AIGoalStatic

func _init() -> void:
	id = "LeanAndChill"

func getScore() -> float:
	if(pawn.isSittingSomewhere()):
		return 0.0
	return 0.2

func getPlan() -> AIPlan:
	return makePlan().add("LeanAndChill")

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.leanAndChill())
