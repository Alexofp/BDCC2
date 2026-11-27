extends RefCounted
class_name ItemBase

var id:String = ""
var uniqueID:int = 0

var invRef:WeakRef
var currentSlot:int = -1

var amount:int = 1

var staticBuffs:Array[Buff]
var buffsNeedUpdate:bool = true

const FLAG_AI_DO_ACTIONS:int = 1
var flags:int = 0

const CACHEDFLAG_NOGIFTING:int = 1
var cachedFlags:int = 0

var genericPart:GenericItemPart

const EDITOR_PART = GenericPart.EDITOR_PART
const EDITOR_INTERACT = GenericPart.EDITOR_INTERACT

signal onOptionChanged(_optionID:String, _newValue:Variant)

# Runs on the ref, can do all the expensive calculations here
func postRegistration():
	if(getItemValues().is_empty()):
		cachedFlags |= CACHEDFLAG_NOGIFTING

# Runs on the created instance, gets a ref as an argument
func postCreation(_ref:ItemBase):
	cachedFlags = _ref.cachedFlags

func _init():
	#super._init()
	pass

func initClothingPart():
	genericPart = GenericItemPart.new()
	genericPart.setItem(self)

func getName() -> String:
	return id+":"+str(uniqueID)

func getInventoryName() -> String:
	if(amount == 1):
		return getName()
	return str(amount)+"x "+getName()

func getDescription() -> String:
	return "Fill me!"

func getDescriptionFinal() -> String:
	var theBuffsDesc := getBuffsDescription()
	var theOptionsDesc := getInteractOptionsDescription()
	
	var result:String = getDescription()
	
	if(!theOptionsDesc.is_empty()):
		result = Util.join(theOptionsDesc, "\n")+"\n"+result
	if(!theBuffsDesc.is_empty()):
		result += "\n\n"+theBuffsDesc
	
	return result

func getBuffsDescription() -> String:
	return Util.join(Util.getBuffsTexts(getBuffs()), "\n")
	
func getInteractOptionsDescription() -> Array[String]:
	var result:Array[String] = []
	
	var theOptions:Dictionary = genericPart.getOptionsFinalWithValues() if genericPart else {}
	for optionID:String in theOptions:
		var theEntry:Dictionary = theOptions[optionID]
		if(!theEntry.has("value")):
			continue
		var theEditors:Array = theEntry["editors"] if theEntry.has("editors") else []
		if(!(theEditors.has(GenericPart.EDITOR_INTERACT))):
			continue
		var theName:String = theEntry["name"] if theEntry.has("name") else str(optionID)
		var theValue:Variant = theEntry["value"]
		if(theValue is int):
			result.append(theName+": "+str(theValue))
		elif(theValue is float):
			result.append(theName+": "+str(round(theValue*10.0)/10.0))
		elif(theValue is String):
			result.append(theName+": "+str(theValue))
		elif(theValue is Color):
			result.append(theName+": [outline_size=8][outline_color=#444444][color=#"+theValue.to_html(false)+"]■"+str(theValue.to_html())+"[/color][/outline_color][/outline_size]")
		elif(theValue is bool):
			result.append(theName+": "+("yes" if theValue else "no"))
	return result

func getOptions() -> Dictionary:
	return {
	}

func getSlotsToEquipTo() -> Array[int]:
	var theSlot:int = getSlot()
	if(theSlot >= 0):
		return [theSlot]
	return []

func getSlot() -> int:
	return -1

func isEquipable() -> bool:
	return getSlot() >= 0

func isEquipped() -> bool:
	return currentSlot >= 0

func isInInventory() -> bool:
	if(getInventory()):
		return true
	return false

func canBeEquippedToAnySlot() -> bool:
	if(isEquipped()):
		return false
	
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	if(!canBeEquippedOnto(theInv)):
		return false
	return true

func getInventory() -> Inventory:
	if(!invRef):
		return null
	return invRef.get_ref()

func setInventory(_inv:Inventory):
	if(_inv == null):
		invRef = null
		return
	invRef = weakref(_inv)

func getCharacter() -> BaseCharacter:
	var theInv:Inventory = getInventory()
	if(theInv == null):
		return null
	return theInv.getCharacter()

func getClothingSelectorPaths() -> Array:
	return []
#
#func getScenePathForItemID(_itemID:String) -> String:
	#for clothingSelectorA in GlobalRegistry.getClothingSelectors():
		#var clothingSelector:ClothingSceneSelector = clothingSelectorA
		#
		##if(clothingSelector.)
	#return ""

func getScenePathForCharacter(_slot:int, _theChar:BaseCharacter) -> String:
	if(!_theChar):
		return ""
	
	var theSelectors:Array[ClothingSceneSelector] = GlobalRegistry.getClothingSelectorsForItemID(id)
	for clothingSelector:ClothingSceneSelector in theSelectors:
		var theBodypartSlot:int = clothingSelector.bodypartSlot
		
		if(theBodypartSlot < 0):
			for bodypartID in clothingSelector.sceneByBodypartID:
				if(_theChar.hasBodypartID(bodypartID)):
					return clothingSelector.sceneByBodypartID[bodypartID]
		else:
			var theCurrentPart:BodypartBase = _theChar.getBodypart(theBodypartSlot)
			if(theCurrentPart && clothingSelector.sceneByBodypartID.has(theCurrentPart.id)):
				return clothingSelector.sceneByBodypartID[theCurrentPart.id]
		
	return ""

func getScenePath(_slot:int) -> String:
	return getScenePathForCharacter(_slot, getCharacter())

func shouldHobbleLegs() -> bool:
	return false

func getSexHideTags() -> Dictionary:
	return {}

func removeSelf() -> bool:
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	return theInv.removeItem(self)

## Returns true if fully removed.
func removeXOfSelf(_am:int) -> bool:
	setAmount(amount - _am)
	if(amount <= 0):
		return true
	return false

func removeOne() -> bool:
	return removeXOfSelf(1)

# New item isn't added to any inventory, do it yourself
func split(_takeAm:int) -> ItemBase:
	if(_takeAm <= 0 || !canCombine()):
		return null
	if(_takeAm > amount):
		_takeAm = amount
	var curNewAm:int = amount - _takeAm
	
	var theNewItem:ItemBase = GlobalRegistry.createItem(id)
	var theNewUniqueID:int = theNewItem.uniqueID
	theNewItem.loadData(saveData().duplicate(true))
	theNewItem.uniqueID = theNewUniqueID
	theNewItem.setAmount(_takeAm)
	setAmount(curNewAm)
	return theNewItem

func unequipSelf() -> bool:
	if(!isEquipable() || !isEquipped()):
		return false
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	return theInv.unequipSlot(currentSlot)

func equipSelf() -> bool:
	if(!isEquipable() || isEquipped()):
		return false
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	return getInventory().equipItemFreeSlot(self)

const ACTIONFLAG_ALLOW_WHEN_DEFEATED:int = 1
func itemAction(_name:String, _desc:String, _actionID:String, _args:Array = [], _aiScore:float = 0.0, _flags:int = 0) -> Array:
	return [true, _name, _desc, _actionID, _args, _aiScore, _flags]

func itemActionDisabled(_name:String, _desc:String) -> Array:
	return [false, _name, _desc]

func getActions() -> Array:
	return []




const A_NAME:int = 0 # string
const A_DESC:int = 1 # string
const A_ACTION:int = 2 # string
const A_ARGS:int = 3 # array
const A_DELAY:int = 4 # float
const A_DELAY_MESSAGE:int = 5 # string
const A_DELAY_GESTURE:int = 6 # string
const A_CAN_DO:int = 7 # bool
const A_DISABLED:int = 8 # bool

const A_AI_SCORE:int = 10 # float
const A_AI_DRESS_UP:int = 11 # bool

const A_SEX_IS_DISPLACE:int = 20 # bool
const A_SEX_DELAY:int = 21 # float
const A_SEX_MESSAGE:int = 22 # string
func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		
	]

func getItemActionsFinal(_context:ItemUseContext) -> Array[Dictionary]:
	var theActions:Array[Dictionary] = getItemActions(_context)
	if(isEquipable()):
		theActions.append_array([
			{
				A_CAN_DO: !isEquipped(),
				A_DISABLED: !canBeEquippedToAnySlot(), #"You already have something equipped in this slot"
				A_NAME: "Equip",
				A_DESC: "Put the item on",
				A_ACTION: "BASE_equip",
			},
			{
				A_CAN_DO: isEquipped(),
				A_NAME: "Unequip",
				A_DESC: "Take the item off",
				A_ACTION: "BASE_unequip",
			},
		])
	theActions.append({
			A_CAN_DO: canDropItem(),
			A_NAME: "Drop",
			A_DESC: "Drop the item!",
			A_ACTION: "BASE_drop",
		})
	return theActions

# new
func tryDoitemActionByIndex(_context:ItemUseContext, _actionIndex:int, _actionID:String = "") -> int:
	var theActions:Array[Dictionary] = getItemActionsFinal(_context)
	if(_actionIndex < 0 || _actionIndex >= theActions.size()):
		return ITEM_BAD_ACTION
	var theAction:Dictionary = theActions[_actionIndex]
	if(!_actionID.is_empty() && _actionID != theAction.get(A_ACTION, "")):
		return ITEM_BAD_ACTION
	return tryDoItemAction(_context, theAction)

func canSeeItemAction(_context:ItemUseContext, _action:Dictionary) -> bool:
	var _canDo:bool = _action.get(A_CAN_DO, true)
	return _canDo
	
func canDoItemActionReason(_context:ItemUseContext, _action:Dictionary) -> int:
	var _canDo:bool = _action.get(A_CAN_DO, true)
	var _isDisabled:bool = _action.get(A_DISABLED, false)
	
	if(!_canDo || _isDisabled):
		return ITEM_USE_IMPOSSIBLE
	return ITEM_USE_OK

func tryDoItemAction(_context:ItemUseContext, _action:Dictionary) -> int:
	var _canStatus:int = canDoItemActionReason(_context, _action)
	if(_canStatus != ITEM_USE_OK):
		return _canStatus

	# Check for the delayed stuff here. Play gesture, etc
	var theDelay:float = _action.get(A_DELAY, 0.0)
	if(theDelay > 0.0):
		var thePawn:CharacterPawn = getPawn()
		if(!thePawn):
			return ITEM_USE_IMPOSSIBLE
		if(thePawn.isDoingSomething() || thePawn.isDoingSex()):
			return ITEM_USE_BUSY
		if(!startDelayedDoAction(null, _action.get(A_DELAY_MESSAGE, ""), theDelay, _action.get(A_ACTION, ""), [_action, _context.toNetwork()])):
			return ITEM_USE_IMPOSSIBLE
		var theGesture:String = _action.get(A_DELAY_GESTURE, "")
		if(!theGesture.is_empty()):
			playGesture(theGesture)
		return ITEM_USE_OK
	
	return doItemActionFinal(_context, _action.get(A_ACTION, ""), _action)
	
func doItemActionFinal(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	if(_id == "BASE_equip"):
		equipSelf()
		return ITEM_USE_OK
	elif(_id == "BASE_unequip"):
		unequipSelf()
		return ITEM_USE_OK
	elif(_id == "BASE_drop"):
		if(!getInventory()):
			removeSelf()
			return ITEM_USE_IMPOSSIBLE
		var theChar := getInventory().getChar()
		removeSelf()
		if(theChar):
			var theCharID:String = theChar.getID()
			var thePawn:CharacterPawn = GM.pawnRegistry.getPawn(theCharID)
			if(thePawn):
				GM.inventoryRegistry.spawnItem(thePawn.global_position, self)
		return ITEM_USE_OK

	return doItemAction(_context, _id, _action)
	
func doItemAction(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	return ITEM_USE_UNHANDLED

const ITEM_USE_OK:int = 0
const ITEM_USE_FAILED:int = 1
const ITEM_USE_IMPOSSIBLE:int = 2
const ITEM_USE_UNHANDLED:int = 3
const ITEM_USE_CANT_WHILE_DEFEATED:int = 4
const ITEM_BAD_ACTION:int = 5
const ITEM_USE_BUSY:int = 6

func getItemActionAIScore(_context:ItemUseContext, _actionID:String, _actionScore:float, _action:Dictionary) -> float:
	return _actionScore




func getActionAIScore(_user:CharacterPawn, _target:Node, _id:String, _args:Array, _actionScore:float) -> float:
	return _actionScore

func canDoItemActionOrGetReason(_user:CharacterPawn, _target:Node, _action:Array) -> String:
	if(!_action[0]):
		return _action[2]
	var theFlags:int = _action[6] if _action.size() > 6 else 0
	if(_user && !(theFlags & ACTIONFLAG_ALLOW_WHEN_DEFEATED) && (_user.isDefeated() || _user.isCollapsed())):
		return "Can't do this while defeated."
	
	return ""

func canDoItemAction(_user:CharacterPawn, _target:Node, _action:Array) -> bool:
	if(!_action[0]):
		return false
	return canDoItemActionOrGetReason(_user, _target, _action).is_empty()

#Runs on server
func tryDoActionSelf(_id:String, _args:Array):
	doActionFinal(_id, _args)

#Runs on server
func doAction(_id:String, _args:Array):
	pass

func canDropItem() -> bool:
	if(isEquipped()):
		return false
	return true

# Does some extra checks
func doActionByActionIDAndArgs(_user:CharacterPawn, _target:Node, _id:String, _args:Array) -> bool:
	var theEntry:Array = findActionEntryByActionIDAndArgs(_id, _args)
	if(theEntry.is_empty()):
		return false
	if(!canDoItemAction(_user, _target, theEntry)):
		return false
	tryDoActionSelf(theEntry[3], theEntry[4])
	return true

func doActionByActionIDAndArgsOnSelf(_id:String, _args:Array) -> bool:
	var thePawn:CharacterPawn = getPawn()
	if(!thePawn):
		return false
	return doActionByActionIDAndArgs(thePawn, thePawn, _id, _args)

func findActionEntryByActionIDAndArgs(_id:String, _args:Array) -> Array:
	var theActions :Array = getActionsFinal()
	for theEntry:Array in theActions:
		if(theEntry[3] == _id && theEntry[4] == _args):
			return theEntry
	return []

func getActionsFinal() -> Array:
	var theActions:Array = []
	
	if(isEquipable()):
		if(!isEquipped()):
			if(canBeEquippedToAnySlot()):
				theActions.append(itemAction("Equip", "Put the item on", "equip"))
			else:
				theActions.append(itemActionDisabled("Equip", "You already have something equipped in this slot"))
		else:
			theActions.append(itemAction("Unequip", "Take the item off", "unequip"))
			
	
	if(canDropItem()):
		theActions.append(itemAction("Drop", "Drop the item!", "drop"))
	
	theActions.append_array(getActions())
	
	return theActions

#Runs on server
func doActionFinal(_id:String, _args:Array):
	if(_id == "equip"):
		equipSelf()
	elif(_id == "unequip"):
		unequipSelf()
	elif(_id == "drop"):
		if(!getInventory()):
			removeSelf()
			return
		var theChar := getInventory().getChar()
		removeSelf()
		if(theChar):
			var theCharID:String = theChar.getID()
			var thePawn:CharacterPawn = GM.pawnRegistry.getPawn(theCharID)
			if(thePawn):
				GM.inventoryRegistry.spawnItem(thePawn.global_position, self)
	else:
		doAction(_id, _args)

func getDisplaceItemActionsForSex(_context:ItemUseContext) -> Array[Dictionary]:
	var theActions:Array[Dictionary] = getItemActionsFinal(_context)
	var result:Array[Dictionary]
	for theAction:Dictionary in theActions:
		if(canDoItemActionReason(_context, theAction) != ITEM_USE_OK):
			continue
		if(theAction.get(A_SEX_IS_DISPLACE, false)):
			result.append(theAction)
	return result
	
func getDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	return []

func getUnDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	return []

# Used in sex engine
func doDisplaceAction(_id:String, _args:Array, _context:Dictionary):
	doActionFinal(_id, _args)

func canUnequipInSex(_context:Dictionary) -> bool:
	if(!isEquipable()):
		return false
	if(isBondageGear()):
		return false
	var theEquipSlots := getSlotsToEquipTo()
	for theSlot in theEquipSlots:
		if(theSlot in [InventorySlot.Bottom, InventorySlot.Top, InventorySlot.UnderwearBottom, InventorySlot.UnderwearTop, InventorySlot.Suit]):
			return true
	return false

func shouldAutoEquipAfterSex() -> bool:
	return true

func resetEquippedState():
	pass

func onAutoEquipAfterSex():
	resetEquippedState()

func isBondageGear() -> bool:
	return false

func isStrapon() -> bool:
	return false

const EQUIP_OK = 0
const EQUIP_SLOT_OCCUPIED = 1
const EQUIP_MISSING_BODYPART = 2 #Trying to equip a chastity cage onto a character with no penis or something
const EQUIP_UNABLE_TO = 3 # Generic 'can't equip this item' error

func canBeEquippedOntoReason(theInv:Inventory) -> int:
	if(!isEquipable() || !theInv):
		return EQUIP_UNABLE_TO
	var theSlots := getSlotsToEquipTo()
	var hasFreeSlotToUse:bool = false
	var _hasMissingSlots:bool = false
	for invSlot in theSlots:
		if(theInv.unableToUseSlot(invSlot)):
			_hasMissingSlots = true
			continue
		if(theInv.hasSlotEquipped(invSlot)):
			continue
		hasFreeSlotToUse = true
		break
	if(hasFreeSlotToUse):
		return EQUIP_OK
	if(_hasMissingSlots):
		return EQUIP_MISSING_BODYPART
	return EQUIP_SLOT_OCCUPIED

func getCanBeEquippedOntoReasonText(_reason:int) -> String:
	if(_reason == EQUIP_OK):
		return ""
	if(_reason == EQUIP_MISSING_BODYPART):
		return "Unable to equip because of a missing required bodypart"
	if(_reason == EQUIP_SLOT_OCCUPIED):
		return "Unable to equip because the slot is already occupied"
	if(_reason == EQUIP_UNABLE_TO):
		return "Unable to equip this item"
	
	return "Unable to equip for an unknown reason"

func canBeEquippedOnto(_theInv:Inventory) -> bool:
	return canBeEquippedOntoReason(_theInv) == EQUIP_OK

func getCoveredZones() -> Dictionary[int, bool]:
	return {}

func isZoneCovered(_zone:int) -> bool:
	var theZones := getCoveredZones()
	if(theZones.has(_zone)):
		return theZones[_zone]
	return false

func getZoneLayer() -> float:
	var theSlot := getSlot()
	if(theSlot >= 0):
		return ZoneLayer.getDefaultFromInvSlot(theSlot)
	
	var theSlots := getSlotsToEquipTo()
	if(theSlots.is_empty()):
		return -1.0
	return ZoneLayer.getDefaultFromInvSlot(theSlots[0])

func getLeashTargets() -> Array[String]:
	return []

func getLeashTargetName(_id:String) -> String:
	return _id

func prepareBuffs() -> Array[Buff]:
	return []

func getBuffs() -> Array[Buff]:
	if(buffsNeedUpdate):
		buffsNeedUpdate = false
		staticBuffs = prepareBuffs()
	return staticBuffs

func markBuffsNeedUpdate():
	buffsNeedUpdate = true

func getPawn() -> CharacterPawn:
	var theChar := getCharacter()
	if(!theChar):
		return null
	var thePawn := theChar.getPawn()
	if(!thePawn):
		return null
	return thePawn

# No checks, just starts it
func startDelayedDoAction(_target:Node, _text:String, _timer:float, _id:String, _args:Array) -> bool:
	var thePawn := getPawn()
	if(!thePawn):
		return false
	var newEntry := ActionSystemEntry.new()
	
	var mainTarget := ActionSystemTarget.new()
	mainTarget.node = _target if _target else thePawn
	newEntry.target = mainTarget
	
	#newEntry.actionText = _text
	newEntry.user = thePawn
	newEntry.action = GlobalRegistry.getPawnAction("ItemActionDelayed")# self
	newEntry.timeFull = _timer
	newEntry.args = [uniqueID, _id, _args]
	
	#for extra in _extras:
	#	newEntry.addExtraTarget(extra)
	
	newEntry.setActionText(_text)
	return GM.actionSystem.startAction(newEntry)

func playGesture(_gesture:String):
	var thePawn := getPawn()
	if(!thePawn):
		return
	thePawn.playGesture(_gesture)

## Plays a gesture, makes sure we aren't doing something already.
func startDelayedDoActionGesture(_anim:String, _time:float, _actionID:String, _args:Array, _text:String) -> bool:
	var thePawn := getPawn()
	if(thePawn):
		if(thePawn.isDoingSomething() || thePawn.isDoingSex()):
			return false
	if(startDelayedDoAction(null, _text, _time, _actionID, _args)):
		playGesture(_anim)
		return true
	return false

func getBuyPrice() -> int:
	return 1

func getSellPrice() -> int:
	return floori(float(getBuyPrice())*0.5)

# All of these used for the GiveGift social interaction
func getItemValues() -> Array[ItemValue]:
	return []

# If gift is meh = 30% effect
# If gift is good = 100% effect
# If gift is great = 200% effect
func getGiftRelationshipChanges(_ctx:ItemValueContext) -> Dictionary[int, float]:
	return {
		RSValue.Affection: 1.0,
	}

# 0.9 = 10% value lost for each item that the target already has
# 1.0 = no value is lost
func getGiftAlreadyHasThisItemValueDebuff() -> float:
	return 0.9

func getGiftCooldownID() -> String:
	return id

const GIFT_COOLDOWN_TIME:float = 600.0 # Takes 10 minutes for one 'stack' of gift cooldown to go away
func getGiftCooldownAmount() -> float:
	return GIFT_COOLDOWN_TIME

# 0.8 = each stack of cooldown will multiply the item value by 80%
# Keep in mind that you also get 20% value reduction just for each gift
func getGiftCooldownEffect() -> float:
	return 0.8

func getGiftCooldownIDFinal() -> String:
	return "itemGiftCD_"+id

# <= 0.0 = bad
# 0.0 - 0.45 = okay (meh)
# 0.45 - 1.0 = good!
# >= 1.0 = great!
func calculateItemValue(_ctx:ItemValueContext) -> float:
	var theValue:float = 0.0
	var theValues:Array[ItemValue] = getItemValues()
	for theItemValue:ItemValue in theValues:
		theValue += theItemValue.calcValueFor(_ctx)
	for theItemValue:ItemValue in theValues:
		theValue = theItemValue.calcValueForFinal(theValue, _ctx)
	
	return theValue

func canGiftItemAtAll() -> bool:
	if(cachedFlags & CACHEDFLAG_NOGIFTING):
		return false
	return canDropItem()

# GiveGift stuff end

func recolorForCharacterType(_type:CharacterTypeBase):
	pass

func getItemAmount() -> int:
	return amount

func setAmount(_am:int):
	if(amount == _am):
		return
	if(_am != 1 && !canCombine()):
		Log.error("TRYING TO setAmount() ON AN ITEM THAT CAN'T BE COMBINED. ID="+id)
		return
	amount = _am
	if(amount <= 0):
		removeSelf()
		return
	internal_updateAmount()

func internal_updateAmount():
	if(Network.isServer()):
		var theInv:Inventory = getInventory()
		if(theInv):
			theInv.updateAmount(self)

func canCombine() -> bool:
	return false

# _otherItem is guranteed to have the same ID as us
func tryCombine(_otherItem:ItemBase) -> bool:
	if(!canCombine()):
		return false
	setAmount(amount + _otherItem.amount)
	return true

func updateOptionValue(_var:String, _syncMultiplayer:bool = true):
	if(genericPart):
		genericPart.updateOptionValue(_var)
	#Log.error("updateOptionValue() called for an item with no generic part! Var="+_var)
	# DO THE SYNC HERE
	onOptionChanged.emit(_var, get(_var))

func setOptionValue(_var:String, _val:Variant, _syncMultiplayer:bool = true):
	set(_var, _val)
	updateOptionValue(_var, _syncMultiplayer)

func updateAllDollParts(_syncMultiplayer:bool = false):
	for theOptionID:String in getOptions():
		updateOptionValue(theOptionID, _syncMultiplayer)

## Only should be called by the server. Sends an event that will happen on every client.
func sendGlobalEvent(_eventID:int, _args:Array = [], _sendLocally:bool = true, _sendIfNoInv:bool = true):
	if(!Network.isServer()):
		return
	
	var theInv:Inventory = getInventory()
	if(theInv):
		theInv.sendGlobalEvent(self, _eventID, _args)
	elif(!_sendIfNoInv):
		return
	
	if(_sendLocally):
		onGlobalEvent(_eventID, _args)

func onGlobalEvent(_eventID:int, _args:Array):
	pass

func getStealChance() -> float:
	return 0.0

func getSearchTakeChance() -> float:
	return 0.0

func getLootChance(_lootType:int) -> float:
	if(_lootType == CharacterPawn.LOOTING_STEAL):
		return getStealChance()
	if(_lootType == CharacterPawn.LOOTING_SEARCH):
		return getSearchTakeChance()
	return 0.0

func shouldAIDoActions() -> bool:
	return flags & FLAG_AI_DO_ACTIONS

func saveNetworkData() -> Bins:
	#var data := super.saveNetworkData()
	#data.saveContinue([
	#	Bins.I32, uniqueID,
	#])
	#return data.endSave()
	return Bins.saveStartEnd([
		Bins.Var, saveData(),
	])

func loadNetworkData(_data:Bins):
	_data.loadStart()
	var theData = _data.readVar()
	if(theData is Dictionary):
		loadData(theData)
	_data.endLoad()
	#super.loadNetworkData(_data)
	#_data.loadStart()
	#uniqueID = _data.readI32()
	#_data.endLoad()

func saveData() -> Dictionary:
	#var _data:Dictionary = super.saveData()
	#_data["uniqueID"] = uniqueID
	
	var theData:Dictionary = {
		uid = uniqueID,
	}
	if(canCombine()):
		theData["a"] = amount
	
	return theData

func loadData(_data:Dictionary):
	#super.loadData(_data)
	uniqueID = SAVE.loadInt(_data, "uid", -1)
	if(uniqueID < 0):
		uniqueID = SAVE.loadInt(_data, "uniqueID", -1) # compatability with old saves
	if(canCombine()):
		amount = SAVE.loadInt(_data, "a", 1)
