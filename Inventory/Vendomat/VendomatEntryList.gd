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
