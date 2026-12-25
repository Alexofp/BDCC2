extends PropHandlerBase
class_name MiningHandler

@export var categoryName:String = "Mining spot"
#@export var addAsWorldSitter:bool = true

@onready var sit_spawner: AnimSceneSpawner = $SitSpawner
@onready var pawn_interactable: PawnInteractable = %PawnInteractable
@onready var stand_spot: Marker3D = %StandSpot
@onready var recover_timer: Timer = %RecoverTimer

var ore:float = 1.0
var hasOre:bool = true

signal onHasOreChanged(_hasOre:bool)

func _ready():
	pawn_interactable.setTarget(self)
	#if(addAsWorldSitter):
	#	World.addThing(WorldThing.SittingSpot, self)
	World.addThing(WorldThing.MineRock, self)
	setHasOre(RNG.chance(GM.GB.mineableRockPercentageEnabled*100.0))

func getInteractCategory(_pawn:CharacterPawn) -> InteractCategory:
	var category := InteractCategory.new()
	
	category.categoryName = categoryName
	if(_pawn.isHoldingAPickaxe()): # Do this differently? Special action that checks if we have a pickaxe
		category.interactEntries.append(InteractEntryDo.create("SitProp", ["dom", "Start mining"]))
	
	#category.addSitPropLeashedActions(_pawn, "dom", "Make $$$ mine")
	
	return category

func getQuickInteractActions(_pawn:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	
	if(_pawn.isHoldingAPickaxe() && hasOre): # Do this differently? Special action that checks if we have a pickaxe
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
	
	if(!thePawn.isHoldingAPickaxe() || !canBeMined()):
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

func canBeMined() -> bool:
	return hasOre

func doMine(_pawn:CharacterPawn):
	ore -= RNG.randfRange(GM.GB.mineableRockMineMin, GM.GB.mineableRockMineMax)
	if(ore <= 0.0):
		setHasOre(false)

func _on_recover_timer_timeout() -> void:
	var thePercentage:float = GM.main.world.getPercentageOfMineableRocks()
	var _shouldEnable:bool = true
	if(thePercentage > GM.GB.mineableRockPercentageEnabled):
		if(RNG.chance(90.0)):
			_shouldEnable = false
	else:
		if(RNG.chance(10.0)):
			_shouldEnable = false
	setHasOre(_shouldEnable)

func startRecover():
	if(!Network.isServer()):
		return

func setHasOre(_h:bool, _startRecover:bool = true):
	hasOre = _h
	if(hasOre):
		ore = 1.0
		if(!GM.main.world.freeRocks.has(self)):
			GM.main.world.freeRocks.append(self)
		if(Network.isServerNotSingleplayer()):
			GM.main.networked_nodes.sendGlobalEvent(self, "ore")
	else:
		ore = 0.0
		GM.main.world.freeRocks.erase(self)
		if(_startRecover && Network.isServer() && recover_timer.is_stopped()):
			recover_timer.start(RNG.randfRange(GM.GB.mineableRockRecoverTimeMin, GM.GB.mineableRockRecoverTimeMax))
		if(Network.isServerNotSingleplayer()):
			GM.main.networked_nodes.sendGlobalEvent(self, "noore")
	onHasOreChanged.emit(hasOre)

func handleGlobalEvent(_id:String, _args:Array):
	if(_id == "ore"):
		setHasOre(true)
	elif(_id == "noore"):
		setHasOre(false)

func saveNetworkData() -> Bins:
	return Bins.saveStartEnd([
		Bins.BINS, sit_spawner.saveNetworkData(),
		Bins.Float, ore,
		Bins.Bool, hasOre,
	])

func loadNetworkData(_data:Bins):
	_data.loadStart()
	sit_spawner.loadNetworkData(_data.readBins())
	ore = _data.readFloat()
	var _hasOre:bool = _data.readBool()
	_data.endLoad()
	setHasOre(_hasOre)
			
func saveData() -> Dictionary:
	return {
		sit = sit_spawner.saveData(),
		o = ore,
		ho = hasOre,
	}

func loadData(_data:Dictionary):
	sit_spawner.loadData(SAVE.loadVar(_data, "sit", {}))
	ore = SAVE.loadFloat(_data, "o", 1.0)
	setHasOre(SAVE.loadBool(_data, "ho", true))
