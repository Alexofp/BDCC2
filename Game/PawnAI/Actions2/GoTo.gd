extends AIAction2Base

var target:Vector3
var stuckTimer:int = 0
var savedPos:Vector3 = Vector3(0.0, 0.0, 0.0)
var completeDistance:float = 2.0
var run:bool = false
var runDist:float = 5.0
var checkReachable:bool = false

func resetForAnotherTry():
	stuckTimer = 0

func tryCombine(_otherAction:AIAction2Base) -> bool:
	target = _otherAction.target
	completeDistance = _otherAction.completeDistance
	run = _otherAction.run
	runDist = _otherAction.runDist
	checkReachable = _otherAction.checkReachable
	return true

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["ta"] = target
	theData["st"] = stuckTimer
	theData["sp"] = savedPos
	theData["cd"] = completeDistance
	theData["ru"] = run
	theData["rd"] = runDist
	theData["cr"] = checkReachable
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	target = SAVE.loadVec3(_data, "ta")
	stuckTimer = SAVE.loadInt(_data, "st")
	savedPos = SAVE.loadVec3(_data, "sp")
	completeDistance = SAVE.loadFloat(_data, "cd")
	run = SAVE.loadBool(_data, "ru")
	runDist = SAVE.loadFloat(_data, "rd")
	checkReachable = SAVE.loadBool(_data, "cr")

func _init() -> void:
	id = "GoTo"

func onStartBeingActive():
	goTowards(target)
	savedPos = getPosNoY()

func onStopBeingActive():
	stopWalking()

func processAction(_dt:float):
	if(pawn.isDefeated() || pawn.isCollapsed()):
		return
	#getDistSquaredTo(target) < 10.0 && 
	var theNavAgent := pawn.ai.getNavAgent()
	#if((theNavAgent.is_navigation_finished() && theNavAgent.target_position.distance_squared_to(target) <= (completeDistance*completeDistance)*0.5) || pawn.global_position.distance_squared_to(target) <= (completeDistance*completeDistance)):
	if(theNavAgent.is_navigation_finished()):
		stopWalking()
		completeAction()

func isPossible() -> bool:
	var curPoseSpot := GM.sitManager.getSeatOfPawn(pawn)
	if(curPoseSpot):
		var theHandler:Node3D = curPoseSpot.getHandler()
		if(theHandler is PropHandlerBase):
			var ourSlot:String = theHandler.getSlotOfPawn(pawn)
			if(!ourSlot.is_empty() && !theHandler.canGetUpFromSlot(ourSlot)):
				return false
	return true

func think():
	var curPoseSpot := GM.sitManager.getSeatOfPawn(pawn)
	if(curPoseSpot):
		var theHandler:Node3D = curPoseSpot.getHandler()
		if(theHandler is PropHandlerBase):
			var ourSlot:String = theHandler.getSlotOfPawn(pawn)
			if(ourSlot.is_empty()):
				return
			if(!theHandler.canGetUpFromSlot(ourSlot)):
				impossibleAction()
				return
			var _doAct := pawn.doInteractEntryDo(InteractEntryDo.create(
				"SitProp", [ourSlot],
			), theHandler)
		return
	
	# Should be a static goal?
	var _isLeashed := pawn.isLeashedByAnyone()
	if(_isLeashed && !pawn.submission.isObeying()):
		stopWalking()
		if(!pawn.isDoingSomething()):
			var _doAct := pawn.doInteractEntryDo(InteractEntryDo.create(
				"LeashFreeSelf",
			), pawn)
		return
		
	goTowards(target, run, completeDistance)
	
	if(checkReachable && !pawn.ai.isMoveTargetReachable()):
		impossibleAction()
		return
	
	var curPos := getPosNoY()
	var theDist := curPos.distance_squared_to(savedPos)
	#print(theDist)
	if(theDist < 0.5 && pawn.canMove()):
		stuckTimer += 1
		if(stuckTimer >= 8):
			pawn.teleportToNextPathPosition()
			stuckTimer = 0
		elif((stuckTimer % 3) == 2):
			if(_isLeashed && pawn.teleportToLeasher()):
				stuckTimer = 0
			else:
				doJump()
		if(stuckTimer == 3):
			pawn.teleportLeashedToUs()
	elif(stuckTimer > 0):
		stuckTimer = int(stuckTimer * 0.5)
	
	savedPos = curPos
	
	#if(RNG.chance(20)):
	#	startSubAction("Wait")

func getDebugText() -> String:
	return "pos:"+strSmart(target)+",timer:"+strSmart(stuckTimer)
