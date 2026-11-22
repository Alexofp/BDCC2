extends ItemBase

var color:Color = Color("ff7070")
var shifted:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["c1"] = color
	_data["sh"] = shifted
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	color = SAVE.loadColor(_data, "c1", Color("ff7070"))
	shifted = SAVE.loadBool(_data, "sh")

func _init():
	id = "PlainPanties"
	initClothingPart()

func getName() -> String:
	return "Plain panties"

func getSlot() -> int:
	return InventorySlot.UnderwearBottom

func getOptions() -> Dictionary:
	return {
		"color": {
			name = "Color",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
		"shifted": {
			name = "Shifted to the side",
			type = "bool",
			editors = [EDITOR_INTERACT],
		},
	}

func getActions() -> Array:
	var theActions:Array = []
	if(isEquipped()):
		if(!shifted):
			theActions.append(itemAction("Shift aside", "Shift the panties aside!", "shiftAside"))
		else:
			theActions.append(itemAction("Shift back", "Shift the panties back!", "shiftBack"))
	return theActions

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "shiftAside"):
		startDelayedDoActionGesture("DisplacePanties", 0.5, _id, _args, "{user.You} {user.youVerb shift} {user.yourHis} panties to the side.")
		return
	if(_id == "shiftBack"):
		startDelayedDoActionGesture("DisplacePantiesUndo", 0.5, _id, _args, "{user.You} {user.youVerb restore} {user.yourHis} panties.")
		return
	
	doActionFinal(_id, _args)

func doAction(_id:String, _args:Array):
	if(_id == "shiftAside"):
		setOptionValue("shifted", true)
	if(_id == "shiftBack"):
		setOptionValue("shifted", false)

func getDisplaceActions(_context:Dictionary) -> Array[Dictionary]:
	var result:Array[Dictionary]= []
	if(!shifted):
		result.append({
			name = "Shift aside",
			desc = "Shift the panties aside.",
			action = "shiftAside",
			args = [],
			score = 1.0,
			message = "{user.You} {user.youVerb shift} aside {target.your} panties!",
			delay = 0.5,
		})
	return result

func resetEquippedState():
	if(shifted):
		setOptionValue("shifted", false)

func getSexHideTags() -> Dictionary:
	return {
		SexHideTag.CoversPenis: !shifted,
		SexHideTag.CoversVagina: !shifted,
		SexHideTag.CoversAnus: !shifted,
	}

func getCoveredZones() -> Dictionary[int, bool]:
	return {
		#ZoneCover.Anything: true,
		ZoneCover.Penis: !shifted,
		ZoneCover.Vagina: !shifted,
		ZoneCover.Anus: !shifted,
	}

func getBuyPrice() -> int:
	return 4

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.5),
		ItemValue.itemValueTagBased(ItemValueTag.Underwear, 1.0),
	]
