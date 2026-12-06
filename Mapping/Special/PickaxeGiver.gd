extends PropHandlerBase

@onready var pawn_interactable: PawnInteractable = %PawnInteractable

func _ready() -> void:
	pawn_interactable.setTarget(self)
	World.addThing(WorldThing.PickaxeGiver, self)

func getInteractCategory(_pawn:CharacterPawn) -> InteractCategory:
	var category := InteractCategory.new()
	category.categoryName = "Pickaxes"
	category.interactEntries.append(InteractEntryDo.create("Generic", ["grab"]))
	return category

func getQuickInteractActions(_pawn:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	result.append(InteractEntryDo.create("Generic", ["grab"]))
	return result

func getGenericActionName(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> String:
	if(_id == "grab"):
		if(_context.pawn.isHoldingAPickaxe()):
			return "Return pickaxe"
		return "Grab pickaxe"
	return "ERROR!"

func canDoGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func doGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	if(_id == "grab"):
		if(_context.pawn.isHoldingAPickaxe()):
			_context.pawn.getInventory().setHeldItem(null)
		else:
			var newPickaxe:ItemBase = GlobalRegistry.createItem("Pickaxe")
			if(!newPickaxe):
				return true
			newPickaxe.markAsTemporary()
			_context.pawn.getInventory().setHeldItem(newPickaxe)
		return true
	return true
