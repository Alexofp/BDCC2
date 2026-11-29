extends "res://Inventory/Items/Clothing/InmateTop.gd"

func _init():
	id = "InmateTankTop"
	initClothingPart()

func getName() -> String:
	return "Inmate tank top"

func getBuyPrice() -> int:
	return 5

func getItemValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.5),
		ItemValue.itemValueTagBased(ItemValueTag.InmateClothing, 1.0),
	]

func getWearValues() -> Array[ItemValue]:
	return [
		ItemValue.baseValue(0.1),
		ItemValue.itemValueCharacterTypeBased(uniformType, 1.0),
		ItemValue.itemValueGenderBased(Gender.Male, 0.2),
		ItemValue.itemValueGenderBased(Gender.Female, -0.2),
	]

func recolorForCharacterType(_type:CharacterTypeBase):
	color2 = _type.colorMain.darkened(0.77)
	color3 = _type.colorMain
