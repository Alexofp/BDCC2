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
	id = "MineRocks"
	flags = FLAG_THINK_WHILE_DOING_ACTION

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func onStart():
	if(isCurrent()):
		goSitOnRandomProp()

func think():
	if(!subAction):
		goSitOnRandomProp()

func goSitOnRandomProp():
	if(!pawn.isHoldingAPickaxe()):
		var theGiver:Node3D = GM.world.getClosestOf(WorldThing.PickaxeGiver, pawn.global_position)
		if(theGiver):
			if(theGiver is PropHandlerBase):
				setAction(AIAction.doAction(theGiver, "Generic", ["grab"]))
		return
	
	var theProp:PropHandlerBase = GI.world.getClosestMineableRock(getPos())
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
	pushDelay(1.0)
	pushEvent("makesure")
	pushDelay(RNG.randfRange(10.0, 60.0))
	pushEvent("unsit")
	pushCompleteStatus()

func onQueueEvent(_event:String, _args:Array):
	if(_event == "makesure"):
		if(!pawn.isSittingSomewhere()):
			failAction()
			return
	if(_event == "unsit"):
		pawn.doInteractEntryDo(InteractEntryDo.create("ActionCancel"), pawn)
		pawn.getUpFromSittingOnSomething()
	pass
