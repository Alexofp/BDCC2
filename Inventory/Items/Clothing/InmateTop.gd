extends ItemBase

var color1:Color = Color("262626")
var color2:Color = Color("521e00")
var color3:Color = Color("ff6600")
var pulledUp:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["c1"] = color1
	_data["c2"] = color2
	_data["c3"] = color3
	_data["pu"] = pulledUp
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	color1 = SAVE.loadColor(_data, "c1", Color("262626"))
	color2 = SAVE.loadColor(_data, "c2", Color("521e00"))
	color3 = SAVE.loadColor(_data, "c3", Color("ff6600"))
	pulledUp = SAVE.loadBool(_data, "pu")

func _init():
	id = "InmateTop"
	initClothingPart()

func getName() -> String:
	return "Inmate top"

func getSlot() -> int:
	return InventorySlot.Top

func recolorForCharacterType(_type:CharacterTypeBase):
	color2 = _type.colorMain.darkened(0.77)
	color3 = _type.colorMain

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
		"pulledUp": {
			name = "Pulled up",
			type = "bool",
			editors = [EDITOR_INTERACT],
		},
	}

func getSexHideTags() -> Dictionary:
	return {
		SexHideTag.CoversBreasts: !pulledUp,
	}

func getActions() -> Array:
	var theActions:Array = []
	if(isEquipped()):
		if(pulledUp):
			theActions.append(itemAction("Pull down", "Pull the top down!", "pullDown"))
		else:
			theActions.append(itemAction("Pull up", "Pull the top up!", "pullUp"))
	return theActions

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "pullUp"):
		startDelayedDoActionGesture("DisplaceTop", 0.5, _id, _args, "{user.You} {user.youVerb pull} {user.yourHis} top up.")
		return
	if(_id == "pullDown"):
		startDelayedDoActionGesture("DisplaceTopUndo", 0.5, _id, _args, "{user.You} {user.youVerb pull} {user.yourHis} top down.")
		return
	
	doActionFinal(_id, _args)

func doAction(_id:String, _args:Array):
	if(_id == "pullDown"):
		setOptionValue("pulledUp", false)
	if(_id == "pullUp"):
		setOptionValue("pulledUp", true)

func getDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	var result:Array[Dictionary]= []
	if(!pulledUp):
		result.append({
			name = "Pull up",
			desc = "Pull the top up.",
			action = "pullUp",
			args = [],
			score = 1.0,
			message = "{user.You} {user.youVerb pull} up {target.your} top!",
			delay = 0.5,
		})
	return result

#func getSexEngineActions(_sexEngine:SexEngine, _info:SexParticipantInfo, _target:SexParticipantInfo) -> Array[SexAction]:
#	SexAction

func resetEquippedState():
	if(pulledUp):
		setOptionValue("pulledUp", false)

func getCoveredZones() -> Dictionary[int, bool]:
	return {
		#ZoneCover.Anything: true,
		ZoneCover.Breasts: !pulledUp,
		ZoneCover.Nipples: !pulledUp,
	}

func getBuyPrice() -> int:
	return 5

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.5),
		ItemValue.itemValueTagBased(ItemValueTag.InmateClothing, 1.0),
	]
