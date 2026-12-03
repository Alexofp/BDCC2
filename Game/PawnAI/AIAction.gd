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

static func doAction(_target:Node3D, _actionID:String, _args:Array = [], _shouldRun:bool = true) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/DoAction.gd").new()
	theAction.target = _target
	theAction.actionID = _actionID
	theAction.actionArgs = _args
	theAction.shouldRun = _shouldRun
	return theAction

static func despawn() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Despawn.gd").new()
	return theAction

static func facePawn(_pawn:CharacterPawn) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Face.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	return theAction

static func facePawnID(_pawnID:String) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Face.gd").new()
	theAction.targetPawnID = _pawnID
	return theAction

static func followPawn(_pawn:CharacterPawn, _followDist:float = 5.0, _faceIfClose:bool = true) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Follow.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	theAction.followDistance = _followDist
	theAction.faceIfClose = _faceIfClose
	return theAction

static func followPawnID(_pawnID:String, _followDist:float = 5.0) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Follow.gd").new()
	theAction.targetPawnID = _pawnID
	theAction.followDistance = _followDist
	return theAction

static func unleashPawn(_pawn:CharacterPawn) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/StopLeashing.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	return theAction

static func unleashPawnID(_pawnID:String) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/StopLeashing.gd").new()
	theAction.targetPawnID = _pawnID
	return theAction

static func leashPawn(_pawn:CharacterPawn) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/LeashPawn.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	return theAction

static func leashPawnID(_pawnID:String) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/LeashPawn.gd").new()
	theAction.targetPawnID = _pawnID
	return theAction

static func wander() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Wander.gd").new()
	return theAction

static func sitAndChill() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/SitAndChill.gd").new()
	return theAction

static func mineRocks() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/MineRocks.gd").new()
	return theAction

static func leanAndChill() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/LeanAndChill.gd").new()
	return theAction

static func obey() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Obey.gd").new()
	return theAction

static func leashAndWalkPawn(_pawn:CharacterPawn, _loc:Vector3) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/LeashWalkTo.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	theAction.targetLoc = _loc
	return theAction

static func forceSitPawn(_pawn:CharacterPawn, _targetProp:PropHandlerBase) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/ForcePawnSit.gd").new()
	theAction.targetPawnID = _pawn.getID() if _pawn else ""
	theAction.targetProp = _targetProp
	return theAction

static func retryOnFail(_action:AIAction2Base, _tryCount:int = 3) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/RetryOnFail.gd").new()
	theAction.retryAction = _action
	theAction.tryCountMax = _tryCount
	return theAction

static func annoyedAt(_pawn:CharacterPawn) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/Annoyed.gd").new()
	theAction.targetPawnID = _pawn.getID()
	return theAction

static func useItemSelf(_item:ItemBase, _action:Dictionary) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/UseItemSelf.gd").new()
	theAction.itemUID = _item.uniqueID
	theAction.itemAction = _action
	return theAction

static func lookAt(_node:Node3D, _onlyTurn:bool = false) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/LookAt.gd").new()
	theAction.lookNode = _node
	theAction.onlyTurn = _onlyTurn
	return theAction

static func interactPropUI(_propUI:PropUI, _intent:String, _intentArgs:Array = []) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/InteractPropUI.gd").new()
	theAction.propUI = _propUI
	theAction.intent = _intent
	theAction.intentArgs = _intentArgs
	return theAction

static func buyItemFromVendomat(_itemID:String) -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/BuyItemFromVendomat.gd").new()
	theAction.itemID = _itemID
	return theAction

static func buySomethingFromVendomat() -> AIAction2Base:
	var theAction:AIAction2Base = preload("res://Game/PawnAI/Actions2/BuySomethingFromVendomat.gd").new()
	return theAction
