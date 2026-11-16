extends AIAction2Base

# Priorities:
# 1. combat = combat action (if in combat)
# 2. interaction = interaction action (if in interaction)
# 3. goal = goal action (if has goal)

func _init() -> void:
	id = "BasicAI"

func doBestAction():
	if(pawn.isInCombat()):
		if(!subAction || subAction.id != "Combat"):
			setAction(AIAction.combat())
		return
	setAction(AIAction.wait(3.0))

func onStart():
	doBestAction()

func think():
	if(!subAction):
		doBestAction()

func onAIEvent(_aiEvent:AIEvent) -> bool:
	if(_aiEvent is AIEventUpdate):
		doBestAction()
		return true
	return false

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	doBestAction()
	return true
