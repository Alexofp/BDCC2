extends PropHandlerBase
class_name MiningHandler

@export var categoryName:String = "Mining spot"
#@export var addAsWorldSitter:bool = true

@onready var sit_spawner: AnimSceneSpawner = $SitSpawner
@onready var pawn_interactable: PawnInteractable = %PawnInteractable
@onready var stand_spot: Marker3D = %StandSpot

func _ready():
	pawn_interactable.setTarget(self)
	#if(addAsWorldSitter):
	#	World.addThing(WorldThing.SittingSpot, self)
	World.addThing(WorldThing.MineRock, self)
	

func getInteractCategory(_pawn:CharacterPawn) -> InteractCategory:
	var category := InteractCategory.new()
	
	category.categoryName = categoryName
	if(_pawn.isHoldingAPickaxe()): # Do this differently? Special action that checks if we have a pickaxe
		category.interactEntries.append(InteractEntryDo.create("SitProp", ["dom", "Start mining"]))
	
	#category.addSitPropLeashedActions(_pawn, "dom", "Make $$$ mine")
	
	return category

func getQuickInteractActions(_pawn:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	
	if(_pawn.isHoldingAPickaxe()): # Do this differently? Special action that checks if we have a pickaxe
		result.append(InteractEntryDo.create("SitProp", ["dom", "Start mining"]))
	
	return result

func canDoGenericAction(_id:String, _args:Array, _context:PawnActionContext, _action:PawnActionBase) -> bool:
	return true

func getAllSitterSlots() -> Array[String]:
	return ["dom"]

func getSitterSlot(_slot:String) -> CharacterPawn:
	return sit_spawner.getSitter(_slot)

func setSitter(_slot:String, _pawn:CharacterPawn) -> bool:
	if(!_pawn):
		sit_spawner.unsitToStandSpot(_slot, stand_spot)
		sit_spawner.despawn()
		return true
	if(!sit_spawner.isSpawned()):
		sit_spawner.spawn()
		#sit_spawner.setProp("stocks", stocks)
	sit_spawner.setSitter(_slot, _pawn)
	#sit_spawner.despawnIfNoSitters()
	updateSitterMining()
	return true

func updateSitterMining(_dt:float = 0.0):
	var thePawn:CharacterPawn = sit_spawner.getSitter("dom")
	if(!thePawn):
		delayBetweenActions = 0.0
		set_physics_process(false)
		return
	set_physics_process(true)
	
	if(!thePawn.isHoldingAPickaxe()):
		sit_spawner.setSitter("dom", null)
	
	if(delayBetweenActions <= 0.0):
		if(!thePawn.isDoingSomething()):
			thePawn.doInteractEntryDo(InteractEntryDo.create("MineRock"), self)
			delayBetweenActions = 0.5
	else:
		if(!thePawn.isDoingSomething()):
			delayBetweenActions -= _dt
var delayBetweenActions:float = 0.0

func _physics_process(_delta: float) -> void:
	updateSitterMining(_delta)

func saveNetworkData() -> Bins:
	return Bins.saveStartEnd([
		Bins.BINS, sit_spawner.saveNetworkData(),
	])

func loadNetworkData(_data:Bins):
	_data.loadStart()
	sit_spawner.loadNetworkData(_data.readBins())
	_data.endLoad()
			
func saveData() -> Dictionary:
	return {
		sit = sit_spawner.saveData(),
	}

func loadData(_data:Dictionary):
	sit_spawner.loadData(SAVE.loadVar(_data, "sit", {}))
