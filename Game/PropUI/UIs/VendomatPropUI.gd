extends PropUIControl

@onready var buy_tab: VBoxContainer = %BuyTab
@onready var buy_item_list: ItemList = %BuyItemList
@onready var have_credits_label: Label = %HaveCreditsLabel
@onready var buy_button: Button = %BuyButton

var entries:Array[VendomatEntry]
var selectedIndx:int = -1

func _on_close_button_pressed() -> void:
	askCloseMe()

# 1 = raw entries
func onGlobalEvent(_eventID:int, _args:Array):
	if(_eventID == 1):
		var theEntries:Array[VendomatEntry]
		for theRawEntry:Array in _args[0]:
			var theEntry:VendomatEntry = VendomatEntry.fromRaw(theRawEntry)
			if(!theEntry):
				continue
			theEntries.append(theEntry)
		entries = theEntries
		updateList()
	pass

func onOpen():
	doAction("askUpdate")
	updateBuyButton()
	
func updateList():
	buy_item_list.clear()
	
	var _i:int = 0
	for theEntry:VendomatEntry in entries:
		var theItem:ItemBase = GlobalRegistry.getItemRef(theEntry.itemID)
		var theItemName:String = theItem.getName() if theItem else "Unknown"
		if(theEntry.amount > 1):
			theItemName = str(theEntry.amount)+"x "+theItemName
		theItemName += " ("+str(theEntry.price)+" credit"+(("s" if theEntry.price != 1 else "")+")")
		buy_item_list.add_item(theItemName)
		if(_i == selectedIndx):
			buy_item_list.select(_i)
		
		_i += 1
	updateBuyButton()

func _on_buy_item_list_item_selected(_index: int) -> void:
	selectedIndx = _index
	updateBuyButton()

func updateBuyButton():
	var _buyDisabled:bool = false
	if(selectedIndx < 0 || selectedIndx >= entries.size()):
		_buyDisabled = true
	buy_button.disabled = _buyDisabled
	var theChar:BaseCharacter = GM.pc
	var theCredits:int = theChar.getCredits() if theChar else 0
	have_credits_label.text = "You have "+str(theCredits)+" credit"+("s" if theCredits != 1 else "")

func _on_buy_button_pressed() -> void:
	if(selectedIndx < 0 || selectedIndx >= entries.size()):
		return
	var theEntryToBuy:VendomatEntry = entries[selectedIndx]
	
	doAction("buy", [selectedIndx, theEntryToBuy.itemID])
