extends AIAction2Base

func _init() -> void:
	id = "Combat"
	flags = FLAG_ALWAYS_COMBINE

func processAction(_dt:float):
	if(pawn.isDefeated()):
		failAction()
		return
	pawn.combatAI.processAI(_dt)

func think():
	if(!pawn.combatAI.hasEnemies()):
		completeAction()

func getDebugText() -> String:
	return "Enemies:"+str(pawn.combatAI.activeEnemies.size())

func shouldBeInCombatMode() -> bool:
	return true
