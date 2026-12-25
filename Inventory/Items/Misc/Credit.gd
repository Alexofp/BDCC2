extends ItemBase

func _init():
	id = ItemID.Credit

func getName() -> String:
	if(amount == 1):
		return "Credit"
	return "Credits"

func getDescription() -> String:
	return "The main currency of the whole galaxy. Some wonder if its even real."

func canCombine() -> bool:
	return true

func getStealChance(_isEquipped:bool = false) -> float:
	return 0.3

func canGiftItemAtAll() -> bool:
	return false
