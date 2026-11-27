extends ItemBase

var color:Color = Color.WHITE
#var shifted:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["c1"] = color
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	color = SAVE.loadColor(_data, "c1")

func _init():
	id = "StraponHuman"
	initClothingPart()

func getName() -> String:
	return "Strapon (basic)"

func isStrapon() -> bool:
	return true

func getSlot() -> int:
	return InventorySlot.UnderwearBottom

func getOptions() -> Dictionary:
	return {
		"color": {
			name = "Color",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
	}

#func getSexHideTags() -> Dictionary:
	#return {
		#SexHideTag.CoversPenis: !shifted,
		#SexHideTag.CoversVagina: !shifted,
		#SexHideTag.CoversAnus: !shifted,
	#}
#
#func getCoveredZones() -> Dictionary[int, bool]:
	#return {
		##ZoneCover.Anything: true,
		#ZoneCover.Penis: !shifted,
		#ZoneCover.Vagina: !shifted,
		#ZoneCover.Anus: !shifted,
	#}

func getBuyPrice() -> int:
	return 8

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.4),
		ItemValue.personalityBased(PersonalityStat.Dominant, 0.5),
		ItemValue.personalityBased(PersonalityStat.Libido, 0.3),
		ItemValue.itemValueTagBased(ItemValueTag.Strapon, 1.0),
	]
