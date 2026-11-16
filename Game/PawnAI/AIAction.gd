extends Object
class_name AIAction

static func basicAI() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/BasicAI.gd").new()
	return theAction

static func wait(_howLong:float) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Wait.gd").new()
	theAction.setTimer(_howLong)
	return theAction

static func goTo(_pos:Vector3, _run:bool = false, _runDist:float = 5.0, _completeDistance:float = 2.0) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/GoTo.gd").new()
	theAction.target = _pos
	theAction.run = _run
	theAction.runDist = _runDist
	theAction.completeDistance = _completeDistance
	return theAction

static func combat() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Combat.gd").new()
	return theAction
