extends DollControllerState

func canSit() -> bool:
	return false

func onStart(_doll:DollController, _args:Array, _oldState:int):
	_doll.velocity = Vector3.ZERO
	_doll.knockbackVelocity = Vector3.ZERO
	pawn.updatePoseHandler()

func canJump(_doll:DollController) -> bool:
	return false

func processCameraPivotPosition(_doll:DollController, _dt:float):
	var CameraPivot := _doll.CameraPivot
	var SpringArm := _doll.SpringArm
	
	SpringArm.position.x = 0.0
	CameraPivot.global_position = _doll.getBodySkeleton().getChestBoneAttachment().global_position + Vector3(0.0, 0.3, 0.0)

func isControllingLookDir() -> bool:
	return true

func isStandingOrCanGetUpEasily() -> bool:
	var curPoseSpot := GM.sitManager.getSeatOfPawn(pawn)
	if(curPoseSpot):
		var theHandler := curPoseSpot.getHandler()
		if(theHandler is PropHandlerBase):
			var ourSlot:String = theHandler.getSlotOfPawn(pawn)
			if(ourSlot.is_empty()):
				return false
			if(!theHandler.canGetUpFromSlot(ourSlot)):
				return false
	return true

func processAnimation(_doll:DollController, _dt:float):
	_doll.getDoll().playLocomotionType(Doll.LOC_DISABLED)#animStand()

# Vec3(head, neck, chest)
func getTargetVecForLookAtModifiers(_doll:DollController) -> Vector3:
	return Vector3(1.0, 1.0, 0.0)

func canBeDefeated() -> bool:
	return true

func canCollapse() -> bool:
	return false

func shouldRotateToTargetSpeed() -> bool:
	return false
