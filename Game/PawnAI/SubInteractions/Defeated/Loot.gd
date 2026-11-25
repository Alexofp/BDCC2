extends InteractionBase

# Events: noLoot, looted

var lootEntries:Array = []

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["loot"] = lootEntries
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	lootEntries = SAVE.loadArray(_data, "loot")

func _init() -> void:
	id = "Loot"
	#socialActionName = "Lock up"
	#socialDefaultScore = 1.0
	#socialActionCategory = CATEGORY_FRIENDLY
	
	#registerForInteractionType = [InteractionType.Defeated]
	#socialFlags = SOCIALFLAG_ALLOWED_IF_TARGET_DOMINATED

#func prepareChanceCalculator():
#	setChanceCalculator(SICCAlways.new())

func getRequiredRoles(_args:Array) -> Dictionary[int, String]:
	return {
		ROLE_MAIN: "main",
		ROLE_TARGET: "target",
	}

func start(_roles:Dictionary, _args:Array):
	lookAt(ROLE_MAIN, ROLE_TARGET)
	pushSay(ROLE_MAIN, "LootStart", ROLE_TARGET) #"Talk"
	#pushDelay(1.0)
	
	lootEntries = getPawn(ROLE_TARGET).calcPossibleLoot(getPawn(ROLE_MAIN))
	if(lootEntries.is_empty()):
		sendAIGoalEvent(ROLE_MAIN, "noLoot")
		getPawn(ROLE_TARGET).addStatusEffect(StatusEffect.RecentlyLooted)
		pushSay(ROLE_MAIN, "LootFoundNothing", ROLE_TARGET)
		pushStopInteraction()

func getActions(_role:int):
	if(_role == ROLE_MAIN):
		var theInv:Inventory = getPawn(ROLE_TARGET).getInventory()
		addAction(action("enough", "Stop looting", 0.05).setFallback(1.0))
		if(theInv):
			for theEntry:Array in lootEntries:
				var theUniqueID:int = theEntry[0]
				var theAmmount:int = theEntry[1]
				
				var theItem:ItemBase = theInv.findItemByUniqueID(theUniqueID)
				if(!theItem):
					continue
				var theItemName:String = theItem.getName()
				if(theAmmount != 1):
					theItemName = str(theAmmount)+"x "+theItemName
				addAction(action("steal", theItemName, 1.0).setArgs([theEntry]))

func doAction(_role:int, _action:InteractionAction):
	if(_action.id == "enough"):
		sendAIGoalEvent(ROLE_MAIN, "looted")
		stopInteraction()
		return
	if(_action.id == "steal"):
		var theInv:Inventory = getPawn(ROLE_TARGET).getInventory()
		if(_action.args.is_empty() || !theInv):
			return
		var theEntry:Array = _action.args[0]
		var theUniqueID:int = theEntry[0]
		var theAmmount:int = theEntry[1]
		var theItem:ItemBase = theInv.findItemByUniqueID(theUniqueID)
		if(!theItem):
			return
		var theItemName:String = theItem.getName()
		if(theAmmount != 1):
			theItemName = str(theAmmount)+"x "+theItemName
		lootEntries.erase(theEntry)
		if(!getPawn(ROLE_TARGET).doLootEntry(getPawn(ROLE_MAIN), theEntry)):
			return
		getPawn(ROLE_MAIN).emote("steals "+theItemName)
		getPawn(ROLE_TARGET).addStatusEffect(StatusEffect.RecentlyLooted)

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	if(_role == ROLE_MAIN):
		_action.setAction(AIAction.followPawn(getPawn(ROLE_TARGET), 1.0))
	if(_role == ROLE_TARGET):
		_action.setAction(AIAction.facePawn(getPawn(ROLE_MAIN)))
