extends Node3D
class_name MainScene

var GB:GameBalance = GameBalance.new()

@onready var in_game_menu: Control = %InGameMenu
@onready var main_ui_layer: CanvasLayer = %MainUILayer
@onready var doll_holder: DollHolder = %DollHolder
@onready var interact_ui: InteractUI = %InteractUI
@onready var sandbox_menu: PanelContainer = %SandboxMenu
@onready var interact_menu: Control = %InteractMenu
@onready var world: World = %World
@onready var prop_ui_system: PropUISystem = %PropUISystem

var welcomeUI:Control
var character_creator:Node

@onready var inventory_registry: InventoryRegistry = %InventoryRegistry
@onready var characterRegistry: CharacterRegistry = %CharacterRegistry
@onready var pawn_registry: PawnRegistry = %PawnRegistry
@onready var sit_manager: SitManager = %SitManager
@onready var networked_nodes: NetworkedNodes = %NetworkedNodes
@onready var sex_manager: SexManager = %SexManager
@onready var character_menu: Control = %CharacterMenu
@onready var chat_widget_fullscreeen: Control = %ChatWidgetFullscreeen
@onready var leash_system: LeashSystem = %LeashSystem
@onready var action_system: ActionSystem = %ActionSystem
@onready var relationshipSystem: RelationshipSystem = %RelationshipSystem
@onready var coupleAnimsSystem: CoupleAnimsSystem = %CoupleAnimsSystem
@onready var timeManager: TimeManager = %TimeManager
@onready var memorySystem: MemorySystem = %MemorySystem

@onready var sex_ui: SexUI = %SexUI

@onready var building_platform_8x_8: Node3D = %BuildingPlatform8x8

@onready var free_camera: FreeCamera = %FreeCamera
@onready var wall_checker: WallChecker = %WallChecker

var interactionSystem:InteractionSystem
var reactionSystem:ReactionSystem = ReactionSystem.new()
var pawnSpawner:WorldPawnSpawner = WorldPawnSpawner.new()

var gameMode:GameModeBase
#var mapPath:String = ""
var mapDef:MapDef
var map:MapBase
var prisonName:String = "BDCC"
var timePlayedSaved:int = 0
var timeGameStart:int = 0 # no save
var timeLastSave:int = -1 # no save
var gameSavePath:String = ""

const GAME_INFO_KEY:String = "___info"

func getGameShortInfo() -> GameShortInfo:
	var theInfo:GameShortInfo = GameShortInfo.new()
	theInfo.prisonName = prisonName
	theInfo.gameModeID = gameMode.id
	theInfo.mapID = mapDef.id if mapDef else ""
	theInfo.playerName = GM.pc.getFullName() if GM.pc else "Unknown"
	theInfo.timePlayed = getTimePlayedSeconds()
	theInfo.gameVersion = GM.getGameVersionStr()
	theInfo.charAmount = characterRegistry.characterList.size()
	return theInfo

#func loadGameShortInfoFrom

func canSaveGame() -> bool:
	return canSaveGameReason().is_empty()

func canSaveGameReason() -> String:
	if(Network.isClient()):
		return "Can't save the game if we're a client connected to a server"
	if(!gameMode || !gameMode.canSaveGame()):
		return "Gamemode prevents saving the game"
	if(gameSavePath.is_empty()):
		return "Unable to save game, no save path"
	return ""

func saveGame() -> String:
	var _canSaveReason:String = canSaveGameReason()
	if(!_canSaveReason.is_empty()):
		return _canSaveReason
	
	DirAccess.make_dir_recursive_absolute(gameSavePath.get_base_dir())
	
	var theData:Dictionary = saveData()
	theData[GAME_INFO_KEY] = getGameShortInfo().saveData()
	var theFile := FileAccess.open(gameSavePath, FileAccess.WRITE)
	if(!theFile):
		return "Unable to save game: "+error_string(FileAccess.get_open_error())
	
	#theFile.store_string(JSON.stringify(theData, "\t", false))
	theFile.store_string(var_to_str(theData))
	timeLastSave = Util.getGlobalTimeSeconds()
	return ""

func saveData() -> Dictionary:
	var _data:Dictionary = {
		saveVersion = 1,
		gameVersion = GM.getGameVersionStr(),
		mapID = mapDef.id,
		map = map.saveData(),
		gameModeID = gameMode.id,
		gameMode = gameMode.saveData(),
		#mapPath = mapPath, # Save some kind of map data instead?
		prisonName = prisonName,
		timePlayed = getTimePlayedSeconds(),
		gi = GI.saveFullData(),
		pawnSpawner = pawnSpawner.saveData(),
		lastUniqueItemID = GlobalRegistry.lastUniqueItemID,
	}
	return _data

# Has async in it to load the map
func loadData(_data:Dictionary) -> bool:
	#GI.get_tree().paused = true
	var theGameModeID:String = SAVE.loadVar(_data, "gameModeID", "")
	var theGameModeData:Dictionary = SAVE.loadVar(_data, "gameMode", {})
	var theGIData:Dictionary = SAVE.loadVar(_data, "gi", {})
	prisonName = SAVE.loadStr(_data, "prisonName")
	timePlayedSaved = SAVE.loadInt(_data, "timePlayed")
	pawnSpawner.loadData(SAVE.loadDict(_data, "pawnSpawner"))
	
	var theMapDefID:String = SAVE.loadStr(_data, "mapID")
	if(theMapDefID.is_empty()):
		var theMapPath:String = SAVE.loadStr(_data, "mapPath", "")
		var theFoundMapDef:MapDef = GlobalRegistry.findMapDefByScenePath(theMapPath)
		if(theFoundMapDef):
			theMapDefID = theFoundMapDef.id

	#mapDef = GlobalRegistry.getMapDef(theMapDefID)
	#var theMapPathToLoad:String = mapDef.getScenePath() if mapDef else ""
	
	var _succ:bool = await loadModeOnMap(theMapDefID, theGameModeID, [], theGameModeData, false, SAVE.loadDict(_data, "map"))
	if(!_succ):
		return false
	GI.loadFullData(theGIData)
	GlobalRegistry.lastUniqueItemID = SAVE.loadInt(_data, "lastUniqueItemID", 1000)
	gameMode.afterGameLoad()
	timeLastSave = Util.getGlobalTimeSeconds()
	#GI.get_tree().paused = false
	return true

func loadStartGameHolder(_holder:StartGameHolder):
	await loadModeOnMap(_holder.gameModeDef.getMapID(), _holder.gameModeDef.id, [], {})
	if(gameMode):
		prisonName = _holder.gameModeDef.getPrisonName()
		gameSavePath = _holder.gameModeDef.getSaveFinalPath()
		gameMode.startNewGame(_holder)

func loadModeOnMap(_mapID:String, _mode:String, _args:Array, _modeData:Dictionary, _doInit:bool = true, _mapData:Dictionary = {}) -> bool:
	var _mapDef:MapDef = GlobalRegistry.getMapDef(_mapID)
	if(!_mapDef):
		return false
	var _map:String = _mapDef.getScenePath()
	mapDef = _mapDef
	#mapPath = _map
	
	var _gameModeDef:GameModeDef = GlobalRegistry.getGameModeDefRef(_mode)
	if(!_gameModeDef):
		Log.Printerr("UNKNOWN GAME MODE: "+str(_mode))
		return false
	var theScene:PackedScene = load(_gameModeDef.scenePath)
	var theMode:GameModeBase = theScene.instantiate()
	add_child(theMode)
	if(_doInit):
		theMode.initArgs(_args)
	gameMode = theMode
	
	#var theFuture := ThreadedResourceLoader.loadFuture(_map)
	#await theFuture.task_completed
	#var theFuture := ThreadedResourceLoader.loadRequest(_map)
	#await theFuture.requestFinished
	var theMap:PackedScene = await ThreadedResourceLoader.asyncLoadRequest(_map)#theFuture.getResult()#load(_map)
	if(!theMap):
		Log.Printerr("Failed to load the map: "+str(_map))
		# Do something here? Load a placeholder map?
		return false
	var theMapNode:Node3D = theMap.instantiate()
	map = theMapNode
	theMapNode.name = "Map"
	add_child(theMapNode, true)
	if(!_mapData.is_empty()):
		map.loadData(_mapData)
	building_platform_8x_8.queue_free()
	OPTIONS.graphics.updateDynamicGI()
	
	if(!_modeData.is_empty()):
		gameMode.loadData(_modeData)
	return true

func startGame():
	if(gameMode):
		gameMode.start()

func _init():
	GM.main = self
	#GlobalRegistry.doInit()
	interactionSystem = InteractionSystem.new()
	reactionSystem.setDataBanks([GlobalRegistry.mainReactionBank])

func _enter_tree() -> void:
	GM.main = self
	Network.onMainCreated()

func _exit_tree() -> void:
	if(GM.main == self):
		GM.main = null
		Network.onMainDeleted()

func onMultiplayerPreStart(_isHost:bool):
	Log.Print("onMultiplayerStart(isHost="+str(_isHost)+")")
	if(!_isHost):
		characterRegistry.clearCharacters()
		pawn_registry.clearPawns()
		doll_holder.clearDolls()
	if(_isHost): # Makes it so you can figure out who is host/client by looking at the node tree
		var newNode:Node2D = Node2D.new()
		newNode.name = "HOOOOST"
		add_child(newNode)
	else:
		var newNode:Node2D = Node2D.new()
		newNode.name = "CLIENTTTTT"
		add_child(newNode)

func onMultiplayerStart(_isHost:bool):
	pass

func onPlayerConnectedLate(_peer_id:int, _player_info:NetworkPlayerInfo):
	if(gameMode):
		gameMode.onPlayerConnectedLate(_peer_id, _player_info)
	
func onPlayerConnected(_peer_id:int, _player_info:NetworkPlayerInfo):
	Log.Print("Player connected: "+_player_info.nickname+" (id="+str(_peer_id)+")")
	#if(Network.isServer()):
		#var thePC:BaseCharacter = characterRegistry.createCharacter()
		#var _thePawn:CharacterPawn = pawn_registry.createPawn(thePC.getID())
		#_player_info.charID = thePC.getID()
	if(gameMode):
		gameMode.onPlayerConnected(_peer_id, _player_info)
		
func onPlayerDisconnected(_peer_id:int, _player_info:NetworkPlayerInfo):
	#Log.Print("Player disconnected: "+_player_info.nickname+" (id="+str(_peer_id)+")")
	#if(Network.isServer()):
	#	pawn_registry.deletePawnOfNetworkPlayer(_player_info)
	if(gameMode):
		gameMode.onPlayerDisconnected(_peer_id, _player_info)
	pass

func _ready() -> void:
	loaderRegisters()
	GameChat.clear()
	#print("MEOW: "+str(Util.getResourcesFromFolderSmart("res://Sounds/", ["wav"], true, true, true, false)))
	timeGameStart = int(Time.get_unix_time_from_system())
	hideAllMenus()
	sit_manager.connectSignals()
	Network.preMultiplayerStarted.connect(onMultiplayerPreStart)
	Network.multiplayerStarted.connect(onMultiplayerStart)
	Network.playerConnected.connect(onPlayerConnected)
	Network.playerConnectedLate.connect(onPlayerConnectedLate)
	Network.playerDisconnected.connect(onPlayerDisconnected)

	#var thePC:BaseCharacter = characterRegistry.createCharacter()
	#var _thePawn:CharacterPawn = pawn_registry.createPawn(thePC.getID())
	#var myInfo:NetworkPlayerInfo = Network.getMyPlayerInfo()
	#myInfo.charID = thePC.getID()

func hideAllMenus():
	in_game_menu.visible = false
	sandbox_menu.visible = false
	if(character_creator):
		character_creator.queue_free()
		character_creator = null
	#if(interaction_menu):
	#	interaction_menu.queue_free()
	#	interaction_menu = null
	hideCharacterMenu()
	#if(inventory_ui):
	#	inventory_ui.queue_free()
	#	inventory_ui = null

func _process(_delta: float) -> void:
	chat_widget_fullscreeen.visible = !sex_ui.visible
	interact_ui.visible = !sex_ui.visible
	
	if(!UIHandler.isMenuInputBlocked()):
		if(Input.is_action_just_pressed("ui_hide")):
			main_ui_layer.visible = !main_ui_layer.visible
		
		if(Input.is_action_just_pressed("game_menu")):
			if(!UIHandler.tryCloseMenu()):
				in_game_menu.visible = true
				main_ui_layer.visible = true
			
		#if(Input.is_action_just_pressed("debug_mousecapture")):
			#if(!character_creator):
				#if(!UIHandler.tryCloseMenu()):
					#_on_in_game_menu_on_char_creator_button()
			#else:
				#onCharCreatorConfirmButton()
		if(Input.is_action_just_pressed("game_character_menu")):
			if(!UIHandler.tryCloseMenu()):
				toggleCharacterMenu()
			
		if(Input.is_action_just_pressed("game_interact_menu")):
			if(!UIHandler.tryCloseMenu()):
				toggleInteractMenu()
				if(interact_menu.isActuallyVisible()):
					interact_menu.showBestTarget()
					#showInteractMenuSpecific(GM.pcPawn)
	
	if(Network.isServer()):
		pawnSpawner.processSpawner(_delta)

func loaderRegisters() -> void:
	LoadSpreader.register(self)
	LoadSpreader.register(self, 1.0, 1)

func processScheduled(_delta:float, _key:int):
	if(_key == 1):
		processRare(_delta)
		return
	
	interactionSystem.processInteractions(_delta)

#var rareTimer:float = 0.0
#func _physics_process(_dt: float) -> void:
#	interactionSystem.processInteractions(_dt)
#	rareTimer += _dt
#	if(rareTimer > 1.0):
#		processRare(rareTimer)
#		rareTimer = 0.0

func processRare(_dt:float):
	if(OPTIONS.game.autosaveEnabled && Network.isServer() && getSecondsSinceLastSave() > OPTIONS.game.autosaveEvery && canSaveGame()):
		var _badReason:String = saveGame() # Autosave
		if(!_badReason.is_empty()):
			Log.Printerr("Autosave failed: "+_badReason)
			GameChat.addChat("AUTOSAVE FAILED: "+_badReason)
			timeLastSave = Util.getGlobalTimeSeconds()

func toggleCharacterMenu():
	if(character_menu.visible):
		hideCharacterMenu()
	else:
		showCharacterMenu()

func toggleInteractMenu():
	if(interact_menu.isActuallyVisible()):
		hideInteractMenu()
	else:
		showInteractMenu()

func showInteractMenuSpecific(_target:Node3D):
	showInteractMenu()
	interact_menu.setTarget(_target)

func showCharacterMenu():
	if(character_menu.visible):
		return
	character_menu.visible = true
	character_menu.setCharacter(GM.pc)

func hideCharacterMenu():
	if(!character_menu.visible):
		return
	character_menu.visible = false
	character_menu.setCharacter(null)

func _on_in_game_menu_on_char_creator_button() -> void:
	hideAllMenus()
	showCharacterCreator()

func showWelcomeClientUI(_data:Dictionary = {}):
	if(welcomeUI):
		return
	welcomeUI = load("res://UI/WelcomeClientUI/WelcomeClientUI.tscn").instantiate()
	main_ui_layer.add_child(welcomeUI)
	if(!_data.is_empty()):
		welcomeUI.loadData(_data)

func hideWelcomeClientUI():
	if(!welcomeUI):
		return
	welcomeUI.queue_free()
	welcomeUI = null

func isWelcomeClientUIShowing() -> bool:
	if(welcomeUI):
		return true
	return false

func showCharacterCreator():
	if(character_creator != null && is_instance_valid(character_creator)):
		return
	
	character_creator = load("res://Game/CharacterCreator/character_creator.tscn").instantiate()
	main_ui_layer.add_child(character_creator)
	
	character_creator.setCharacter(GM.pc)
	character_creator.onConfirmPressed.connect(onCharCreatorConfirmButton)
	
	#TODO: REMOVE THIS
	OPTIONS.triggerCharTextureQualityChange()
	if(gameMode):
		gameMode.onCharacterCreatorAppear()

func addUINode(_ui:Control):
	main_ui_layer.add_child(_ui)

func onCharCreatorConfirmButton():
	hideCharacterCreator()
	
func hideCharacterCreator():
	if(character_creator == null || !is_instance_valid(character_creator)):
		return
	character_creator.queue_free()
	character_creator = null
	if(gameMode):
		gameMode.onCharacterCreatorConfirm()

func isCharacterCreatorVisible() -> bool:
	if(character_creator == null || !is_instance_valid(character_creator)):
		return false
	return true

func _on_in_game_menu_on_exit_button() -> void:
	#get_tree().quit()
	if(!Network.isClient() && (gameMode && gameMode.doesSupportSaving())):
		var _badReason:String = saveGame()
		if(!_badReason.is_empty()):
			Log.error(_badReason)
			GameChat.addChat("SAVE FAILED: "+str(_badReason))
			return
	GM.startMainMenu()

func getCharacterRegistry() -> CharacterRegistry:
	return characterRegistry

func getPawnRegistry() -> PawnRegistry:
	return pawn_registry

func getDollHolder() -> DollHolder:
	return doll_holder

func getInventoryRegistry() -> InventoryRegistry:
	return inventory_registry

func _on_doll_holder_on_current_doll_switch(_oldDoll: Variant, _newDoll: DollController) -> void:
	var newPawn:CharacterPawn
	if(_newDoll):
		newPawn = _newDoll.getPawn()
	
	if(!newPawn):
		interact_ui.setInteractor(null)
	else:
		interact_ui.setInteractor(newPawn.getPawnInteractor())
	
	sex_ui.setPawn(newPawn)

func _on_sandbox_menu_on_close_pressed() -> void:
	sandbox_menu.visible = false

func _on_in_game_menu_on_sandbox_menu_button() -> void:
	hideAllMenus()
	sandbox_menu.visible = true

func getSexManager() -> SexManager:
	return sex_manager
	
func getLeashSystem() -> LeashSystem:
	return leash_system
	
func getActionSystem() -> ActionSystem:
	return action_system

func _on_character_menu_on_close() -> void:
	hideCharacterMenu()

func getGameMode() -> GameModeBase:
	return gameMode

func showInteractMenu():
	interact_menu.showCategoriesPanel()
	interact_menu.setPawn(GM.pcPawn)
	#interact_menu.updateMenu() #setPawn will do it

func hideInteractMenu():
	interact_menu.hideCategoriesPanel()
	interact_menu.setPawn(null)
	#interact_menu.clearMenu()

func _on_interact_menu_on_close() -> void:
	hideInteractMenu()

func checkCanLean(_globalPos:Vector3, _globalRot:Vector3) -> bool:
	wall_checker.global_position = _globalPos
	wall_checker.global_rotation = _globalRot
	return wall_checker.checkCanLean()

func getTimePlayedSeconds() -> int:
	return timePlayedSaved + maxi(0, int(Time.get_unix_time_from_system())-timeGameStart)

func getSecondsSinceLastSave() -> int:
	return Util.getGlobalTimeSeconds() - timeLastSave

func doesPawnHavePlayerData(_pawn:CharacterPawn) -> bool:
	if(_pawn && gameMode.getPlayerDataForCharID(_pawn.getID())):
		return true
	return false

func doesCharIDHavePlayerData(_charID:String) -> bool:
	if(gameMode.getPlayerDataForCharID(_charID)):
		return true
	return false

func doesPawnHavePlayerDataAndPlayerIsGone(_pawn:CharacterPawn) -> bool:
	if(!_pawn):
		return false
	var theData:PlayerData = gameMode.getPlayerDataForCharID(_pawn.getID())
	if(theData && !theData.isPlayerConnected()):
		return true
	return false

func _on_in_game_menu_on_exit_no_save_button() -> void:
	GM.startMainMenu()
