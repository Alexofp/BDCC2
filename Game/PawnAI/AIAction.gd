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

static func interaction() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Interaction.gd").new()
	return theAction

static func goal() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Goal.gd").new()
	return theAction

static func approachPawn(_pawn:CharacterPawn) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/ApproachPawn.gd").new()
	theAction.targetPawn = _pawn.getID() if _pawn else ""
	return theAction

static func approachPawnID(_pawnID:String) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/ApproachPawn.gd").new()
	theAction.targetPawn = _pawnID
	return theAction

static func plan(_actions:Array[AIAction2Base]) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Plan.gd").new()
	theAction.actions = _actions
	return theAction
