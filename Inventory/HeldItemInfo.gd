extends RefCounted
class_name HeldItemInfo

var itemScene:String = "res://Mesh/Items/Scenes/Pickaxe.tscn"
var handGripAnim:String = "Poses/HoldPickaxe" # Always played
var holdAnim:String = "Poses/HoldPickaxe" # Played if we're standing

#Poses/HoldLeash
#Poses/HoldSomethingPalm
#Poses/HoldSomething
#Poses/HoldPickaxe

# Just in case
func setItem(_item:ItemBase):
	pass
