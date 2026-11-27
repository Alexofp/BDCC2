extends ItemBase

var color1:Color = Color("262626")
var color2:Color = Color("521e00")
var color3:Color = Color("ff6600")
var pulledDown:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["c1"] = color1
	_data["c2"] = color2
	_data["c3"] = color3
	_data["pd"] = pulledDown
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	color1 = SAVE.loadColor(_data, "c1", Color("262626"))
	color2 = SAVE.loadColor(_data, "c2", Color("521e00"))
	color3 = SAVE.loadColor(_data, "c3", Color("ff6600"))
	pulledDown = SAVE.loadBool(_data, "pd")

func _init():
	id = "InmateShorts"
	initClothingPart()

func getName() -> String:
	return "Inmate shorts"

func getSlot() -> int:
	return InventorySlot.Bottom

func getOptions() -> Dictionary:
	return {
		"color1": {
			name = "Color 1",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
		"color2": {
			name = "Color 2",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
		"color3": {
			name = "Color 3",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
		"pulledDown": {
			name = "Pulled down",
			type = "bool",
			editors = [EDITOR_INTERACT],
		},
	}

func getSexHideTags() -> Dictionary:
	return {
		SexHideTag.CoversPenis: !pulledDown,
		SexHideTag.CoversVagina: !pulledDown,
		SexHideTag.CoversAnus: !pulledDown,
	}

func getActions() -> Array:
	var theActions:Array = []
	if(isEquipped()):
		if(!pulledDown):
			theActions.append(itemAction("Pull down", "Pull the shorts down!", "pullDown"))
		else:
			theActions.append(itemAction("Pull up", "Pull the shorts up!", "pullUp"))
	return theActions

func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		{
			A_CAN_DO: isEquipped() && !pulledDown,
			A_NAME: "Pull down",
			A_DESC: "Pull the shorts down!",
			A_ACTION: "pullDown",
			A_DELAY: 0.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb pull} down {user.yourHis} shorts.",
			A_DELAY_GESTURE: "DisplaceShorts",
			
			A_SEX_IS_DISPLACE: true,
			A_SEX_MESSAGE: "{user.You} {user.youVerb pull} down {target.your} shorts!",
			A_SEX_DELAY: 0.3,
		},
		{
			A_CAN_DO: isEquipped() && pulledDown,
			A_NAME: "Pull up",
			A_DESC: "Pull the shorts up!",
			A_ACTION: "pullUp",
			A_DELAY: 0.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb pull} up {user.yourHis} shorts.",
			A_DELAY_GESTURE: "DisplaceShortsUndo",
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

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "pullDown"):
		startDelayedDoActionGesture("DisplaceShorts", 0.5, _id, _args, "{user.You} {user.youVerb pull} down {user.yourHis} shorts.")
		return
	if(_id == "pullUp"):
		startDelayedDoActionGesture("DisplaceShortsUndo", 0.5, _id, _args, "{user.You} {user.youVerb pull} up {user.yourHis} shorts.")
		return
	
	doActionFinal(_id, _args)

func doAction(_id:String, _args:Array):
	if(_id == "pullDown"):
		setOptionValue("pulledDown", true)
	if(_id == "pullUp"):
		setOptionValue("pulledDown", false)

func getDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	var result:Array[Dictionary]= []
	if(!pulledDown):
		result.append({
			name = "Pull down",
			desc = "Pull the shorts down.",
			action = "pullDown",
			args = [],
			score = 1.0,
			message = "{user.You} {user.youVerb pull} down {target.your} shorts!",
			delay = 0.5,
		})
	return result

func getUnDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	var result:Array[Dictionary]= []
	if(!pulledDown):
		result.append({
			name = "Pull up",
			desc = "Pull the shorts up.",
			action = "pullUp",
			args = [],
			score = 1.0,
			message = "{user.You} {user.youVerb pull} up {target.your} shorts!",
			delay = 0.5,
		})
	return result

func resetEquippedState():
	if(pulledDown):
		setOptionValue("pulledDown", false)

func getCoveredZones() -> Dictionary[int, bool]:
	return {
		#ZoneCover.Anything: true,
		ZoneCover.Penis: !pulledDown,
		ZoneCover.Vagina: !pulledDown,
		ZoneCover.Anus: !pulledDown,
		ZoneCover.Thighs: pulledDown, # Shorts cover the thighs if pulled down
	}

func getBuyPrice() -> int:
	return 5

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.5),
		ItemValue.itemValueTagBased(ItemValueTag.InmateClothing, 1.0),
	]

func recolorForCharacterType(_type:CharacterTypeBase):
	color2 = _type.colorMain.darkened(0.77)
	color3 = _type.colorMain
