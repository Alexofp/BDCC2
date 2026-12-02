extends Node
class_name PropUI

@export var target:Node
@export var uiScene:PackedScene
#@export var propID:String
@export var aiStandMarker:Node3D
@export var aiLookAtTarget:Node3D

signal onGlobalEventSignal(_eventID:int, _args:Array)

func _enter_tree() -> void:
	# Add us to the system
	GM.main.prop_ui_system.registerPropUI(self)
	pass

const ACTION_OK:int = 0
const ACTION_FAILED:int = 1
const ACTION_IMPOSSIBLE:int = 2
const ACTION_UNHANDLED:int = 3
const ACTION_OK_STOP:int = 4
const ACTION_BAD_ARGS:int = 5

# Copy these functions to your prop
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

# Probably won't be needed?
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

# End of functions to copy to your prop


# Called on the server
func onStartInteraction(_user:CharacterPawn, _isPlayer:bool):
	if(target && target.has_method("onPropUIStartInteraction")):
		target.onPropUIStartInteraction(self, _user, _isPlayer)

func doPropUIAction(_user:CharacterPawn, _actionID:String, _args:Array) -> int:
	if(target && target.has_method("onPropUIDoAction")):
		var theRes:int = target.onPropUIDoAction(self, _user, _actionID, _args)
		if(theRes == ACTION_OK_STOP && _user):
			_user.setPropUI(null)
		return theRes
	return ACTION_UNHANDLED

# Only send simple stuff that can be saved.
func sendGlobalEvent(_eventID:int, _args:Array = [], _sendLocally:bool = true, _specificCharID:String = ""):
	if(!Network.isServer()):
		return
	if(_sendLocally):
		if(_specificCharID.is_empty() || (GM.pc && GM.pc.getID() == _specificCharID)):
			onGlobalEventFinal(_eventID, _args)
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(sendGlobalEvent_RPC.bind(_eventID, _args, _specificCharID))

@rpc("authority", "call_remote", "reliable")
func sendGlobalEvent_RPC(_eventID:int, _args:Array = [], _specificCharID:String = ""):
	if(_specificCharID.is_empty() || (GM.pc && GM.pc.getID() == _specificCharID)):
		onGlobalEventFinal(_eventID, _args)

func onGlobalEventFinal(_eventID:int, _args:Array):
	onGlobalEvent(_eventID, _args)
	onGlobalEventSignal.emit(_eventID, _args)
	
func onGlobalEvent(_eventID:int, _args:Array):
	if(target && target.has_method("onPropUIGlobalEvent")):
		target.onPropUIGlobalEvent(self, _eventID, _args)

func createUI() -> PropUIControl:
	return uiScene.instantiate()

func addPawn(_pawn:CharacterPawn):
	if(!_pawn || !Network.isServer()):
		return
	GM.main.prop_ui_system.setPropForPawn(_pawn, self)

func openForPawn(_pawn:CharacterPawn):
	if(!_pawn || !Network.isServer()):
		return
	GM.main.prop_ui_system.setPropForPawn(_pawn, self)

const A_NAME:int = 0
const A_ACTION:int = 1
const A_ARGS:int = 2
const A_AI_CLOSE:int = 3
# getAIActions() ?
func getAIActions(_user:CharacterPawn) -> Array[Dictionary]:
	if(target && target.has_method("getPropUIAIActions")):
		return target.getPropUIAIActions(self, _user)
	
	return [
		{
			A_NAME: "Close",
			A_ACTION: "close",
			A_AI_CLOSE: true,
		},
		#{
		#	A_NAME: "Buy Painkillers",
		#	A_ACTION: "buy",
		#	A_ARGS: ["Painkillers"],
		#},
	]


#func saveData() -> Dictionary:
#	return {}
#
#func loadData(_data:Dictionary):
#	pass
