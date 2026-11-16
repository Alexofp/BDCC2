extends AIAction2Base

func _init() -> void:
	id = "Combat"

func processAction(_dt:float):
	if(pawn.isDefeated()):
		failAction()
		return
	pawn.combatAI.processAI(_dt)

func think():
	if(!pawn.combatAI.hasEnemies()):
		completeAction()

func getDebugText() -> String:
	return "nya"

func shouldBeInCombatMode() -> bool:
	return true
