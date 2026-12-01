extends Node
class_name PropUISystem

var props:Array[PropUI]
var pawnToProp:Dictionary[CharacterPawn, PropUI]
var propToPawns:Dictionary[PropUI, Array] # dict[propUI, array[CharacterPawn]]

func registerPropUI(_propUI:PropUI):
	props.append(_propUI)
	_propUI.tree_exiting.connect(onPropUIDeleted.bind(_propUI))
	var thePawns:Array[CharacterPawn] = []
	propToPawns[_propUI] = thePawns

func onPropUIDeleted(_propUI:PropUI):
	props.erase(_propUI)

func onPawnDelete(_pawn:CharacterPawn):
	if(!Network.isServer()):
		return
	setPropForPawn(_pawn, null)

func doPropUIAction(_propUI:PropUI, _pawn:CharacterPawn, _actionID:String, _args:Array):
	if(!_pawn):
		return
	if(Network.isServer()):
		var thePropUI:PropUI = getPropForPawn(_pawn)
		if(!thePropUI):
			return
		thePropUI.doPropUIAction(_pawn, _actionID, _args)
	else:
		doPropUIAction_SERVERRPC.rpc_id(1, _pawn.getID(), _actionID, _args)

@rpc("any_peer", "call_remote", "reliable")
func doPropUIAction_SERVERRPC(_pawnID:String, _actionID:String, _args:Array):
	var thePawn:CharacterPawn = GM.main.pawn_registry.getPawn(_pawnID)
	if(!thePawn || !thePawn.isControlledByRPCSender()): # Anti-cheat
		return
	var thePropUI:PropUI = getPropForPawn(thePawn)
	if(!thePropUI):
		return
	# Can check here if the prop has this action?
	thePropUI.doPropUIAction(thePawn, _actionID, _args)

func askStopPropUI(_pawn:CharacterPawn):
	if(!_pawn):
		return
	if(Network.isServer()):
		setPropForPawn(_pawn, null)
		return
	askStopPropUI_SERVERRPC.rpc_id(1, _pawn.getID())

@rpc("any_peer", "call_remote", "reliable")
func askStopPropUI_SERVERRPC(_pawnID:String):
	var thePawn:CharacterPawn = GM.main.pawn_registry.getPawn(_pawnID)
	if(!thePawn || !thePawn.isControlledByRPCSender()): # Anti-cheat
		return
	setPropForPawn(thePawn, null)

func setPropForPawn(_pawn:CharacterPawn, _prop:PropUI):
	if(pawnToProp.has(_pawn)):
		var _existingProp:PropUI = pawnToProp[_pawn]
		if(propToPawns.has(_existingProp)):
			propToPawns[_existingProp].erase(_pawn)
		pawnToProp.erase(_pawn)
		_pawn.tree_exiting.disconnect(onPawnDelete.bind(_pawn))
	
	if(_prop):
		pawnToProp[_pawn] = _prop
		propToPawns[_prop].append(_pawn)
		_pawn.tree_exiting.connect(onPawnDelete.bind(_pawn))
	
	if(_prop && _pawn && Network.isServer()):
		_prop.onStartInteraction(_pawn, _pawn.isControlledByAnyPlayer())
	
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(setPropForPawn_RPC.bind(_pawn.getID() if _pawn else "", GI.getUniqueIDOf(_prop) if _prop else []))

@rpc("authority", "call_remote", "reliable")
func setPropForPawn_RPC(_pawnID:String, _prop:Array):
	var thePawnIsNull:bool = _pawnID.is_empty()
	var thePropIsNull:bool = _prop.is_empty()
	
	var thePawn:CharacterPawn = GM.main.pawn_registry.getPawn(_pawnID) if !thePawnIsNull else null
	var theProp:PropUI = GI.getNodeByUniqueID(_prop) if !thePropIsNull else null
	if((!thePawnIsNull && !thePawn) || (!thePropIsNull && !theProp)):
		Log.error("setPropForPawn_RPC SOMETHING WENT WRONG. Pawn:"+str(thePawn)+" Prop:"+str(theProp))
		return
	setPropForPawn(thePawn, theProp)

func getPropForPawn(_pawn:CharacterPawn) -> PropUI:
	return pawnToProp[_pawn] if pawnToProp.has(_pawn) else null

func getPawnsOfProp(_prop:PropUI) -> Array[CharacterPawn]:
	return propToPawns[_prop] if propToPawns.has(_prop) else []

func saveNetworkData() -> Bins:
	return Bins.saveStartEnd([
		Bins.Var, saveData(),
	])

func loadNetworkData(_data:Bins):
	_data.loadStart()
	loadData(_data.readVar())
	_data.endLoad()

# save pawn id = nodepath of the prop?
func saveData() -> Dictionary:
	return {}

func loadData(_data:Dictionary):
	pass
