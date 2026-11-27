extends ItemBase

var color:Color = Color("ff7070")
var pulledDown:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["c1"] = color
	_data["pd"] = pulledDown
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	color = SAVE.loadColor(_data, "c1", Color("ff7070"))
	pulledDown = SAVE.loadBool(_data, "pd")

func _init():
	id = "PlainBra"
	initClothingPart()

func getName() -> String:
	return "Plain bra"

func getSlot() -> int:
	return InventorySlot.UnderwearTop

func getOptions() -> Dictionary:
	return {
		"color": {
			name = "Color",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
		"pulledDown": {
			name = "Pulled down",
			type = "bool",
			editors = [EDITOR_INTERACT],
		},
	}

func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		{
			A_CAN_DO: isEquipped() && !pulledDown,
			A_NAME: "Pull down",
			A_DESC: "Pull the bra down!",
			A_ACTION: "pullDown",
			A_DELAY: 0.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb displace} {user.yourHis} bra.",
			A_DELAY_GESTURE: "DisplaceBra",
			
			A_SEX_IS_DISPLACE: true,
			A_SEX_MESSAGE: "{user.You} {user.youVerb pull} down {target.your} bra!",
			A_SEX_DELAY: 0.3,
		},
		{
			A_CAN_DO: isEquipped() && pulledDown,
			A_NAME: "Pull up",
			A_DESC: "Pull the bra up!",
			A_ACTION: "pullUp",
			A_DELAY: 0.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb restore} {user.yourHis} bra.",
			A_DELAY_GESTURE: "DisplaceBraUndo",
		},
	]

func doItemAction(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	if(_id == "pullDown"):
		setOptionValue("pulledDown", true)
		return ITEM_USE_OK
	if(_id == "pullUp"):
		setOptionValue("pulledDown", false)
		return ITEM_USE_OK
	
	return ITEM_USE_UNHANDLED

func getActions() -> Array:
	var theActions:Array = []
	if(isEquipped()):
		if(pulledDown):
			theActions.append(itemAction("Pull up", "Pull the bra down!", "pullUp"))
		else:
			theActions.append(itemAction("Pull down", "Pull the bra up!", "pullDown"))
	return theActions

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "pullDown"):
		startDelayedDoActionGesture("DisplaceBra", 0.5, _id, _args, "{user.You} {user.youVerb displace} {user.yourHis} bra.")
		return
	if(_id == "pullUp"):
		startDelayedDoActionGesture("DisplaceBraUndo", 0.5, _id, _args, "{user.You} {user.youVerb restore} {user.yourHis} bra.")
		return
	
	doActionFinal(_id, _args)

func doAction(_id:String, _args:Array):
	if(_id == "pullUp"):
		setOptionValue("pulledDown", false)
	if(_id == "pullDown"):
		setOptionValue("pulledDown", true)

func getDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	var result:Array[Dictionary]= []
	if(!pulledDown):
		result.append({
			name = "Pull down",
			desc = "Pull the bra down.",
			action = "pullDown",
			args = [],
			score = 1.0,
			message = "{user.You} {user.youVerb pull} down {target.your} bra!",
			delay = 0.5,
		})
	return result

func resetEquippedState():
	if(pulledDown):
		setOptionValue("pulledDown", false)

func getSexHideTags() -> Dictionary:
	return {
		SexHideTag.CoversBreasts: !pulledDown,
	}

func getCoveredZones() -> Dictionary[int, bool]:
	return {
		#ZoneCover.Anything: true,
		ZoneCover.Breasts: !pulledDown,
		ZoneCover.Nipples: !pulledDown,
	}

func getBuyPrice() -> int:
	return 4

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.5),
		ItemValue.itemValueTagBased(ItemValueTag.Underwear, 1.0),
	]
