extends AIGoalStatic

func _init() -> void:
	id = "Obey"
	importantGoal = true

func getScore() -> float:
	if(!pawn.submission.isObeying()):
		return 0.0
	return 69.0

func getKeepScore() -> float:
	if(!pawn.submission.isObeying()):
		return 0.0
	return super.getKeepScore()

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.obey())
