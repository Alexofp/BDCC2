extends AIGoalStatic

func _init() -> void:
	id = "BuySomething"

func getScore() -> float:
	if(pawn.getCredits() <= 0):
		return 0.0
	return 0.1

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.buySomethingFromVendomat())
