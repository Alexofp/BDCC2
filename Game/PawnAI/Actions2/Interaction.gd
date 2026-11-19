extends AIAction2Base

func _init() -> void:
	id = "Interaction"
	flags = FLAG_THINK_WHILE_SUBACTION | FLAG_ALWAYS_COMBINE | FLAG_NO_END_IF_SUBACTION_FAIL

func isPossible() -> bool:
	if(!pawn.getInteraction()):
		return false
	return true

func doInteractionAction() -> bool:
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(!theInteraction):
		completeAction()
		return true
	theInteraction.thinkFor(pawn, self)
	return false

func think():
	if(doInteractionAction()):
		return
	makeInteractionChoices()

# This function should be somewhere else?
func makeInteractionChoices():
	# Action selection
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(!theInteraction):
		return
	
	var theActions := theInteraction.getActionsFor(pawn)
	var fullScore:float = 0.0
	var fullFallbackScore:float = 0.0
	var theWeightMap:Dictionary[InteractionAction, float]
	var theFallbackMap:Dictionary[InteractionAction, float]
	for theAction in theActions:
		if(theAction.disabled):
			continue
		if(!theAction.shouldShowAction(theInteraction, pawn)):
			continue
		var actionScore:float = theAction.score
		actionScore = pawn.ai.goalHandler.getInteractionActionScoreOverride(theInteraction, theAction, actionScore)
		if(theAction.fallbackScore > 0.0):
			theFallbackMap[theAction] = theAction.fallbackScore
			fullFallbackScore += theAction.fallbackScore
		if(theAction.timeoutTime > 0.0 && theAction.interaction && theAction.interaction.timeoutTime >= theAction.timeoutTime):
			actionScore = maxf(actionScore, theAction.timeoutScore)
		
		if(actionScore <= 0.0):
			continue
		fullScore += actionScore
		theWeightMap[theAction] = actionScore
	
	if(theWeightMap.is_empty() && !theFallbackMap.is_empty() && RNG.chance(fullFallbackScore * 100.0)):
		var theFallbackActionToDo:InteractionAction = RNG.pickWeightedDict(theFallbackMap)
		theInteraction.doActionFor(pawn, theFallbackActionToDo)
		return
	
	if(theWeightMap.is_empty() || !RNG.chance(fullScore * 100.0)):
		return
	var theActionToDo:InteractionAction = RNG.pickWeightedDict(theWeightMap)
	if(!theActionToDo):
		return
	theInteraction.doActionFor(pawn, theActionToDo)

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(!theInteraction):
		return false
	return theInteraction.onSubActionEndedFor(pawn, self, _status, _action, _args)

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(_aiEvent is AIEventInteractionUpdate):
		doInteractionAction()
		return true
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(!theInteraction):
		return false
	if(_aiEvent is AIEventGotHit):
		if(theInteraction.isHandlingCombatFor(pawn) && theInteraction.onGettingHitFor(pawn, _aiEvent.context)):
			return true
	return theInteraction.onAIEventFor(pawn, _aiEvent)

func getDebugText() -> String:
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(theInteraction):
		return theInteraction.id
	return ""
