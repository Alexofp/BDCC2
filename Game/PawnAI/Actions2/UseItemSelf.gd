extends AIAction2Base

var itemUID:int
var itemAction:Dictionary

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["iuid"] = itemUID
	theData["ia"] = itemAction
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	itemUID = SAVE.loadInt(_data, "iuid")
	itemAction = SAVE.loadDict(_data, "ia")

func _init() -> void:
	id = "UseItemSelf"

func tryCombine(_otherAction:AIAction2Base) -> bool:
	itemUID = _otherAction.itemUID
	itemAction = _otherAction.itemAction
	return true

func think():
	if(pawn.isDoingSomething()):
		return
	var theInv:Inventory = pawn.getInventory()

	var theItem:ItemBase = theInv.findItemByUniqueID(itemUID)
	if(!theItem || itemAction.is_empty()):
		impossibleAction()
		return
	
	var theContext:ItemUseContext = ItemUseContext.makeSelf(pawn)
	var theReason:int = theItem.canDoItemActionReason(theContext, itemAction)
	if(theReason == ItemBase.ITEM_USE_CANT_WHILE_DEFEATED):
		return # Just wait?
	elif(theReason == ItemBase.ITEM_USE_IMPOSSIBLE):
		impossibleAction()
		return
	elif(theReason != ItemBase.ITEM_USE_OK):
		failAction()
		return
	
	var theRes:int = theItem.tryDoItemAction(theContext, itemAction)
	if(theRes == ItemBase.ITEM_USE_IMPOSSIBLE):
		impossibleAction()
		return
	elif(theRes != ItemBase.ITEM_USE_OK):
		failAction()
		return
	completeAction()
	return
