extends AIAction2Base

var lineToLeanAt:AILeanLine
var linePos:Vector3

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["pr"] = GI.getUniqueIDOf(lineToLeanAt)
	theData["lp"] = linePos
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	lineToLeanAt = GI.getNodeByUniqueID(SAVE.loadArray(_data, "pr"))
	linePos = SAVE.loadVec3(_data, "lp")

func _init() -> void:
	id = "LeanAndChill"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func onStart():
	if(isCurrent()):
		goSitOnRandomProp()

func checkNearbyFail() -> bool:
	if(!lineToLeanAt):
		return false
	if(!GM.world.getNearbyActiveLeaners(linePos, 4.0).is_empty()):
		failAction()
		return true
	return false

func think():
	if(!subAction):
		goSitOnRandomProp()

func goSitOnRandomProp():
	var theLine:AILeanLine = GI.world.getCloseLeanLine(getPos())
	if(!theLine):
		failAction()
		return null
	lineToLeanAt = theLine
	linePos = lineToLeanAt.getRandomSpot()
	setAction(AIAction.goTo(linePos, false, 5.0, 3.0))

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	doLeanStuff()
	return true

func doLeanStuff():
	if(!lineToLeanAt || !is_instance_valid(lineToLeanAt)):
		failAction()
		return
	if(checkNearbyFail()):
		return
	
	var theTransform := lineToLeanAt.global_transform#GM.main.wall_checker.getLeanTransform()
	theTransform.origin = linePos
	
	var theHandler:PackedScene = load("res://AnimScenes/Scenes/SoloSex/AgainstWallAnimHandler.tscn")
	if(!theHandler):
		return
	var newWallHandler:Node3D = theHandler.instantiate()
	GM.netNodes.add_child(newWallHandler, true)
	newWallHandler.global_transform = theTransform
	#GM.netNodes.notifySpawned(newWallHandler)
	GM.netNodes.makeNodeNetDynamic(newWallHandler)
	
	newWallHandler.setSitter("dom", pawn)
	
	clearQueue()
	pushDelay(RNG.randfRange(5.0, 180.0))
	pushCompleteStatus()
