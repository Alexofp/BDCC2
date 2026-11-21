extends AIAction2Base

# Priorities:
# 1. combat = combat action (if in combat)
# 2. interaction = interaction action (if in interaction)
# 3. goal = goal action (if has goal)

func _init() -> void:
	id = "BasicAI"
	flags = FLAG_ALWAYS_COMBINE | FLAG_NO_END_IF_SUBACTION_FAIL | FLAG_THINK_WHILE_SUBACTION

func doBestAction():
	if(pawn.isInCombat()):
		if(getSubActionID() != "Combat"):
			setAction(AIAction.combat())
		return
	var theInteraction:InteractionBase = pawn.getInteraction()
	if(theInteraction):
		if(getSubActionID() != "Interaction"):
			setAction(AIAction.interaction())
		return
	var theGoal:AIGoalBase = pawn.ai.goalHandler.getCurrentGoal()
	if(theGoal):
		if(getSubActionID() != "Goal"):
			setAction(AIAction.goal())
		return
	
	setAction(AIAction.wait(3.0)) # Fallback

func onStart():
	if(isCurrent()):
		doBestAction()

func think():
	#if(!subAction):
	doBestAction()
	
	if(pawn.isDefeated() && pawn.canRecoverFromDefeat()):
		pawn.combatAI.recoverIfDefeated()

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(_aiEvent is AIEventUpdate):
		doBestAction()
		return true
	if(_aiEvent is AIEventGotHit):
		#doBestAction()
		reactGotHit(_aiEvent.context)
		return true
	if(_aiEvent is AIEventInteractionUpdate):
		doBestAction()
		return true
	if(_aiEvent is AIEventGoalSwitch):
		doBestAction()
		return true
	return false

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	doBestAction()
	return true

func reactGotHit(_attackContext:AttackContext):
	if(!pawn):
		return
	if(pawn.isDefeated()):
		return
	var theAffection:float = pawn.getAffection(_attackContext.attacker)
	if(theAffection >= 1.0 && pawn.getAnnoyance(_attackContext.attacker) < 0.6):
		pawn.addAnnoyance(_attackContext.attacker, 1.0)
		pawn.ai.actionHandler.setInterruptAction(AIAction.annoyedAt(_attackContext.attacker))
		#GM.main.interactionSystem.startInteraction("Annoyed", {
		#	main = pawn,
		#	target = _attackContext.attacker,
		#}, [1.0])
		#pawn.addCooldownForPawn(_attackContext.attacker, "")
		pawn.addAffection(_attackContext.attacker, -0.5)
	elif(pawn.combatAI.addEnemy(_attackContext.attacker, CombatPawnAI.ENEMY_GOT_SUDDENLY_ATTACKED)):
		pawn.onGettingAttackedEnemyAdded(_attackContext.attacker)
	#startSubActionUnlessSameTag("Combat")
	doBestAction()
