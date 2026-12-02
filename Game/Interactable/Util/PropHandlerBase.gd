extends Node3D
class_name PropHandlerBase

func getInteractCategory(_pawn:CharacterPawn) -> InteractCategory:
	var category := InteractCategory.new()
	
	category.categoryName = "Prop"
	#category.interactEntries.append(InteractEntryDo.create("SitProp", ["dom"]))
	#category.interactEntries.append_array(getQuickInteractActions(_pawn))
	
	return category

func getQuickInteractActions(_pawn:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	#result.append(InteractEntryDo.create("SitProp", ["dom",]))
	return result

func getGenericActionName(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> String:
	return "ERROR!"

func canDoGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func doGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func canDoGenericDelayedAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return canDoGenericAction(_id, _args, _context, _action)

func doGenericDelayedAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func getAllSitterSlots() -> Array[String]:
	return []

func getAllFreeSitterSlots() -> Array[String]:
	var theSlots := getAllSitterSlots()
	var result:Array[String]
	
	for theSlot in theSlots:
		if(!getSitterSlot(theSlot)):
			result.append(theSlot)
	
	return result

func canUseSitterSlot(_slot:String) -> bool:
	return true

func canGetUpFromSlot(_slot:String) -> bool:
	return true

func getSitterSlot(_slot:String) -> CharacterPawn:
	#return sit_spawner.getSitter(_slot)
	return null

func getSlotOfPawn(_pawn:CharacterPawn) -> String:
	for theSlot in getAllSitterSlots():
		if(getSitterSlot(theSlot) == _pawn):
			return theSlot
	return ""

func setSitter(_slot:String, _pawn:CharacterPawn) -> bool:
	#if(!_pawn):
		#sit_spawner.despawn()
		#return true
	#if(!sit_spawner.isSpawned()):
		#sit_spawner.spawn()
		##sit_spawner.setProp("stocks", stocks)
	#sit_spawner.setSitter(_slot, _pawn)
	return false

# pawns should be in the order of importance [main, target, extra1, extra2, etc]
# returns {sexType=SexType.AgainstWall, roles={dom=pawn1,sub=pawn2}, pos=vec3, ang=vec3}
# returns {} if no support
func getSexStartInfo(_pawns:Array[CharacterPawn]) -> Dictionary:
	return {}

func createSexStartInfo(_sexType:String, _roles:Dictionary[String, CharacterPawn], _pos:Vector3, _ang:Vector3) -> Dictionary:
	return {
		sexType = _sexType,
		roles = _roles,
		pos = _pos,
		ang = _ang,
	}

func canStartSexOnProp(_pawns:Array[CharacterPawn]) -> bool:
	return !getSexStartInfo(_pawns).is_empty()




const ACTION_OK:int = PropUI.ACTION_OK
const ACTION_FAILED:int = PropUI.ACTION_FAILED
const ACTION_IMPOSSIBLE:int = PropUI.ACTION_IMPOSSIBLE
const ACTION_UNHANDLED:int = PropUI.ACTION_UNHANDLED
const ACTION_OK_STOP:int = PropUI.ACTION_OK_STOP
const ACTION_BAD_ARGS:int = PropUI.ACTION_BAD_ARGS
func onPropUIStartInteraction(_propUI:PropUI, _user:CharacterPawn, _isPlayer:bool):
	pass

func onPropUIGlobalEvent(_propUI:PropUI, _eventID:int, _args:Array):
	pass

func onPropUIDoAction(_propUI:PropUI, _user:CharacterPawn, _actionID:String, _args:Array) -> int:
	# action id and args come from the client, make sure to check
	if(_actionID == "close"):
		#_user.setPropUI(null)
		#return ACTION_OK
		return ACTION_OK_STOP
	return ACTION_UNHANDLED

func getPropUIAIActions(_propUI:PropUI, _user:CharacterPawn) -> Array[Dictionary]:
	return [
		{
			PropUI.A_NAME: "Close",
			PropUI.A_ACTION: "close",
			PropUI.A_AI_CLOSE: true,
		},
	]

func onPropUIDoThink(_propUI:PropUI, _pawn:CharacterPawn, _aiAction:AIAction2Base, _intent:String, _intentArgs:Array):
	if(!_propUI.aiStandMarker):
		_aiAction.setAction(null)
		return
	var thePos:Vector3 = _propUI.aiStandMarker.global_position
	if(_aiAction.getDistSquaredTo(thePos) > 0.26):
		_aiAction.setAction(AIAction.goTo(thePos, false, 5.0, 0.5))
	else:
		_aiAction.setAction(AIAction.lookAt(_propUI.aiLookAtTarget, true) if _propUI.aiLookAtTarget else null)
	pass

func getPropUINextAIAction(_propUI:PropUI, _pawn:CharacterPawn, _intent:String, _intentArgs:Array) -> Dictionary:
	#if(_intent == "buySomething"):
	#	return {action="buy", args=["painkillers"], complete=true}
	return {}

func canPropUISatisfyAIIntent(_propUI:PropUI, _pawn:CharacterPawn, _intent:String, _intentArgs:Array) -> bool:
	return true

func getPropUI(_type:String = "") -> PropUI:
	return null

func getArgInt(_args:Array, _index:int, _def:int = 0) -> int:
	if(_index < 0 || _index >= _args.size()):
		return _def
	if(_args[0] is int):
		return _args[0]
	return _def

func getArgStr(_args:Array, _index:int, _def:String = "") -> String:
	if(_index < 0 || _index >= _args.size()):
		return _def
	if(_args[0] is String):
		return _args[0]
	return _def
