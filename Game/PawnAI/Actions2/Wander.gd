extends AIAction2Base

func _init() -> void:
	id = "Wander"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

#func onStartBeingActive():
func onStart():
	if(isCurrent()):
		goToRandomSpot()

func think():
	if(!subAction):
		goToRandomSpot()

func goToRandomSpot():
	var theWanderArea:AIWanderArea = GI.world.getRandomWanderArea(getPos())
	if(!theWanderArea):
		impossibleAction()
		return
	
	setAction(AIAction.plan([
		AIAction.goTo(theWanderArea.getRandomSpot(), false),
		AIAction.wait(RNG.randfRange(1.0, 10.0)),
	]))

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	completeAction()
	return true
