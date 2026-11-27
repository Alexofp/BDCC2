extends PawnActionBase

func _init() -> void:
	id = "ItemActionDelayed"

func getVisibleName(_context:PawnActionContext) -> String:
	return "Shouldn't see this"

func canDoAction(_context:PawnActionContext) -> bool:
	return true

func doDelayedAction(_context:PawnActionContext) -> bool:
	var theCharacter := _context.pawn.getCharacter()
	if(!theCharacter):
		return false
	var theInv:Inventory = theCharacter.getInventory()
	
	var theItem:ItemBase = theInv.findItemByUniqueID(_context.args[0])
	if(!theItem):
		return false
	#theItem.doActionFinal(_context.args[1], _context.args[2])
	var theActionID:String = _context.args[1]
	var theStuff:Array = _context.args[2]
	var theAction:Dictionary = theStuff[0]
	var theUseContext:ItemUseContext = ItemUseContext.fromNetwork(theStuff[1])
	return theItem.doItemActionFinal(theUseContext, theActionID, theAction) == theItem.ITEM_USE_OK
