extends ItemBase

var ballColor:Color = Color("bf0000")

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["bc"] = ballColor
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	ballColor = SAVE.loadColor(_data, "bc", Color("bf0000"))

func _init():
	id = "BallGag"
	initClothingPart()

func getName() -> String:
	return "Ball gag"

func getSlot() -> int:
	return InventorySlot.Mouth

func getOptions() -> Dictionary:
	return {
		"ballColor": {
			name = "Ball Color",
			type = "color",
			editors = [EDITOR_INTERACT],
		},
	}

func getSexHideTags() -> Dictionary:
	return {
		SexHideTag.Gag: true,
	}

func isBondageGear() -> bool:
	return true

func prepareBuffs() -> Array[Buff]:
	return [
		Buffs.GaggedSpeechBuff.new(),
		Buffs.OralBlockedBuff.new(),
		Buffs.BitingBlockedBuff.new(),
		Buffs.SuppressionBuff.new(0.15),
	]

func getBuyPrice() -> int:
	return 5

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.3),
		ItemValue.personalityBased(PersonalityStat.Dominant, 0.5),
		ItemValue.personalityBased(PersonalityStat.Mean, 0.2),
		ItemValue.itemValueTagBased(ItemValueTag.BondageGear, 1.0),
	]
