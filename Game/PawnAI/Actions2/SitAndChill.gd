extends AIAction2Base

var propToSitAt:PropHandlerBase

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["pr"] = GI.getUniqueIDOf(propToSitAt)
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	propToSitAt = GI.getNodeByUniqueID(SAVE.loadArray(_data, "pr"))

func _init() -> void:
	id = "SitAndChill"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func onStart():
	if(isCurrent()):
		goSitOnRandomProp()

func think():
	if(!subAction):
		goSitOnRandomProp()

func goSitOnRandomProp():
	var theProp:PropHandlerBase = GI.world.getNearestFreeSitSpot(getPos())
	if(!theProp):
		failAction()
		return
	propToSitAt = theProp
	setAction(AIAction.goTo(propToSitAt.global_position, false, 5.0, 3.0))

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	doSitStuff()
	return true

func doSitStuff():
	if(!propToSitAt || !is_instance_valid(propToSitAt)):
		failAction()
		return
	var allFreeSpots := propToSitAt.getAllFreeSitterSlots()
	if(allFreeSpots.is_empty()):
		failAction()
		return
	
	var _doAct := pawn.doInteractEntryDo(InteractEntryDo.create(
		"SitProp", [RNG.pick(allFreeSpots)],
	), propToSitAt)
	
	clearQueue()
	#pushDelay(RNG.randfRange(5.0, 180.0))
	pushDelay(2.0)
	pushCompleteStatus()
