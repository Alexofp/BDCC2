extends RefCounted
class_name VendomatEntryList

var vendomatType:String
var entries:Array[VendomatEntry]

func entry(_itemID:String, _price:int, _amount:int = 1) -> VendomatEntry:
	var theEntry:VendomatEntry = VendomatEntry.new()
	theEntry.list = self
	theEntry.vendomatType = vendomatType
	theEntry.itemID = _itemID
	theEntry.price = _price
	theEntry.amount = _amount
	return theEntry

func getFinalPrice(_entry:VendomatEntry, _buyer:CharacterPawn) -> int:
	return _entry.price

func canBuy(_entry:VendomatEntry, _buyer:CharacterPawn) -> bool:
	return true

func getAIBuyScore(_entry:VendomatEntry, _buyer:CharacterPawn) -> float:
	var theItemRef:ItemBase = _entry.getItemRef()
	if(!theItemRef):
		return 0.0
	var theTargetInv:Inventory = _buyer.getInventory()
	var amountHasAlready:int = theTargetInv.getAmountOfSameIshItems(theItemRef)
	
	var theCtx := ItemValueContext.make(_buyer.getCharacter(), _buyer.getCharacter(), ItemValueContext.Buy)
	var theValue:float = theItemRef.calculateItemValue(theCtx)
	
	if(amountHasAlready > 0):
		theValue *= pow(theItemRef.getBuyItemAlreadyHasThisItemValueDebuff(), float(amountHasAlready))
	
	return (theValue + _entry.aiScoreAdd) * _entry.aiScoreMult
