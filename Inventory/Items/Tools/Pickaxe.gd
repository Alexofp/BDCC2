extends ItemBase

func _init():
	id = "Pickaxe"
	flags = FLAG_IS_PICKAXE

func getName() -> String:
	return "Pickaxe"

func getDescription() -> String:
	return "Let's you mine ore!"

func getSlot() -> int:
	return InventorySlot.Holding

func initHeldItemInfo():
	heldItemInfo = HeldItemInfo.new()
	heldItemInfo.setItem(self)
	heldItemInfo.itemScene = "res://Mesh/Items/Scenes/Pickaxe.tscn"
	heldItemInfo.handGripAnim = "Poses/HoldPickaxe"
	heldItemInfo.holdAnim = "Poses/HoldPickaxe"
