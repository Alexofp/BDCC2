extends AIGoalStatic

var hasThingsToDo:bool = false

func _init() -> void:
	id = "DressUp"
	importantGoal = true

func getScore() -> float:
	if(hasThingsToDo):
		return 2.0
	return 0.0

func getKeepScore() -> float:
	if(hasThingsToDo):
		return 2.1
	return 0.0

func doThink(_action:AIAction2Base):
	var theAction:AIAction2Base = getDressAIAction()
	if(!theAction):
		hasThingsToDo = false
		_action.setAction(null)
		return
	
	_action.setAction(theAction)

func processVeryRare(_dt:float):
	var theAction:AIAction2Base = getDressAIAction()
	if(!theAction):
		hasThingsToDo = false
	else:
		hasThingsToDo = true

const MUST_COVER_SLOTS:Array[int] = [
	InventorySlot.Bottom,
	InventorySlot.Top,
	InventorySlot.UnderwearBottom,
	InventorySlot.UnderwearTop,
]

# Pretty slow. Goes over every equipped item and every stored item. Dunno how to optimize.
func getDressAIAction() -> AIAction2Base:
	var theInv:Inventory = pawn.getInventory()
	var theContext:ItemUseContext = ItemUseContext.makeSelf(pawn)
	
	for theSlot:int in MUST_COVER_SLOTS:
		var theEquippedItem:ItemBase = theInv.getEquippedItem(theSlot)
		var theEquippedScore:float = theEquippedItem.getWearValueFor(pawn) if theEquippedItem else 0.0
		var theItemsForThisSlot:Array[ItemBase] = theInv.findStoredItemsForSlot(theSlot)
		for theStoredItem:ItemBase in theItemsForThisSlot:
			var theStoredWearScore:float = theStoredItem.getWearValueFor(pawn)
			
			if(theStoredWearScore > 0.0 && theStoredWearScore > theEquippedScore):
				if(theEquippedItem):
					var theUnEquipActions:Array[Dictionary] = theEquippedItem.getItemActionsWithField(theContext, ItemBase.A_AI_UNEQUIP)
					if(!theUnEquipActions.is_empty()):
						return AIAction.useItemSelf(theEquippedItem, theUnEquipActions[0])
					continue
				var theEquipActions:Array[Dictionary] = theStoredItem.getItemActionsWithField(theContext, ItemBase.A_AI_EQUIP)
				if(!theEquipActions.is_empty()):
					return AIAction.useItemSelf(theStoredItem, theEquipActions[0])
	
	for theSlot:int in theInv.equipped:
		var theEquippedItem:ItemBase = theInv.equipped[theSlot]
		var theDressUpActions:Array[Dictionary] = theEquippedItem.getDressUpItemActions(theContext)
		if(!theDressUpActions.is_empty()):
			return AIAction.useItemSelf(theEquippedItem, theDressUpActions[0])
		
	return null
