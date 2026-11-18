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
	# Make me work
	#setAction(theGoal.getAction())
	#setAction(AIAction.wait(4.0))
	#setAction(AIAction.approachPawn(GM.pcPawn))
	#setAction(AIAction.plan([AIAction.approachPawn(GM.pcPawn), AIAction.wait(2.0)]))
	theGoal.doThink(self)

func onStart():
	doGoalAction()

func think():
	if(!subAction):
		doGoalAction()

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(_aiEvent is AIEventGoalSwitch):
		doGoalAction()
		return true
	return false

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	if(!theGoal):
		return false
	# Make me work
	#theGoal.onActionEnded(_status, _action, _args)
	return true

func getDebugText() -> String:
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	return "Goal:"+(str(theGoal.id) if theGoal else "Error?")
