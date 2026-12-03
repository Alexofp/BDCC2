extends PropHandlerBase
class_name PropVendomat

# supported intents (and args):
# buyItemID ["itemID"]
# buySomething []
const INTENT_BUY_ITEMID:String = "buyItemID"
const INTENT_BUY_SOMETHING:String = "buySomething"

@export var vendomatType:String = "test"

@onready var pawn_interactable: PawnInteractable = %PawnInteractable
@onready var prop_ui: PropUI = %PropUI

func _ready() -> void:
	pawn_interactable.setTarget(self)
	World.addThing(WorldThing.Vendomat, self)

func getInteractCategory(_pawn:CharacterPawn) -> InteractCategory:
	var category := InteractCategory.new()
	
	category.categoryName = "Debug item giver"
	category.interactEntries.append(InteractEntryDo.create("Generic", ["openUI"]))
	#category.interactEntries.append_array(getQuickInteractActions(_pawn))
	
	return category

func getQuickInteractActions(_pawn:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	result.append(InteractEntryDo.create("Generic", ["openUI"]))
	#result.append(InteractEntryDo.create("SitProp", ["dom",]))
	return result

func getGenericActionName(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> String:
	if(_id == "openUI"):
		return "Get any item menu"
	return "ERROR!"

func canDoGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func doGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	if(_id == "openUI"):
		var theDoll := _context.pawn.getDoll()
		if(!theDoll):
			return false
		var nid := theDoll.getNetworkPlayerID()
		if(nid < 0):
			return false
		#GM.netNodes.sendGlobalEvent(self, "openUI", [nid, GI.getUniqueIDOf(theDoll)])
		prop_ui.openForPawn(_context.pawn)
		return true
	return true

func handleGlobalEvent(_id:String, _args:Array):
	#Log.Print("GLOBAL EVENT: "+_id)
	if(_id == "openUI" && _args.size() >= 2):
		if(Network.getMultiplayerID() == _args[0]):
			var theGiverUI = load("res://UI/Util/debug_item_giver_ui.tscn").instantiate()
			theGiverUI.giverNode = weakref(self)
			theGiverUI.dollUser = _args[1]
			GM.main.addUINode(theGiverUI)

#func _process(_delta: float) -> void:
	#if(!UIHandler.hasAnyUIVisible() && Input.is_action_just_pressed("debug_item_giver")):
		#var theGiverUI = load("res://UI/Util/debug_item_giver_ui.tscn").instantiate()
		#theGiverUI.giverNode = weakref(self)
		#theGiverUI.dollUser = GI.getUniqueIDOf(GM.pcDoll)
		#GM.main.addUINode(theGiverUI)

func handleServerEvent(_id:String, _args:Array):
	if(_id == "giveItem" && _args.size() >= 2):
		var _theItemID:String = _args[0]
		var theDoll:DollController = GI.getNodeByUniqueID(_args[1])
		
		if(!theDoll):
			return
		
		Log.Print("GIVING ITEM "+str(_theItemID)+" TO NPC "+str(theDoll.getCharacter().getID()))
		theDoll.getCharacter().getInventory().addItem(GlobalRegistry.createItem(_theItemID))
	
	if(_id == "equipItem" && _args.size() >= 3):
		var _theSlot:int = _args[0]
		var _theItemID:String = _args[1]
		var theDoll:DollController = GI.getNodeByUniqueID(_args[2])
		
		if(!theDoll):
			return
		
		Log.Print("EQUIPPING ITEM "+str(_theItemID)+" TO NPC "+str(theDoll.getCharacter().getID()))
		theDoll.getCharacter().getInventory().setEquippedItem(_theSlot, GlobalRegistry.createItem(_theItemID) if !_theItemID.is_empty() else null)

func onPropUIStartInteraction(_propUI:PropUI, _user:CharacterPawn, _isPlayer:bool):
	#if(_isPlayer):
	#	_propUI.sendGlobalEvent(1, [getVendomatEntriesRaw(_user)])
	pass

func onPropUIGlobalEvent(_propUI:PropUI, _eventID:int, _args:Array):
	pass

func onPropUIDoAction(_propUI:PropUI, _user:CharacterPawn, _actionID:String, _args:Array) -> int:
	# action id and args come from the client, make sure to check
	if(_actionID == "close"):
		return ACTION_OK_STOP
	if(_actionID == "askUpdate"):
		#_propUI.sendGlobalEvent(0, ["MEOW!"])
		_propUI.sendGlobalEvent(1, [getVendomatEntriesRaw(_user)], true, _user.getID())
		return ACTION_OK
	if(_actionID == "buy"):
		if(_args.size() < 1):
			return ACTION_BAD_ARGS
		var theIndex:int = getArgInt(_args, 0)
		var theItemID:String = getArgStr(_args, 1)
		
		var theEntries:Array[VendomatEntry] = getVendomatEntries(_user)
		if(theIndex < 0 || theIndex >= theEntries.size()):
			return ACTION_BAD_ARGS
		var theEntryToBuy:VendomatEntry = theEntries[theIndex]
		if(!theItemID.is_empty() && theEntryToBuy.itemID != theItemID):
			return ACTION_BAD_ARGS
		var theCost:int = theEntryToBuy.getPrice(_user)
		if(_user.getCredits() < theCost):
			_user.sendToChat("Not enough credits to buy this!")
			return ACTION_FAILED
		var theInv:Inventory = _user.getInventory()
		var theItem:ItemBase = GlobalRegistry.createItem(theEntryToBuy.itemID)
		if(theItem):
			_user.addCredits(-theCost)
			theItem.setAmount(theEntryToBuy.amount)
			theInv.addItem(theItem)
			_user.emote("bought "+((str(theEntryToBuy.amount)+"x ") if theEntryToBuy.amount != 1 else "")+theItem.getName()+" for "+str(theCost)+" credit"+("s" if theCost != 1 else ""))
			if(_user.isControlledByAnyPlayer()):
				_propUI.sendGlobalEvent(1, [getVendomatEntriesRaw(_user)], true, _user.getID())
		return ACTION_OK
		
	return ACTION_UNHANDLED

func getPropUIAIActions(_propUI:PropUI, _user:CharacterPawn) -> Array[Dictionary]:
	return [
		{
			PropUI.A_NAME: "Close",
			PropUI.A_ACTION: "close",
			PropUI.A_AI_CLOSE: true,
		},
	]

func getVendomatEntries(_buyer:CharacterPawn) -> Array[VendomatEntry]:
	var theEntries:Array[VendomatEntry] = GlobalRegistry.getVendomatEntries(vendomatType)
	var result:Array[VendomatEntry]
	for theEntry:VendomatEntry in theEntries:
		if(!theEntry.canBuy(_buyer)):
			continue
		result.append(theEntry)
	return result

func getVendomatEntriesRaw(_buyer:CharacterPawn) -> Array[Array]:
	var theEntries:Array[VendomatEntry] = GlobalRegistry.getVendomatEntries(vendomatType)
	var result:Array[Array]
	for theEntry:VendomatEntry in theEntries:
		if(!theEntry.canBuy(_buyer)):
			continue
		result.append(theEntry.getRaw(_buyer))
	return result

func getPropUINextAIAction(_propUI:PropUI, _pawn:CharacterPawn, _intent:String, _intentArgs:Array) -> Dictionary:
	if(_intent == INTENT_BUY_ITEMID):
		var theEntries:Array[VendomatEntry] = getVendomatEntries(_pawn)
		var _i:int = 0
		var _ourCreds:int = _pawn.getCredits()
		for theEntry:VendomatEntry in theEntries:
			if(theEntry.itemID == _intentArgs[0]):
				var thePrice:int = theEntry.getPrice(_pawn)
				if(_ourCreds >= thePrice):
					return {action="buy", args=[_i], complete=true}
			_i += 1
	if(_intent == INTENT_BUY_SOMETHING):
		var theEntries:Array[VendomatEntry] = getVendomatEntries(_pawn)
		var vendIndxToScore:Dictionary[int, float]
		var _i:int = -1
		var theTotalScore:float = 0.0
		for theEntry:VendomatEntry in theEntries:
			_i += 1
			if(!theEntry.canBuyAndAfford(_pawn)):
				continue
			var theScore:float = theEntry.getAIBuyScore(_pawn)
			if(theScore <= 0.0):
				continue
			theTotalScore += theScore
			vendIndxToScore[_i] = theScore
		if(vendIndxToScore.is_empty()):
			return {}
		if(theTotalScore < 1.0 && !RNG.chance(theTotalScore*100.0)):
			return {}
		var thePickedEntryIndx:int = RNG.pickWeightedDict(vendIndxToScore)
		return {action="buy", args=[thePickedEntryIndx], complete=RNG.chance(33.3)}
		
	return {}

func canPropUISatisfyAIIntent(_propUI:PropUI, _pawn:CharacterPawn, _intent:String, _intentArgs:Array) -> bool:
	if(_intent == INTENT_BUY_ITEMID):
		var theEntries:Array[VendomatEntry] = getVendomatEntries(_pawn)
		var _ourCreds:int = _pawn.getCredits()
		for theEntry:VendomatEntry in theEntries:
			if(theEntry.itemID == _intentArgs[0]):
				var thePrice:int = theEntry.getPrice(_pawn)
				if(_ourCreds >= thePrice):
					return true
		return false
	
	if(_intent == INTENT_BUY_SOMETHING):
		if(_pawn.getCredits() > 0):
			return true # Calc the item with the lowest price?
		return false
	return true

func getPropUI(_type:String = "") -> PropUI:
	return prop_ui
