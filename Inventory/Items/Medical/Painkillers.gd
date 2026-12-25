extends ItemBase

func _init():
	id = "Painkillers"
	flags = FLAG_AI_DO_ACTIONS

func getName() -> String:
	return "Painkillers"

func getDescription() -> String:
	return "Helps against pain."

func canCombine() -> bool:
	return true

func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		{
			A_NAME: "Use",
			A_DESC: "Use the painkillers",
			A_ACTION: "use",
			A_DELAY: 2.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb use} painkillers.",
			A_DELAY_GESTURE: DollGesture.HeadNodHard,
		},
		#{
		#	A_NAME: "Hold",
		#	A_DESC: "Equip the painkillers",
		#	A_ACTION: "hold",
		#},
	]

func doItemAction(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	#if(_id == "hold"):
	#	var theInv:Inventory = getInventory()
	#	if(theInv.getEquippedItem(InventorySlot.Holding) == self):
	#		theInv.setHeldItem(null)
	#		return ITEM_USE_OK
	#	theInv.setHeldItem(self)
	#	return ITEM_USE_OK
	if(_id == "use"):
		var theChar:BaseCharacter = getCharacter()
		if(theChar):
			theChar.charState.addPain(-1.0)
		removeOne()
		return ITEM_USE_OK
	
	return ITEM_USE_UNHANDLED

func getItemActionAIScore(_context:ItemUseContext, _actionID:String, _actionScore:float, _action:Dictionary) -> float:
	if(_actionID == "use"):
		var thePainLevel:float = _context.user.getCharacter().getPainLevel()
		if(thePainLevel > (0.5 - minf(amount*0.1, 0.3))):
			return thePainLevel*0.1
		return 0.0
	return _actionScore

func getStealChance(_isEquipped:bool = false) -> float:
	return 0.8

func getBuyPrice() -> int:
	return 4

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(1.0),
		ItemValue.itemValueTagBased(ItemValueTag.MedsHelpful, 1.0),
	]
