extends RefCounted
class_name Inventory

var charRef:WeakRef

var uniqueID:int = -1

var equipped:Dictionary[int, ItemBase] = {}
var items:Array[ItemBase] = []

var aiCheckedItems:Array[ItemBase] # A cached list of items that the ai might try to use

var noSync:bool = false

signal onEquippedItemChange(slot:int, newItem:ItemBase)
signal onEquippedItemOptionChange(optionID:String, value:Variant, part:ItemBase, slot:int)
signal onChange(_change:InventoryChange)

func register():
	if(!GM.inventoryRegistry || noSync):
		return
	GM.inventoryRegistry.registerInventory(self)

func unregister():
	if(!GM.inventoryRegistry || noSync):
		return
	GM.inventoryRegistry.unregisterInventory(self)

func addToCacheLists(_item:ItemBase):
	if(_item.shouldAIDoActions()):
		aiCheckedItems.append(_item)

func removeFromCacheLists(_item:ItemBase):
	aiCheckedItems.erase(_item)

func getEquippedItems() -> Dictionary[int, ItemBase]:
	return equipped

func getItems() -> Array[ItemBase]:
	return items

func getBDSMGearToEquipToOthers() -> Array[ItemBase]:
	var result:Array[ItemBase] = []
	for theItem in items:
		if(!theItem.isEquipable() || !theItem.isBondageGear()):
			continue
		result.append(theItem)
	return result

func getStraponsToEquipToOthers() -> Array[ItemBase]:
	var result:Array[ItemBase] = []
	for theItem in items:
		if(!theItem.isEquipable() || !theItem.isStrapon()):
			continue
		result.append(theItem)
	return result

func hasSlotEquipped(_slot:int) -> bool:
	if(!equipped.has(_slot)):
		return false
	return true

func hasItemEquipped(theItem:ItemBase) -> bool:
	if(theItem.getInventory() != self):
		return false
	if(theItem.currentSlot >= 0):
		var theExistingItem := getEquippedItem(theItem.currentSlot)
		if(theExistingItem == theItem):
			return true
	return false

func hasItem(theItem:ItemBase) -> bool:
	return hasItemEquipped(theItem) || hasItemStored(theItem)

func hasItemStored(theItem:ItemBase) -> bool:
	if(theItem.getInventory() != self):
		return false
	return items.has(theItem)

func findItemByUniqueID(_uid:int) -> ItemBase:
	for slot in equipped:
		if(equipped[slot].uniqueID == _uid):
			return equipped[slot]
	for theItem in items:
		if(theItem.uniqueID == _uid):
			return theItem
	return null

func findItemByUniqueIDOnlyEquipped(_uid:int) -> ItemBase:
	for slot in equipped:
		if(equipped[slot].uniqueID == _uid):
			return equipped[slot]
	return null

func findItemByUniqueIDOnlyStored(_uid:int) -> ItemBase:
	for theItem in items:
		if(theItem.uniqueID == _uid):
			return theItem
	return null

func removeItem(theItem:ItemBase) -> bool:
	assert(theItem.getInventory() == self, "BAD ITEM OR INVENTORY")
	if(theItem.currentSlot >= 0):
		var theExistingItem := getEquippedItem(theItem.currentSlot)
		if(theExistingItem == theItem):
			clearSlot(theItem.currentSlot)
			return true
		else:
			assert(false, "SOMETHING WENT WRONG!")
	
	if(!items.has(theItem)):
		return false
	
	theItem.setInventory(null)
	theItem.currentSlot = -1
	items.erase(theItem)
	removeFromCacheLists(theItem)
	onChange.emit(InventoryChange.makeItemRemoved(self, theItem))
	return true

func addItem(_item:ItemBase):
	if(_item.canCombine()):
		for theExistingItem:ItemBase in items:
			if(theExistingItem.id == _item.id && theExistingItem.tryCombine(_item)):
				return
	internal_addItem(_item)
	onChange.emit(InventoryChange.makeItemAdded(self, _item))

func updateAmount(_item:ItemBase):
	onChange.emit(InventoryChange.makeUpdateAmount(self, _item, _item.amount))

func internal_addItem(_item:ItemBase) -> bool:
	if(!_item):
		return false
	assert(!_item.getInventory(), "Item already has an inventory attached to it!")
	items.append(_item)
	addToCacheLists(_item)
	_item.currentSlot = -1
	_item.setInventory(self)
	return true

func clear():
	for _slot:int in equipped.keys():
		clearSlot(_slot)

func clearSlot(_slot:int) -> ItemBase:
	if(!equipped.has(_slot)):
		return null
	var theItem:ItemBase = equipped[_slot]
	theItem.setInventory(null)
	theItem.onOptionChanged.disconnect(onItemOptionChangeCallback.bind(theItem, _slot))
	theItem.currentSlot = -1
	equipped.erase(_slot)
	removeFromCacheLists(theItem)
	onEquippedItemChange.emit(_slot, null)
	onChange.emit(InventoryChange.makeUnequipped(self, _slot))
	return theItem

func equipItemFreeSlot(_item:ItemBase) -> bool:
	var thePossibleSlots := _item.getSlotsToEquipTo()
	for theSlot in thePossibleSlots:
		if(equipItem(_item, theSlot)):
			return true
	return false

func equipItem(_item:ItemBase, _slot:int) -> bool:
	if(hasSlotEquipped(_slot)):
		return false
	if(!_item.canBeEquippedOnto(self)):
		return false
	_item.removeSelf()
	setEquippedItem(_slot, _item)
	return true

func unequipSlot(_slot:int) -> bool:
	if(!hasSlotEquipped(_slot)):
		return false
	var theItem:ItemBase = getEquippedItem(_slot)
	theItem.removeSelf()
	if(!theItem.isTemporary()): # Temporary items get deleted instead of getting added back to the inventory
		addItem(theItem)
	return true

## Doesn't do any checks, forces the item to be equipped. Deletes the existing item in this slot.
func setEquippedItem(_slot:int, _item:ItemBase):
	if(equipped.has(_slot)):
		clearSlot(_slot)
	if(!_item):
		return
	if(_item.invRef):
		assert(false, "Item already has an inventory attached to it!")
		return
	equipped[_slot] = _item
	addToCacheLists(_item)
	_item.setInventory(self)
	_item.currentSlot = _slot
	_item.onOptionChanged.connect(onItemOptionChangeCallback.bind(_item, _slot))
	onEquippedItemChange.emit(_slot, _item)
	onChange.emit(InventoryChange.makeEquipped(self, _slot, _item))

func onItemOptionChangeCallback(optionID:String, value, _part:ItemBase, slot:int):
	onEquippedItemOptionChange.emit(optionID, value, _part, slot)
	onChange.emit(InventoryChange.makeOptionChanged(self, optionID, value, _part, slot))

func sendGlobalEvent(_item:ItemBase, _eventID:int, _args:Array):
	onChange.emit(InventoryChange.makeGlobalEvent(self, _item, _eventID, _args))

#func canEquipReason(_slot:int, _item:ItemBase) -> Array:
	#if(hasSlotEquipped(_slot)):
		#return [false, "This slot already has something in it"]
	#if(_item == null):
		#return [false, "Unable to equip non-existant item"]
	#if(!(_slot in _item.getSlotsToEquipTo())):
		#return [false, "This item can not be equipped into this slot"]
	#return [true, ""]

func setCharacter(_character:BaseCharacter):
	if(_character == null):
		charRef = null
		return
	charRef = weakref(_character)

func getChar() -> BaseCharacter:
	if(charRef == null):
		return null
	return charRef.get_ref()

func getCharacter() -> BaseCharacter:
	if(charRef == null):
		return null
	return charRef.get_ref()

func getEquippedItem(_slot:int) -> ItemBase:
	if(!equipped.has(_slot)):
		return null
	return equipped[_slot]

func getEquippedItemGenericPart(_slot:int) -> GenericPart:
	if(!equipped.has(_slot)):
		return null
	return equipped[_slot].getGenericItemPart()

func shouldHobbleLegs() -> bool:
	for slot in equipped:
		var theItem:ItemBase = equipped[slot]
		if(theItem.shouldHobbleLegs()):
			return true
	return false

func getPickupName() -> String:
	var result:Array[String] = []
	for theItem in items:
		result.append(theItem.getInventoryName())
	return Util.join(result, ", ")

# Unable to equip items into this slot
func unableToUseSlot(_invSlot:int) -> bool:
	var theChar := getChar()
	if(!theChar):
		return false
	
	if(_invSlot == InventorySlot.Penis && !theChar.hasPenis()):
		return true
	if(_invSlot == InventorySlot.Vagina && !theChar.hasVagina()):
		return true
	if(_invSlot == InventorySlot.Holding && (theChar.buffsHolder.hasBlockedHands() || theChar.buffsHolder.hasBoundArms())):
		return true
	
	return false

var temp_toUnequip:Array[int]
func unequipItemsUnableToHaveEquipped():
	for theSlot:int in equipped:
		if(unableToUseSlot(theSlot)):
			temp_toUnequip.append(theSlot)
	for theSlot:int in temp_toUnequip:
		unequipSlot(theSlot)
	temp_toUnequip.clear()

func getCoveredZones() -> Dictionary[int, bool]:
	var result:Dictionary[int, bool] = {}
	for slot in equipped:
		var theItem := equipped[slot]
		var theZones := theItem.getCoveredZones()
		for theZone in theZones:
			if(theZones[theZone]):
				result[theZone] = true
	return result

func isZoneCovered(_zone:int) -> bool:
	for slot in equipped:
		var theItem := equipped[slot]
		if(theItem.isZoneCovered(_zone)):
			return true
	return false

func getEquippedSlotsSortedByLayerTopFirst() -> Array[int]:
	var theSlots := equipped.keys()
	theSlots.sort_custom(func(a:int, b:int):
		return equipped[a].getZoneLayer() > equipped[b].getZoneLayer())
	return theSlots

func getEquippedSlotsSortedByLayerLowestFirst() -> Array[int]:
	var theSlots := equipped.keys()
	theSlots.sort_custom(func(a:int, b:int):
		return equipped[a].getZoneLayer() < equipped[b].getZoneLayer())
	return theSlots

func getInvSlotsThatCover(_zone:int) -> Array[int]:
	var result:Array[int] = []
	for invSlot in equipped:
		var theItem:ItemBase = equipped[invSlot]
		if(theItem.isZoneCovered(_zone)):
			result.append(invSlot)
	return result

func getFirstItemThatCovers(_zone:int) -> ItemBase:
	var theSlots := getInvSlotsThatCover(_zone)
	if(theSlots.is_empty()):
		return null
	var maxLayer:float = -9999.9
	var maxLayerItem:ItemBase = null
	for theSlot in theSlots:
		var theItem:ItemBase = equipped[theSlot]
		var theLayer:float = theItem.getZoneLayer()
		if(theLayer > maxLayer):
			maxLayer = theLayer
			maxLayerItem = theItem
	return maxLayerItem

func isItemCoveredUpByOtherItems(theItem:ItemBase) -> bool:
	return !getUncoveredItems().has(theItem)

func getUncoveredItems() -> Array[ItemBase]:
	var result:Array[ItemBase] = []
	
	var theSlots := getEquippedSlotsSortedByLayerTopFirst()
	var coveredZones:Dictionary[int, bool] = {}
	
	for invSlot in theSlots:
		var theItem:ItemBase = equipped[invSlot]
		var theItemZones:=theItem.getCoveredZones()
		
		var isThisItemCovered:bool = false
		for theZone in theItemZones:
			if(theItemZones[theZone] && coveredZones.has(theZone) && coveredZones[theZone]):
				isThisItemCovered = true
				break
		
		if(!isThisItemCovered):
			result.append(theItem)
		
		for theZone in theItemZones:
			if(theItemZones[theZone]):
				coveredZones[theZone] = true
	
	return result

func isWearingStrapon() -> bool:
	var theItem := getEquippedItem(InventorySlot.UnderwearBottom)
	if(!theItem):
		return false
	return theItem.isStrapon()

func getAmountOfSameIshItems(_item:ItemBase, _includeEquipped:bool = true, _includeStored:bool = true) -> int:
	# make this smarter? Uniforms with different colors should be treated as different items?
	return getAmountOfItemID(_item.id, _includeEquipped, _includeStored)

func getAmountOfItemID(_itemID:String, _includeEquipped:bool = true, _includeStored:bool = true) -> int:
	var result:int = 0
	
	if(_includeEquipped):
		for invSlot in equipped:
			var theItem:ItemBase = equipped[invSlot]
			if(theItem.id == _itemID):
				result += theItem.getItemAmount()
	if(_includeStored):
		for theItem:ItemBase in items:
			if(theItem.id == _itemID):
				result += theItem.getItemAmount()
	
	return result

func getAmountOf(_itemID:String, _stopOnFirst:bool = false) -> int:
	var result:int = 0
	for theItem:ItemBase in items:
		if(theItem.id == _itemID):
			result += theItem.amount
			if(_stopOnFirst): # Optimization for items that always stack
				return result
	return result

func findFirstOf(_itemID:String) -> ItemBase:
	for theItem:ItemBase in items:
		if(theItem.id == _itemID):
			return theItem
	return null

func getCredits() -> int:
	return getAmountOf(ItemID.Credit, true)

func addCredits(_am:int):
	if(_am == 0):
		return
	if(_am < 0):
		removeCredits(-_am)
		return
	var theCreditsItem:ItemBase = findFirstOf(ItemID.Credit)
	if(theCreditsItem):
		theCreditsItem.setAmount(theCreditsItem.amount + _am)
	else:
		var newCreditItem:ItemBase = GlobalRegistry.createItem(ItemID.Credit)
		newCreditItem.setAmount(_am)
		addItem(newCreditItem)

func removeCredits(_am:int):
	if(_am == 0):
		return
	if(_am < 0):
		addCredits(-_am)
		return
	var theCreditsItem:ItemBase = findFirstOf(ItemID.Credit)
	if(!theCreditsItem):
		return
	theCreditsItem.setAmount(theCreditsItem.amount - _am)

func findOrAddStolenItemsBagFor(_otherCharID:String) -> ItemBase:
	for theItem:ItemBase in items:
		if(theItem.id != ItemID.BagOfStolenItems):
			continue
		if(theItem.ownerID == _otherCharID):
			return theItem
	
	var newBag:ItemBase = GlobalRegistry.createItem(ItemID.BagOfStolenItems)
	newBag.ownerID = _otherCharID
	newBag.stolenAt = GM.main.timeManager.getTimeFull()
	addItem(newBag)
	return newBag

func findStolenItemBagsOf(_otherCharID:String) -> Array[ItemBase]:
	var result:Array[ItemBase]
	for theItem:ItemBase in items:
		if(theItem.id != ItemID.BagOfStolenItems):
			continue
		if(theItem.ownerID == _otherCharID):
			result.append(theItem)
	return result

func findStoredItemsForSlot(_invSlot:int) -> Array[ItemBase]:
	var result:Array[ItemBase]
	for theItem:ItemBase in items:
		if(theItem.getSlot() != _invSlot):
			continue
		result.append(theItem)
	return result

func setHeldItem(_item:ItemBase):
	if(hasSlotEquipped(InventorySlot.Holding)):
		unequipSlot(InventorySlot.Holding)
		return
	_item.removeSelf()
	setEquippedItem(InventorySlot.Holding, _item)

# Checks if our hands are bound.
func trySetHeldItem(_item:ItemBase) -> bool:
	if(unableToUseSlot(InventorySlot.Holding)):
		return false
	setHeldItem(_item)
	return true

func getHeldItem() -> ItemBase:
	return getEquippedItem(InventorySlot.Holding)

func saveNetworkData() -> Bins:
	var ar:Array = [
		Bins.I32, uniqueID,
		Bins.I32, equipped.size(),
		Bins.I32, items.size(),
	]
	
	for invSlot in equipped:
		var theItem:ItemBase = equipped[invSlot]
		ar.append_array([Bins.I8, invSlot])
		ar.append_array([Bins.StrShort, theItem.id])
		ar.append_array([Bins.I32, theItem.uniqueID])
		ar.append_array([Bins.BINS, theItem.saveNetworkData()])
	
	for theItem:ItemBase in items:
		ar.append_array([Bins.StrShort, theItem.id])
		ar.append_array([Bins.I32, theItem.uniqueID])
		ar.append_array([Bins.BINS, theItem.saveNetworkData()])
	
	return Bins.saveStartEnd(ar)

func loadNetworkData(_data:Bins):
	_data.loadStart()
	for invSlot in equipped.keys():
		clearSlot(invSlot)
	equipped.clear()
	
	if(!noSync):
		if(uniqueID >= 0):
			unregister()
		uniqueID = -1
		GM.inventoryRegistry.registerNetworkInventory(self, _data.readI32())
	else:
		_data.readI32()
	
	var equipAm:int = _data.readI32()
	var storedAm:int = _data.readI32()
	
	for _i in equipAm:
		var invSlot:int = _data.readI8()
		var itemID:String = _data.readStrShort()
		var uid:int = _data.readI32()
		var itemData:Bins = _data.readBins()
		
		var theItem:ItemBase = GlobalRegistry.createItem(itemID, false)
		if(!theItem):
			continue
		theItem.currentSlot = invSlot
		theItem.uniqueID = uid
		theItem.loadNetworkData(itemData)
		setEquippedItem(invSlot, theItem)
	
	for theItem:ItemBase in items.duplicate():
		removeItem(theItem)
	items.clear()
	for _i in storedAm:
		var itemID:String = _data.readStrShort()
		var uid:int = _data.readI32()
		var itemData:Bins = _data.readBins()
		var theItem:ItemBase = GlobalRegistry.createItem(itemID, false)
		if(!theItem):
			continue
		#theItem.currentSlot = invSlot
		theItem.uniqueID = uid
		theItem.loadNetworkData(itemData)
		addItem(theItem)
	
	_data.endLoad()

func saveData() -> Dictionary:
	var equippedData:Dictionary = {}
	for invSlot in equipped:
		var theItem:ItemBase = equipped[invSlot]
		equippedData[invSlot] = {
			id = theItem.id,
			uid = theItem.uniqueID,
			data = theItem.saveData(),
		}
	var theItemData:Array[Dictionary]
	for theItem:ItemBase in items:
		theItemData.append({
			id = theItem.id,
			uid = theItem.uniqueID,
			data = theItem.saveData(),
		})
	
	return {
		uniqueID = uniqueID,
		equipped = equippedData,
		items = theItemData,
	}

func loadData(_data:Dictionary):
	if(!noSync):
		if(uniqueID >= 0):
			unregister()
		uniqueID = -1
		GM.inventoryRegistry.registerNetworkInventory(self, SAVE.loadVar(_data, "uniqueID", -1))
	
	for invSlot in equipped.keys():
		clearSlot(invSlot)
	equipped.clear()
	
	var equippedData:Dictionary = SAVE.loadVar(_data, "equipped", {})
	for invSlot in equippedData:
		var itemData:Dictionary = equippedData[invSlot]
		var itemID:String = SAVE.loadVar(itemData, "id", "")
		var uid:int = SAVE.loadVar(itemData, "uid", 0)
		var theItem:ItemBase = GlobalRegistry.createItem(itemID, false)
		if(!theItem):
			continue
		theItem.currentSlot = invSlot
		theItem.uniqueID = uid
		theItem.loadData(SAVE.loadDict(itemData, "data"))
		setEquippedItem(invSlot, theItem)
	
	for theItem:ItemBase in items.duplicate():
		removeItem(theItem)
	items.clear()
	var theItemsData:Array[Dictionary] = SAVE.loadArrayOfDicts(_data, "items")
	for theItemData:Dictionary in theItemsData:
		var itemID:String = SAVE.loadVar(theItemData, "id", "")
		var uid:int = SAVE.loadVar(theItemData, "uid", 0)
		var theItem:ItemBase = GlobalRegistry.createItem(itemID, false)
		if(!theItem):
			continue
		#theItem.currentSlot = invSlot
		theItem.uniqueID = uid
		theItem.loadData(SAVE.loadDict(theItemData, "data"))
		addItem(theItem)
