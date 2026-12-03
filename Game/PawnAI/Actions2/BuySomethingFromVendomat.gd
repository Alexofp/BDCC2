extends AIAction2Base

func _init() -> void:
	id = "BuySomethingFromVendomat"
	#flags = FLAG_THINK_WHILE_SUBACTION

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func isPossible() -> bool:
	#if(propUI):
	#	return true
	#return false
	return true

func think():
	var theVendNode:Node3D = GM.world.getRandomOf(WorldThing.Vendomat)
	if(!theVendNode || !(theVendNode is PropVendomat)):
		impossibleAction()
		return
	var theVend:PropVendomat = theVendNode
	setAction(AIAction.interactPropUI(theVend.getPropUI(), PropVendomat.INTENT_BUY_SOMETHING))

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		completeAction()
	else:
		failAction()
	return true
