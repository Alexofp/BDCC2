@tool
extends PropBasic

@export var vendomatType:String = "test"
@onready var vendomat_prop: PropVendomat = %VendomatProp

func _ready() -> void:
	if(vendomat_prop):
		vendomat_prop.vendomatType = vendomatType
