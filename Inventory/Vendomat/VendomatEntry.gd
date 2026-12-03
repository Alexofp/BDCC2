extends RefCounted
class_name VendomatEntry

var list:VendomatEntryList
var vendomatType:String
var itemID:String
var price:int = 5
var amount:int = 1
var itemRef:ItemBase
var aiScoreAdd:float = 0.0
var aiScoreMult:float = 1.0

func setAIScore(_add:float, _mult:float) -> VendomatEntry:
	aiScoreAdd = _add
	aiScoreMult = _mult
	return self

#static func make(_list:VendomatEntryList, _itemID:String, _price:int, _amount:int = 1) -> VendomatEntry:
#	var theEntry:VendomatEntry = VendomatEntry.new()
#	theEntry.list = _list
#	theEntry.itemID = _itemID
#	theEntry.price = _price
#	theEntry.amount = _amount
#	return theEntry

func getAIBuyScore(_buyer:CharacterPawn) -> float:
	if(!list):
		return 0.0
	return list.getAIBuyScore(self, _buyer)

func getPrice(_buyer:CharacterPawn) -> int:
	if(!list):
		return price
	return list.getFinalPrice(self, _buyer)

func canBuy(_buyer:CharacterPawn) -> bool:
	if(!list):
		return true
	return list.canBuy(self, _buyer)

func canAfford(_buyer:CharacterPawn) -> bool:
	var thePrice:int = price
	if(list):
		thePrice = list.getFinalPrice(self, _buyer)
	return _buyer.getCredits() >= thePrice

func canBuyAndAfford(_buyer:CharacterPawn) -> bool:
	return canBuy(_buyer) && canAfford(_buyer)

func getRaw(_buyer:CharacterPawn) -> Array:
	#if(!list.canBuy(self, _buyer)):
	#	return []
	return [
		itemID,
		getPrice(_buyer),
		amount,
	]

func getItemRef() -> ItemBase:
	if(!itemRef):
		itemRef = GlobalRegistry.getItemRef(itemID)
	return itemRef

static func fromRaw(_ar:Array) -> VendomatEntry:
	if(_ar.size() < 3):
		return null
	var theEntry:VendomatEntry = VendomatEntry.new()
	theEntry.itemID = _ar[0]
	theEntry.price = _ar[1]
	theEntry.amount = _ar[2]
	return theEntry
