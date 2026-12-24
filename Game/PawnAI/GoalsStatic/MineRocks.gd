extends AIGoalStatic

func _init() -> void:
	id = "MineRocks"

func getScore() -> float:
	#if(!pawn.isInmate() || pawn.isSittingSomewhere()):
	#if(pawn.isSittingSomewhere() || !pawn.canHoldAnyItem()):
	if(!GM.main.world.hasMineableRocks()):
		return 0.0
	if(!pawn.canHoldAnyItem()):
		return 0.0
	if(pawn.getCredits() > 15):
		return 0.03
	return 0.1

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.mineRocks())
