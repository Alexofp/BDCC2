extends AIGoalStatic

# Probably needs to be removed

func _init() -> void:
	id = "Interaction"
	importantGoal = true

func getScore() -> float:
	if(!pawn.hasInteraction()):
		return 0.0
	return 100.0

func getKeepScore() -> float:
	if(!pawn.hasInteraction()):
		return 0.0
	return super.getKeepScore()

func getPlan() -> AIPlan:
	return makePlan().add("Interaction")

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.interaction())
