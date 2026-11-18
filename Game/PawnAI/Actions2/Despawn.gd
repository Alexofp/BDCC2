extends AIAction2Base

func _init() -> void:
	id = "Despawn"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func onStartBeingActive():
	if(queue.is_empty()):
		goToDespawnSpot()

func think():
	if(!hasSubAction()):
		goToDespawnSpot()

func goToDespawnSpot() -> bool:
	var thePoint:InmateSpawnPoint = GI.world.getClosestInmateDespawnPoint(getPos())
	if(!thePoint):
		impossibleAction()
		return false
	setAction(AIAction.goTo(thePoint.global_position))
	return true

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		clearQueue()
		pushDelay(1.0)
		pushEvent("doEnd")
		return true
	return false

func onQueueEvent(_event:String, _args:Array):
	if(_event == "doEnd"):
		var thePawn:CharacterPawn = pawn # Becomes null after complete action
		completeAction()
		thePawn.emote("went to rest.")
		GM.pawnRegistry.doPutPawnAway(thePawn)
		
func getDebugText() -> String:
	return ""
