extends ItemBase

var ownerID:String # Who owns these items
var stolenAt:int
var items:Inventory = Inventory.new()

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["oid"] = ownerID
	_data["sa"] = stolenAt
	_data["itms"] = items.saveData()
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	ownerID = SAVE.loadStr(_data, "oid")
	stolenAt = SAVE.loadInt(_data, "sa")
	items.loadData(SAVE.loadDict(_data, "itms"))

func _init():
	id = ItemID.BagOfStolenItems
	items.noSync = true
	items.onChange.connect(bagInventoryOnChange)

func getName() -> String:
	if(ownerID.is_empty()):
		return "Bag"
	var theChar:BaseCharacter = GM.main.characterRegistry.getCharacter(ownerID)
	if(!theChar):
		return "Someone's items"
	return theChar.getName()+"'s items"

func getDescription() -> String:
	var theExtra:String = ""
	if(getTimeUntilCanOpen() > 0):
		theExtra = "\n\n[color=red]Can't open this bag for "+str(Util.getTimeStringShort(getTimeUntilCanOpen())+"[/color]")
	return "A bag with stolen items! It has:\n"+items.getPickupName()+theExtra

func getSecondsNoOpen() -> int:
	return 300

func getTimeUntilCanOpen() -> int:
	var curTime:int = GM.main.timeManager.getTimeFull()
	var theSeconds:int = getSecondsNoOpen() + stolenAt - curTime
	return theSeconds

func bagInventoryOnChange(_invChange:InventoryChange):
	if(!Network.isServerNotSingleplayer()):
		return
	sendGlobalEvent(0, [items.saveData()], false, false)

func onGlobalEvent(_eventID:int, _args:Array):
	if(_eventID == 0):
		if(_args.size() > 0 && (_args[0] is Dictionary)):
			items.loadData(_args[0])

func canDropItem() -> bool:
	if(getTimeUntilCanOpen() > 0 && getCharacter() && ownerID != getCharacter().getID()):
		return false
	
	return super.canDropItem()

func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		{
			A_CAN_DO: canDropItem(),
			A_NAME: "Open bag",
			A_DESC: "Get the items",
			A_ACTION: "open",
			A_AI_SCORE: 0.01,
		},
	]

func doItemAction(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	if(_id == "open"):
		doOpenForPawn(getPawn())
		return ITEM_USE_OK
	
	return ITEM_USE_UNHANDLED

func getActions() -> Array:
	var theActions:Array = []
	if(canDropItem()):
		theActions.append(itemAction("Open bag", "Get the items", "open", [], 0.01))
	return theActions

func doAction(_id:String, _args:Array):
	if(_id == "open"):
		doOpenForPawn(getPawn())

func doOpenForPawn(_pawn:CharacterPawn):
	var theOwnerPawn:CharacterPawn = GM.main.pawn_registry.getPawn(ownerID)
	
	var theInv:Inventory = _pawn.getInventory()
	if(!theInv):
		return
	while(!items.items.is_empty()):
		var theItem:ItemBase = items.items.front()
		items.removeItem(theItem)
		theInv.addItem(theItem)
	removeSelf()
	if(theOwnerPawn):
		theOwnerPawn.sendToChat("Rumors spread fast. "+_pawn.getFullName()+" has just opened the stolen bag of items, you can no longer retrieve it.", Color(0.87, 0.76, 0.4, 1.0))

func canGiftItemAtAll() -> bool:
	return false
