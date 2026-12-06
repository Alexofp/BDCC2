extends AIGoalStatic

# Maybe this goal should be added by the mineRocks ai action/goal?

func _init() -> void:
	id = "MineRocksReturnPickaxe"

func getScore() -> float:
	#if(!pawn.isInmate() || pawn.isSittingSomewhere()):
	if(hasCurrentGoal() || !pawn.isHoldingAPickaxe()):
		return 0.0
	return 1.5

func doThink(_action:AIAction2Base):
	var theGiver:Node3D = GM.world.getClosestOf(WorldThing.PickaxeGiver, pawn.global_position)
	if(theGiver):
		if(theGiver is PropHandlerBase):
			_action.setAction(AIAction.doAction(theGiver, "Generic", ["grab"]))
	else:
		pawn.getInventory().setHeldItem(null)
