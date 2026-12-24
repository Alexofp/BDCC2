extends AIGoalStatic

func _init() -> void:
	id = "Despawn"

func getScore() -> float:
	#if(true):
	if(!GM.main.pawnSpawner.canPawnsLeave()):
		return 0.0
	if(pawn.isControlledByAnyPlayer()):
		return 0.0
	if(GM.main.doesPawnHavePlayerDataAndPlayerIsGone(pawn)): # Pawns of disconnected players try to leave asap
		return 1.0
	var goToSleepAfter:float = GM.GB.pawnGoToSleepAfter
	if(pawn.howLongOut > goToSleepAfter):
		return 0.5
	elif(pawn.howLongOut > goToSleepAfter*0.6):
		return 0.01
	elif(pawn.howLongOut > goToSleepAfter*0.8):
		return 0.05
	elif(pawn.howLongOut > goToSleepAfter*0.9):
		return 0.1
	return 0.0

func doThink(_action:AIAction2Base):
	_action.setAction(AIAction.despawn())
