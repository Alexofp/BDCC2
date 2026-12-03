extends AIAction2Base

var itemID:String

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["iid"] = itemID
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	itemID = SAVE.loadStr(_data, "iid")

func _init() -> void:
	id = "BuyItemFromVendomat"
	#flags = FLAG_THINK_WHILE_SUBACTION

func tryCombine(_otherAction:AIAction2Base) -> bool:
	itemID = _otherAction.itemID
	return true

func isPossible() -> bool:
	#if(propUI):
	#	return true
	#return false
	return true

func think():
	var theItem:ItemBase = GlobalRegistry.getItemRef(itemID)
	if(!theItem || !(theItem.cachedFlags & ItemBase.CACHEDFLAG_HAS_VENDOMAT_ENTRIES)):
		impossibleAction()
		return
	
	var theEntries:Array[VendomatEntry] = GlobalRegistry.getVendomatEntriesForItemID(itemID)
	if(theEntries.is_empty()):
		impossibleAction()
		return
	
	var ourPos:Vector3 = pawn.global_position
	for theEntry:VendomatEntry in theEntries:
		var theVend:PropVendomat = GM.world.getClosestVendomat(ourPos, theEntry.vendomatType)
		if(!theVend):
			continue
		if(!theEntry.canBuyAndAfford(pawn)):
			continue
		setAction(AIAction.interactPropUI(theVend.getPropUI(), PropVendomat.INTENT_BUY_ITEMID, [itemID]))
		return
	impossibleAction()

func onSubActionEnded(_status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == STATUS_COMPLETED):
		completeAction()
	else:
		failAction()
	return true
