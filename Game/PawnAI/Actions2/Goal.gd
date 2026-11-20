extends AIAction2Base

func _init() -> void:
	id = "Goal"
	flags = FLAG_ALWAYS_COMBINE | FLAG_NO_END_IF_SUBACTION_FAIL

func isPossible() -> bool:
	if(pawn.ai.goalHandler.getCurrentGoal()):
		return true
	return false

func doGoalAction():
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	if(!theGoal):
		completeAction()
		return
	#setAction(AIAction.plan([AIAction.approachPawn(GM.pcPawn), AIAction.wait(2.0)]))
	theGoal.doThink(self)

func onStart():
	if(isCurrent()):
		doGoalAction()

func think():
	doGoalAction()

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(_aiEvent is AIEventGoalSwitch):
		doGoalAction()
		return true
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	if(theGoal && theGoal.onAIEvent(self, _aiEvent)):
		return true
	return false

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	if(!theGoal):
		return false
	return theGoal.onSubActionEnded(self, _status, _action, _args)

func getDebugText() -> String:
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	return ""+(str(theGoal.id) if theGoal else "Error?")
