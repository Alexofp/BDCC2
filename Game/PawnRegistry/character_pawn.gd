extends Node3D
class_name CharacterPawn

const DOLL_DESPAWN_TIME = 1.0
const DOLL_DESPAWN_DISTANCE = 30.0 * 30.0 #Squared

enum SayType {
	Speech,
	Action,
}

@export var id:String = ""
var doll:DollController
var character:BaseCharacter
var inventory:Inventory
#var poseSpot:PoseSpot

#@onready var doll_node: SyncNode = %DollNode
#@onready var sit_node: SyncNode = %SitNode

@onready var navigation_agent_3d: NavigationAgent3D = %NavigationAgent3D
@onready var pawn_interactor: PawnInteractor = %PawnInteractor

var ai:PawnAI
var combatAI:CombatPawnAI
var interaction:InteractionBase
var submission:SubmissionHandler
var poseHandler:PawnPoseHandler
var mood:MoodHandler
var cooldowns:PawnCooldowns = PawnCooldowns.new()
var interactionUIPawnIDs:Array[String] = []

signal dollSpawned(_doll:DollController)
signal dollDespawned(_doll:DollController)
signal dollSwitched(_newdoll:DollController, _olddoll:DollController)

signal onPawnDelete # Just use tree_exiting

var gridPos:Vector2i

var pawnActionContext:PawnActionContext

const STATE_NORMAL = 0
const STATE_SITTING = 1
const STATE_COMBAT = 2
const STATE_DEFEATED = 3
const STATE_COLLAPSED = 4
const STATE_COUPLE = 5

@onready var stateEmpty: Node = %Empty

@onready var stateNormal: DollControllerState = %Normal
@onready var stateSitting: DollControllerState = %Sitting
@onready var stateCombat: DollControllerState = %Combat
@onready var stateDefeated: DollControllerState = %Defeated
@onready var stateCollapsed: DollControllerState = %Collapsed
@onready var stateCouple: DollControllerState = %Couple

@onready var states:Dictionary[int, DollControllerState] = {
	STATE_NORMAL: stateNormal,
	STATE_SITTING: stateSitting,
	STATE_COMBAT: stateCombat,
	STATE_DEFEATED: stateDefeated,
	STATE_COLLAPSED: stateCollapsed,
	STATE_COUPLE: stateCouple,
}

@export var pawnState:int = STATE_NORMAL
@onready var state:DollControllerState = stateNormal

@onready var combatMovePlayer: CombatMovePlayer = %CombatMovePlayer

var rareUpdateTimer:float = 0.0
var veryRareUpdateTimer:float = 0.0
var combatTimer:float = 0.0
var howLongOut:float = 0.0 # How long is the pawn out there

var itemUseContextSelf:ItemUseContext

func _ready() -> void:
	registerSpread()
	combatMovePlayer.setPawn(self)
	
	poseHandler = PawnPoseHandler.new()
	poseHandler.setPawn(self)
	
	mood = MoodHandler.new()
	mood.setPawn(self)
	
	pawnActionContext = PawnActionContext.new()
	pawnActionContext.pawn = self
	pawn_interactor.setPawn(self)
	
	submission = SubmissionHandler.new()
	submission.setPawn(self)
	
	ai = PawnAI.new()
	ai.setPawn(self)
	
	combatAI = CombatPawnAI.new()
	combatAI.setPawn(self)
	
	rareUpdateTimer = RNG.randfRange(0.0, 1.0)
	
	#print(sayArrayToText([
		#[SayType.Speech, "Hello."],
		#[SayType.Speech, "World."],
		#[SayType.Action, "Rubs paws"],
		#[SayType.Action, "Meows"],
		#[SayType.Speech, "Meow meow."],
		#[SayType.Speech, "Meow meow."],
	#]))
	#print(parseMeTextToArray("meows and purrs \"Hello world\" Nya"))
	#print(parseMeTextToArray("meows and purrs\naa\"Hello world\"\nNya"))
	#print(parseSayTextToArray("Hello *nuzzles you* uwu, meow meow *meows a lot*"))

func getCharacter() -> BaseCharacter:
	if(!character):
		if(GM.characterRegistry):
			character = GM.characterRegistry.getCharacter(id)
			if(character):
				inventory = character.inventory
	return character

func getID() -> String:
	return id

func getCharID() -> String:
	return id

func getDoll() -> DollController:
	return doll

func shouldDollBeSpawned() -> bool:
	#for playerID in Network.players:
		#var info:NetworkPlayerInfo = Network.players[playerID]
		#if(info.charID == id):
			#return true
	if(GM.pawnRegistry.shouldPawnDollBeSpawned(self)):
		return true
	return false

var despawnTimer:float = 0.0
func _process(_delta: float) -> void:
	#if(is_queued_for_deletion()): #HACK fixes a crash when hosting with NORAY, dunno
	#	return
	if(Network.isServer()):
		var shouldBeSpawned:bool = shouldDollBeSpawned()
		if(shouldBeSpawned):
			despawnTimer = 0.0
		else:
			despawnTimer += _delta
		
		if(isDollSpawned()):
			position = doll.position
			rotation = doll.model_root.rotation
			
			if(!shouldBeSpawned && despawnTimer > DOLL_DESPAWN_TIME): # || RNG.chance(1)
				despawnDoll()
		else:
			if(shouldBeSpawned): # && RNG.chance(1)
				spawnDoll()
	
	$MeshInstance3D.visible = !isDollSpawned()
	GM.pawnRegistry.checkPawnSparseGrid(self)

func registerSpread() -> void:
	LoadSpreader.register(self)
	
func processScheduled(_dt:float, _key:int):
	#if(!isControlledByUs()):
	#	if(isDollSpawned()):
	#		getDoll().reset_input()
	updateDelayedActionCache()
	if(Network.isServer()):
		ai.processAI(_dt)
	calcHoverTextProgressBarInfo()
	processPoseSpot()
	
	combatMovePlayer.processCombatPlayer(_dt)
	
	if(isControlledByAnyPlayer()):
		var theDoll := getDoll()
		navigation_agent_3d.velocity = theDoll.velocity if theDoll else Vector3.ZERO
		#if(navigation_agent_3d.avoidance_enabled):
		#	navigation_agent_3d.avoidance_enabled = false
	else:
		var theDir := (navigation_agent_3d.get_next_path_position() - global_position) if !navigation_agent_3d.is_navigation_finished() else Vector3.ZERO
		var theDirLen:float = theDir.length()
		if(theDirLen > 1.0):
			theDir /= theDirLen
		navigation_agent_3d.velocity = theDir*3.0#getDoll().velocity
		#if(!navigation_agent_3d.avoidance_enabled):
		#	navigation_agent_3d.avoidance_enabled = true
	#DebugDraw.draw_line_3d(global_position, global_position+safeNavAgentVelocity, Color.GREEN)

# Called roughly 4-5 times a second from inside the pawn registry
func processSemiOften(_dt:float):
	rareUpdateTimer -= _dt
	if(rareUpdateTimer <= 0.0):
		rareUpdateTimer = 1.0
		processRare(rareUpdateTimer)
	
	veryRareUpdateTimer -= _dt
	if(veryRareUpdateTimer <= 0.0):
		veryRareUpdateTimer = RNG.randfRange(9.0, 11.0)
		processVeryRare(veryRareUpdateTimer)
	
	submission.processSubmission(_dt)
	poseHandler.process(_dt)
	if(Network.isServer()):
		ai.vision.processVision(_dt)

# Gets called every second or so
func processRare(_dt:float):
	if(Network.isServer()):
		if(inventory):
			inventory.unequipItemsUnableToHaveEquipped()
		cooldowns.processCooldowns(_dt)
		var _isControlledByPC := isControlledByAnyPlayer()
		if(!_isControlledByPC):
			poseHandler.tickAI(_dt)
		combatAI.processRare(_dt)
		if(combatTimer > 0.0):
			if(!isInCombatMode()):
				combatTimer -= _dt
			else:
				combatTimer -= _dt*0.2
	
		interactionUIPawnIDs.clear()
		if(_isControlledByPC && interaction):
			for thePawn in interaction.pawnToRole:
				if(self == thePawn):
					continue
				interactionUIPawnIDs.append(thePawn.getID())
	
		ai.processRare(_dt)
	
	poseHandler.processRare(_dt)

# Gets called every 10 seconds or so (random between 9.0 and 11.0)
func processVeryRare(_dt:float):
	mood.processRare(_dt)
	howLongOut += _dt
	if(Network.isServer()):
		ai.processVeryRare(_dt)

func processPoseSpot():
	var thePoseSpot:PoseSpot = getPoseSpot()
	if(!thePoseSpot):
		return
	var globPos := thePoseSpot.global_position
	var globRot := thePoseSpot.global_rotation
	global_position = globPos
	global_rotation.y = globRot.y
	var theDoll := getDoll()
	if(theDoll):
		theDoll.global_position = globPos
		theDoll.model_root.global_rotation = globRot
		theDoll.targetLookDir = globRot
		theDoll.velocity = Vector3(0.0, 0.0, 0.0)
	#move_and_slide()

func goDirLocal(_dir:Vector2, _delta:float, _shouldRun:bool):
	if(!isDollSpawned()):
		return # Make this work?
	var theDoll := getDoll()
	var theRot := theDoll.getBodyRotationGlobalBasis()
	var dirToGo := theRot * Vector3(_dir.x, 0.0, _dir.y)
	theDoll.doll_controls.move_direction = dirToGo.normalized()
	theDoll.doll_controls.move_direction_no_y = theDoll.doll_controls.move_direction
	theDoll.doll_controls.move_direction_no_y.y = 0.0
	theDoll.doll_controls.move_direction_no_y = theDoll.doll_controls.move_direction_no_y.normalized()
	theDoll.doll_controls.sprint_isdown = _shouldRun
	theDoll.doll_controls.input_dir = _dir*Vector2(1.0, -1.0)

func goTowardsRaw(_pos:Vector3, _delta: float, shouldRun:bool):
	if(!isDollSpawned()):
		if(getState() == STATE_SITTING):
			return
		var dirToGo:Vector3 = (_pos - global_position)
		if(dirToGo.length_squared() < 0.01):
			global_position = _pos
			return
		global_position += dirToGo.limit_length(_delta*(3.0 if !shouldRun else 5.0))
		return
	else:
		var theDoll := getDoll()
		var dirToGo:Vector3 = (_pos - global_position)
		#if(dirToGo.length_squared() < 5.0):
		#	theDoll.doll_controls.move_direction = Vector3(0.0, 0.0, 0.0)
		#	theDoll.doll_controls.move_direction_no_y = Vector3(0.0, 0.0, 0.0)
		#	return
		theDoll.doll_controls.move_direction = dirToGo.normalized()
		theDoll.doll_controls.move_direction_no_y = theDoll.doll_controls.move_direction
		theDoll.doll_controls.move_direction_no_y.y = 0.0
		theDoll.doll_controls.move_direction_no_y = theDoll.doll_controls.move_direction_no_y.normalized()
		theDoll.doll_controls.sprint_isdown = shouldRun

func isDollSpawned() -> bool:
	return !!doll

func spawnDoll():
	if(!Network.isServer()):
		return
	if(doll):
		#assert(false, "Doll already spawned")
		return
	GM.dollHolder.createDollControllerForPawn(self)
	#var newDoll: = GM.dollHolder.createDollControllerForPawn(self)
	#newDoll.tree_exiting.connect(dollOnDelete)
	#doll_node.setNode(newDoll)

func notifyDollChanged(_doll:DollController):
	var theOldDoll:DollController = doll
	if(doll):
		Log.Print("Doll despawned for "+getCharID())
		dollDespawned.emit(doll)
	doll = _doll
	if(doll):
		Log.Print("Doll spawned for "+getCharID())
		doll.updatePoseSpot()
		dollSpawned.emit(doll)
	dollSwitched.emit(doll, theOldDoll)

func despawnDoll():
	if(!doll):
		#assert(false, "Doll doesn't exist")
		return
	GM.dollHolder.deleteDoll(doll)
	#doll_node.setNode(null)

#func dollOnDelete():
#	doll_node.setNode(null)

func isControlledByUs() -> bool:
	var myInfo:NetworkPlayerInfo = Network.getMyPlayerInfo()
	if(!myInfo):
		return false
	return myInfo.charID == id

func isControlledByAnyPlayer() -> bool:
	return Network.getPlayerIDWhoControls(id) >= 0

func getBuffsHolder() -> BuffsHolder:
	var theCharacter := getCharacter()
	if(!theCharacter):
		return null
	return theCharacter.buffsHolder

func saveNetworkData() -> Bins:
	return Bins.saveStartEnd([
		Bins.Var, position,
		Bins.U8, pawnState,
		Bins.BINS, poseHandler.saveNetworkData(),
	])

func loadNetworkData(_data:Bins):
	_data.loadStart()
	position = _data.readVar()
	pawnState = _data.readU8()
	state = states[pawnState] if states.has(pawnState) else stateEmpty
	poseHandler.loadNetworkData(_data.readBins())
	_data.endLoad()

func saveData() -> Dictionary:
	return {
		pos = position,
		ang = rotation.y,
		state = pawnState,
		poseHandler = poseHandler.saveData(),
		cds = cooldowns.saveData(),
		ct = combatTimer,
		hlo = howLongOut,
		
		sub = submission.saveData(), # late load needed
		mood = mood.saveData(), # late
		comai = combatAI.saveData(), # late
		ai = ai.saveData(), # late
	}

func loadData(_data:Dictionary):
	position = SAVE.loadVar(_data, "pos", position)
	rotation.y = SAVE.loadVar(_data, "ang", 0.0)
	combatTimer = SAVE.loadVar(_data, "ct", 0.0)
	pawnState = SAVE.loadVar(_data, "state", STATE_NORMAL)
	state = states[pawnState] if states.has(pawnState) else stateEmpty
	poseHandler.loadData(SAVE.loadVar(_data, "poseHandler", {}))
	cooldowns.loadData(SAVE.loadVar(_data, "cds", {}))
	howLongOut = SAVE.loadFloat(_data, "hlo")
	
	rareUpdateTimer = RNG.randfRange(0.0, 1.0)
	veryRareUpdateTimer = RNG.randfRange(9.0, 11.0)

# If the thing includes finding other pawns or being inside a scene tree, gotta do it here
func loadDataLate(_data:Dictionary):
	#pawn_interactor.forceUpdateArea() # Doesn't do anything
	submission.loadData(SAVE.loadVar(_data, "sub", {}))
	mood.loadData(SAVE.loadVar(_data, "mood", {}))
	combatAI.loadData(SAVE.loadDict(_data, "comai"))
	ai.loadData(SAVE.loadDict(_data, "ai"))
	
	GM.pawnRegistry.checkPawnSparseGrid(self)

#var tempDoll
#var oldDoll
#func _on_doll_node_on_node_changed(newNode: Variant) -> void:
#	#var tempDoll = doll
#	doll = newNode
#	
#	if(!tempDoll && doll):
#		tempDoll = doll
#		Log.Print("Doll spawned for "+getCharID())
#		doll.updatePoseSpot()
#		dollSpawned.emit(doll)
#	elif(tempDoll && !doll):
#		tempDoll = null
#		Log.Print("Doll despawned for "+getCharID())
#		dollDespawned.emit(tempDoll)
#	if(doll != oldDoll):
#		dollSwitched.emit(doll, oldDoll)
#		oldDoll = doll

#func _on_sit_node_on_node_changed(newNode: Variant) -> void:
	#poseSpot = newNode
	# # Notify doll
	#var theDoll:=getDoll()
	#if(theDoll):
		#theDoll.updatePoseSpot()
#
#func setPoseSpot(newPoseSpot:PoseSpot):
	#if(Network.isClient()):
		#assert(false, "Client trying to set pose spot. Only server should do it")
		#return
	#sit_node.setNode(newPoseSpot)

func getPoseSpot() -> PoseSpot:
	return GM.sitManager.getSeatOfPawn(self)

func _exit_tree() -> void:
	GM.sitManager.handleDeletionOfPawn(self)
	#if(Network.isServer()):
	#	if(doll):
	#		despawnDoll()

func canSit() -> bool:
	return !GM.sitManager.isSitting(self)

## Called by sit manager
func onSeatChange(_newSpot:PoseSpot):
	var theDoll := getDoll()
	if(theDoll):
		theDoll.onSeatChange(_newSpot)
	
	if(Network.isServer()):
		if(!_newSpot):
			if(getState() == STATE_SITTING):
				setState(STATE_NORMAL)
		else:
			setState(STATE_SITTING)

func teleportToNextPathPosition() -> bool:
	return ai.teleportToNextPathPosition()

func getNavAgent() -> NavigationAgent3D:
	return navigation_agent_3d

var safeNavAgentVelocity:Vector3
func _on_navigation_agent_3d_velocity_computed(safe_velocity: Vector3) -> void:
	safeNavAgentVelocity = safe_velocity

func getNavAgentNextPathPosAvoidance() -> Vector3:
	if(!navigation_agent_3d.avoidance_enabled):
		return navigation_agent_3d.get_next_path_position()
	else:
		return global_position + safeNavAgentVelocity*10.0

func getSaveNavAgentVelocity() -> Vector3:
	return safeNavAgentVelocity

func getAI() -> PawnAI:
	return ai

func hasInteraction() -> bool:
	return interaction != null

func canStartTalkAtAll() -> bool:
	if(hasInteraction()):
		return false
	if(isDoingSomething() || isDoingSex()):
		return false
	if(isDefeated() || isCollapsed()):
		return false
	if(isInCombat()):
		return false
	return true

func isTalkingWithAsStarter(_target:CharacterPawn) -> bool:
	if(!interaction || interaction.id != "Talking" || interaction.getPawn(interaction.ROLE_MAIN) != self || interaction.getPawn(interaction.ROLE_TARGET) != _target):
		return false
	return true

func isTalkingWithAsReactor(_target:CharacterPawn) -> bool:
	if(!interaction || interaction.id != "Talking" || interaction.getPawn(interaction.ROLE_MAIN) != _target || interaction.getPawn(interaction.ROLE_TARGET) != self):
		return false
	return true

func isTalkingWith(_target:CharacterPawn) -> bool:
	return isTalkingWithAsStarter(_target) || isTalkingWithAsReactor(_target)

func canStartTalkWith(_target:CharacterPawn) -> bool:
	if(!canStartTalkAtAll() || !_target.canStartTalkAtAll()):
		return false
	if(submission.isObeyingPawn(_target)): # If we're dominated, we can't talk with our dom
		return false
	#if(isDoingSomething() && is)
	#if(combatAI.hasEnemies()):
	#	return false
	return true

func getInteraction() -> InteractionBase:
	return interaction

func setInteraction(_int:InteractionBase):
	var oldInteraction := interaction
	interaction = _int
	
	if(oldInteraction != interaction && ai):
		ai.onInteractionChange(interaction)

static func sayArrayToText(theStuff:Array) -> String:
	var result:String = ""
	for stuffEntry in theStuff:
		var entryType:int = stuffEntry[0]
		
		if(!result.is_empty()):
			result += " "
		
		if(entryType == SayType.Speech):
			result += stuffEntry[1]
		if(entryType == SayType.Action):
			result += "*"+stuffEntry[1]+"*"
			
	return result

static func sayArrayToMeText(theStuff:Array) -> String:
	var result:String = ""
	for stuffEntry in theStuff:
		var entryType:int = stuffEntry[0]
		
		if(!result.is_empty()):
			result += " "
		
		if(entryType == SayType.Speech):
			result += "\""+stuffEntry[1]+"\""
		if(entryType == SayType.Action):
			result += stuffEntry[1]
			
	return result

static func sayArrayToChatTextSmart(charName:String, theStuff:Array) -> String:
	if(theStuff.is_empty()):
		return ""
	var firstType:Array = theStuff.front()
	if(firstType[0] == SayType.Speech):
		return charName+": "+sayArrayToText(theStuff)
	elif(firstType[0] == SayType.Action):
		return charName+" "+sayArrayToMeText(theStuff)
	else:
		return "error?"

static func parseMeTextToArray(_theText:String) -> Array:
	var result:Array = []
	
	var curText:String = ""
	var curToken:int = SayType.Action
	
	for theLetter in _theText:
		if(theLetter == "\""):
			if(curText != ""):
				result.append([curToken, curText.strip_edges()])
				curText = ""
			if(curToken == SayType.Action):
				curToken = SayType.Speech
			else:
				curToken = SayType.Action
		else:
			curText += theLetter
	
	if(curText != ""):
		result.append([curToken, curText.strip_edges()])
		curText = ""
	
	return result

static func parseSayTextToArray(_theText:String) -> Array:
	var result:Array = []
	
	var curText:String = ""
	var curToken:int = SayType.Speech
	
	for theLetter in _theText:
		if(theLetter == "*"):
			if(curText != ""):
				result.append([curToken, curText.strip_edges()])
				curText = ""
			if(curToken == SayType.Action):
				curToken = SayType.Speech
			else:
				curToken = SayType.Action
		else:
			curText += theLetter
	
	if(curText != ""):
		result.append([curToken, curText.strip_edges()])
		curText = ""
	
	return result

static func getStuffTalkLen(stuff:Array) -> float:
	var result:float = 0.0
	for stuffEntry in stuff:
		#TODO: Make this depend on amount of speech
		if(stuffEntry[0] == SayType.Speech):
			result = 3.0
	return result

func clearSay():
	GM.pawnRegistry.clearSay(self)

func clearSayLocal():
	if(isDollSpawned()):
		getDoll().clearSayLocal()

func sayAdvanced(stuff:Array):
	GM.pawnRegistry.sayAdvanced(self, stuff)

func say(_text:String):
	sayAdvanced(parseSayTextToArray(_text))

func emote(_text:String):
	sayAdvanced(parseMeTextToArray(_text))

func sayAdvancedLocal(stuff:Array):
	# Spread this to nearby dolls to hear?
	#var theText:String = sayArrayToText(stuff)
	
	#if(isDollSpawned()):
		#var theDoll := getDoll()
		
		# Hover text maybe should happen in hear
		# But if the pc isn't controlling a doll, we do it here
		#theDoll.addHoverText(theText)
	
	if(isDollSpawned()):
		var theSpeechTime:float = getStuffTalkLen(stuff)
		if(theSpeechTime > 0.0):
			getDoll().getDoll().doFaceTalkAnim(theSpeechTime)
	
	var nearbyPawns := GM.pawnRegistry.getPawnsNear(global_position, 20.0)
	for theOtherPawn in nearbyPawns:
		#if(theOtherPawn == self):
		#	continue
		theOtherPawn.hearAdvanced(self, stuff, 20.0)
		#theOtherPawn.addHoverText("I HEAR!")

func hearAdvanced(otherPawn:CharacterPawn, stuff:Array, _sayDist:float = -1.0):
	if(isControlledByUs()):
		var theColor:Color = Color.WHITE
		if(_sayDist > 3.0):
			var ourDist:float = global_position.distance_to(otherPawn.global_position)
			var theFactor:float = clampf(ourDist/_sayDist, 0.0, 1.0)
			theColor = Color.WHITE.lerp(Color(0.187, 0.187, 0.187, 1.0), theFactor)
		
		sendToChatLocal(sayArrayToChatTextSmart(otherPawn.getCharacter().getName(), stuff), theColor)
		var theText:String = sayArrayToText(stuff)
		#otherPawn.addHoverText(theText)
		otherPawn.sayHoverText(theText)

func sendToChat(rawText:String, _color:Color = Color.WHITE):
	if(isControlledByUs()):
		GameChat.addChat(rawText, _color)
		return
	if(!Network.isServer() || !isControlledByAnyPlayer()):
		return
	var thePlayer:NetworkPlayerInfo = Network.getPlayerInfoControllingCharID(getID())
	if(!thePlayer):
		return
	thePlayer.sendToChat(rawText, _color)

func sendToChatLocal(rawText:String, _color:Color = Color.WHITE):
	if(isControlledByUs()):
		GameChat.addChat(rawText, _color)

func addHoverText(_text:String):
	if(isDollSpawned()):
		var theDoll := getDoll()
		theDoll.addHoverText(_text)

func sayHoverText(_text:String):
	if(isDollSpawned()):
		var theDoll := getDoll()
		theDoll.sayHoverText(_text)

func interruptSay(_text:String = "- ugh.."):
	if(isDollSpawned()):
		var theDoll := getDoll()
		theDoll.interruptSay(_text)
		
		if(Network.isServerNotSingleplayer()):
			Network.rpcClients(interruptSay_RPC.bind(_text))

@rpc("authority", "call_remote", "reliable")
func interruptSay_RPC(_text:String = "- ugh.."):
	interruptSay(_text)

func addSmallText(_text:String, _color:Color = Color.WHITE):
	if(isDollSpawned()):
		var theDoll := getDoll()
		theDoll.addSmallText(_text, _color)
		
		if(Network.isServerNotSingleplayer()):
			Network.rpcClients(addSmallText_RPC.bind(_text, _color))

@rpc("authority", "call_remote", "reliable")
func addSmallText_RPC(_text:String, _color:Color = Color.WHITE):
	addSmallText(_text, _color)

func playGesture(_gestureID:String):
	if(isDollSpawned()):
		var theDoll := getDoll()
		GM.dollHolder.playGesture(theDoll, _gestureID)

func teleport(_globalPos:Vector3, _resetSpeed:bool = true):
	if(isStandingOrCanGetUpEasily()):
		getUpFromSittingOnSomething()
	global_position = _globalPos
	var theDoll := getDoll()
	if(theDoll):
		theDoll.global_position = _globalPos
		if(_resetSpeed):
			theDoll.velocity = Vector3.ZERO
	
	# Teleport all of our leashed pawns with us. Janky but whatever
	teleportLeashedToUs(_resetSpeed)

func teleportLeashedToUs(_resetSpeed:bool = true):
	var theLeashers := GM.main.leash_system.getAllLeashesOfSourceNode(self)
	for theLeashInstance:LeashInstance in theLeashers:
		if(theLeashInstance.isTargetAPawn()):
			theLeashInstance.getTargetPawn().teleport(global_position, _resetSpeed)

func teleportToLeasher() -> bool:
	if(!isLeashedByAnyone()):
		return false
	var theLeashers := GM.main.leash_system.getAllLeashesOfTargetNode(self)
	for theLeashInstance:LeashInstance in theLeashers:
		if(theLeashInstance.isSourceAPawn()):
			teleport(theLeashInstance.getSourcePawn().global_position)
			return true
	return false

func isSittingOn(_node:Node3D) -> bool:
	var theSeat := GM.sitManager.getSeatOfPawn(self)
	if(!theSeat):
		return false
	return theSeat.getHandler() == _node

func isSittingSomewhere() -> bool:
	var theSeat := GM.sitManager.getSeatOfPawn(self)
	if(!theSeat):
		return false
	return !!theSeat.getHandler()

func getSitPropHandler() -> PropHandlerBase:
	var theSeat := GM.sitManager.getSeatOfPawn(self)
	if(!theSeat):
		return null
	var theProp := theSeat.getHandler()
	if(!theProp || !(theProp is PropHandlerBase)):
		return null
	return theProp

func getName() -> String:
	return getCharacter().getName()

func getFullName() -> String:
	return getCharacter().getFullName()

func getLastName() -> String:
	return getCharacter().getLastName()

func getState() -> int:
	return pawnState

func setState(_state:int, _args:Array = [], _forceSet:bool = false):
	if(!_forceSet && pawnState == _state):
		return
	var oldPawnState := pawnState
	pawnState = _state
	state = states[_state] if states.has(_state) else stateEmpty
	
	var theDoll := getDoll()
	if(theDoll):
		state.onStart(theDoll, _args, oldPawnState)
	else:
		state.onStartOnlyPawn(_args, oldPawnState)
	
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(setState_RPC.bind(_state))

@rpc("authority", "call_remote", "reliable")
func setState_RPC(_state:int):
	setState(_state)

func canDoCombatMoves() -> bool:
	return state.canDoCombatMoves()

func activateCombatTrigger(_act:int):
	pass

func askActivateCombatTrigger(_act:int):
	if(Network.isClient()):
		askActivateCombatTrigger_SERVERRPC.rpc_id(1, _act)
	else:
		activateCombatTrigger(_act)

@rpc("any_peer", "call_remote", "reliable")
func askActivateCombatTrigger_SERVERRPC(_act:int):
	# Check that the client is actually controlling this pawn
	var theInfo := Network.getRPCPlayerInfo()
	if(!theInfo || (theInfo.charID != getCharID())):
		return
	activateCombatTrigger(_act)

func getCombatMovePlayer() -> CombatMovePlayer:
	return combatMovePlayer

func doCoupleAnim(_animation:String):
	var theDoll := getDoll()
	if(theDoll):
		theDoll.doCoupleAnimLocal(_animation)
		if(Network.isServerNotSingleplayer()):
			Network.rpcClients(doCoupleAnim_RPC.bind(_animation))

@rpc("authority", "call_remote", "reliable")
func doCoupleAnim_RPC(_animation:String):
	doCoupleAnim(_animation)

func doCombatAnim(_animation:String, _ignoreChecks:bool = false):
	if(!_ignoreChecks && !state.canDoCombatMoves()):
		return
	
	#Log.Print("DOING COMBAT ANIM: "+_animation)
	
	var theDoll := getDoll()
	if(theDoll):
		theDoll.doCombatAnimLocal(_animation)
		
		if(_animation == "CollapseFromCombat"):
			Audio.playSound3D(theDoll, preload("res://Sounds/Combat/Fall/FallRandom.tres"))
			#theSound.volume_db = -5.0
	
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(doCombatAnim_RPC.bind(_animation, _ignoreChecks))
	
@rpc("authority", "call_remote", "reliable")
func doCombatAnim_RPC(_animation:String, _ignoreChecks:bool = false):
	doCombatAnim(_animation, _ignoreChecks)

func doDodgeAnim(_dir:Vector2, _animation:String = "dodge"):
	if(!state.canDoCombatMoves()):
		return
	
	#Log.Print("DOING DODGE ANIM: "+str(_dir))
	
	var theDoll := getDoll()
	if(theDoll):
		theDoll.doDodgeAnimLocal(_dir, _animation)
	
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(doDodgeAnim_RPC.bind(_dir, _animation))
	
@rpc("authority", "call_remote", "reliable")
func doDodgeAnim_RPC(_dir:Vector2, _animation:String):
	doDodgeAnim(_dir, _animation)

func getNearbyPawnInteractors() -> Array[PawnInteractor]:
	return pawn_interactor.nearbyPawns

func getNearbyPawns() -> Array[CharacterPawn]:
	var result:Array[CharacterPawn] = []
	for theInteractor in pawn_interactor.nearbyPawns:
		result.append(theInteractor.pawn)
	return result

func getGlobalPos() -> Vector3:
	if(doll):
		var chestPos:Vector3 = doll.getBodySkeleton().chest_bone_attachment.global_position
		chestPos.y = doll.global_position.y
		return chestPos#doll.global_position
	return global_position

func getGlobalChestPos() -> Vector3:
	if(doll):
		return doll.getBodySkeleton().chest_bone_attachment.global_position
	return global_position + Vector3(0.0, 1.0, 0.0)

func getYRotation() -> float:
	if(doll):
		return doll.getYRotation()
	return global_rotation.y

func getYRotationHead() -> float:
	if(doll):
		return doll.getYRotationHead()
	return global_rotation.y

func getEyesPosition() -> Vector3:
	if(doll):
		return doll.getEyesPosition()
	return global_position+Vector3(0.0, 1.0, 0.0)

func getEyesNode() -> Node3D:
	if(doll):
		return doll.getBodySkeleton().vision_eyes
	return null

func processHit(_attackContext:AttackContext) -> int:
	return state.processHit(_attackContext)

func isDefeated() -> bool:
	return pawnState == STATE_DEFEATED

func isCollapsed() -> bool:
	return pawnState == STATE_COLLAPSED

func isInCombatMode() -> bool:
	return pawnState == STATE_COMBAT

func isDoingACoupleAnimation() -> bool:
	return pawnState == STATE_COUPLE

func calculateCombatVulnerability() -> float:
	return state.calculateCombatVulnerability()

func sendFlying(_vel:Vector3, _upVelocity:float, _ignoreImmunity:bool = false):
	if(!_ignoreImmunity && combatMovePlayer.hasStaggerImmunity()):
		return
	var theDoll := getDoll()
	if(theDoll):
		_vel.y += _upVelocity
		theDoll.addKnockback(_vel)
	
	if(isDefeated()):
		return
	if(state.canCollapse()):
		setState(STATE_COLLAPSED)

func doStagger(_ignoreImmunity:bool = false):
	if(!state.canCollapse()):
		return
	if(isCollapsed() || isDefeated()):
		return
	if(!_ignoreImmunity && combatMovePlayer.hasStaggerImmunity()):
		return
	combatMovePlayer.doStagger()

func canGetUpFromPropIfNeedTo() -> bool:
	var curPoseSpot := GM.sitManager.getSeatOfPawn(self)
	if(!curPoseSpot):
		return true
	var theHandler := curPoseSpot.getHandler()
	if(theHandler is PropHandlerBase):
		var ourSlot:String = theHandler.getSlotOfPawn(self)
		if(ourSlot.is_empty()):
			return false
		
		if(theHandler.canGetUpFromSlot(ourSlot)):
			return true
	return false

## Returns true if we're not sitting anywhere OR if we have gotten up
func getUpFromPropIfNeedToAndCan() -> bool:
	var curPoseSpot := GM.sitManager.getSeatOfPawn(self)
	if(!curPoseSpot):
		return true
	var theHandler := curPoseSpot.getHandler()
	if(theHandler is PropHandlerBase):
		var ourSlot:String = theHandler.getSlotOfPawn(self)
		if(ourSlot.is_empty()):
			return false
		
		if(!theHandler.canGetUpFromSlot(ourSlot)):
			return false
		# Replace with a SitProp action?
		#theHandler.setSitter(ourSlot, null)
		var _doAct := doInteractEntryDo(InteractEntryDo.create(
			"SitProp", [ourSlot],
		), theHandler)
		if(!GM.sitManager.getSeatOfPawn(self)):
			return true
	return false

func canBeDefeated() -> bool:
	if(isDefeated()):
		return false
	if(isDoingSex() || isDoingACoupleAnimation()):
		return false
	if(!canGetUpFromPropIfNeedTo()):
		return false
	
	return state.canBeDefeated()

func makeDefeated(_cause:DefeatCause = null) -> bool:
	if(!canBeDefeated()):
		return false
	if(!getUpFromPropIfNeedToAndCan()):
		return false
	if(!_cause):
		_cause = DefeatCause.makeGeneric(self)
	
	setState(STATE_DEFEATED)
	ai.onDefeated(_cause)
	combatAI.onDefeated(_cause)
	return true
	
func makeDefeatedFromAttack(_attackContext:AttackContext) -> bool:
	return makeDefeated(DefeatCause.makeFromAttack(_attackContext))

func canRecoverFromDefeat() -> bool:
	if(!isDefeated()):
		return false
	if(interaction && !interaction.isPawnAllowedToRecoverFromDefeat(self)):
		return false
	return combatMovePlayer.canRecoverFromDefeat()

func canBeHelpedToRecoverFromDefeat(_otherPawn:CharacterPawn) -> bool:
	if(_otherPawn):
		var theBuffsHolder:BuffsHolder = _otherPawn.getBuffsHolder()
		if(theBuffsHolder.hasBoundArms() || theBuffsHolder.hasBlockedHands()):
			return false
	if(!isDefeated()):
		return false
	return true

func getDefeatRecoveryTime() -> float:
	return combatMovePlayer.defeatRecovery

func recoverFromDefeat() -> bool:
	if(!isDefeated()):
		return false
	doCombatAnim("CollapseToCombat", true)
	setState(CharacterPawn.STATE_NORMAL)
	#getCharacter().charState.setPain(0.0)
	combatMovePlayer.makeNoMove(0.8)
	combatMovePlayer.makeNoAttack(0.8)
	return true

func recoverFromCollapse() -> bool:
	if(!isCollapsed()):
		return false
	doCombatAnim("CollapseToCombat", true)
	setState(CharacterPawn.STATE_COMBAT)
	#getCharacter().charState.setPain(0.0)
	combatMovePlayer.makeNoMove(0.8)
	combatMovePlayer.makeNoAttack(0.8)
	combatMovePlayer.giveStaggerImmunity(1.5)
	return true

func canEnterCombatMode() -> bool:
	if(getState() == STATE_NORMAL):
		return true
	return false

func canExitCombatMode() -> bool:
	if(getState() == STATE_COMBAT):
		return true
	return false

func enterCombatMode() -> bool:
	if(!canEnterCombatMode()):
		return false
	setState(STATE_COMBAT)
	return true
	
func exitCombatMode() -> bool:
	if(!canExitCombatMode()):
		return false
	setState(STATE_NORMAL)
	return true

func rotateTowards(_pos:Vector3):
	var theDir := _pos - global_position
	var theBasis := Basis.looking_at(theDir, Vector3.UP)
	#var theRot := theBasis.get_rotation_quaternion()
	var theDoll := getDoll()
	if(theDoll):
		theDoll.targetLookDir = theDir
		#theDoll.camera_rotation = theRot
		#var someBasis := Basis(theDoll.camera_rotation)
		#theDoll.camera_rotation_no_y = Basis(someBasis.x, Vector3.UP, someBasis.z).get_rotation_quaternion()
	global_basis = theBasis

func isBlocking() -> bool:
	return combatMovePlayer.isBlocking()

func onNearbyPawnStartMove(_otherPawn:CharacterPawn, _someMove:CombatMoveBase):
	if(isControlledByAnyPlayer()):
		return
	combatAI.onNearbyPawnStartMove(_otherPawn, _someMove)

func canMove() -> bool:
	if(!combatMovePlayer.canMove()):
		return false
	if(isCollapsed() || isDefeated()):
		return false
	
	return true

func canBlock() -> bool:
	return combatMovePlayer.canBlock()

func canDoFakeCombat() -> bool:
	if(!state.canDoCombatMoves()):
		return false
	if(combatMovePlayer.isDoingAMove()):
		return false
	if(combatMovePlayer.noAttackTimer > 0.0):
		return false
	if(combatMovePlayer.isExhausted()):
		return false
	return true

func addStatusEffect(_effectID:String, _seconds:float = -9999.9):
	var theChar:BaseCharacter = getCharacter()
	if(theChar):
		theChar.addStatusEffect(_effectID, _seconds)

func hasStatusEffect(_effectID:String) -> bool:
	var theChar:BaseCharacter = getCharacter()
	if(!theChar):
		return false
	return theChar.hasStatusEffect(_effectID)

func addAnnoyance(_otherPawn:CharacterPawn, _annoy:float, _showText:bool = true):
	if(!_otherPawn):
		return
	GM.main.relationshipSystem.addAnnoyance(getCharID(), _otherPawn.getCharID(), _annoy)
	if(_showText):
		#addSmallText("Annoyance+", Color.RED)
		showValueChange("Annoyance", _annoy, 1.0, Color.RED, Color.GREEN)
	#addSmallText("Love+", Color.GREEN)

## Returns true if the other pawn was added as our enemy
func addAnnoyanceOrAddEnemy(_otherPawn:CharacterPawn, _annoy:float, _showText:bool = true, _enemyType:int = CombatPawnAI.ENEMY_GENERIC) -> bool:
	addAnnoyance(_otherPawn, _annoy, _showText)
	if(getAnnoyance(_otherPawn) >= 1.0 && combatAI.addEnemy(_otherPawn, _enemyType)):
		return true
	return false

# Returns the addEnemy's second argument. If <= 0, no attack
func shouldAddEnemyOnSight(_otherPawn:CharacterPawn) -> int:
	#if(true):
	#	return CombatPawnAI.ENEMY_GENERIC
	return -1

func canSeePawn(_otherPawn:CharacterPawn) -> bool:
	return ai.vision.canSeePawn(_otherPawn)

func calculateIsBlind() -> bool:
	var theChar := getCharacter()
	if(!theChar):
		return false
	return theChar.isBlind()

# Pls don't call too often
# Returns {node = score}
func getPossibleLookAtNodes() -> Dictionary[Node3D, float]:
	if(isInCombat()):
		return {}
	var result:Dictionary[Node3D, float]
	
	var _theVision:PawnVision = getVision()
	for thePawn:CharacterPawn in _theVision.getSeePawns():
		if(!thePawn.isDollSpawned()):
			continue
		var theEyesNode := thePawn.getEyesNode()
		if(!theEyesNode):
			continue
		var theScore:float = _theVision.getLookAtScoreGeneric(theEyesNode.global_position)
		if(theScore <= 0.0):
			continue
		result[theEyesNode] = theScore
	return result

func getAnnoyance(_otherPawn:CharacterPawn) -> float:
	if(!_otherPawn):
		return 0.0
	return GM.main.relationshipSystem.getAnnoyance(getCharID(), _otherPawn.getCharID())

func canDoCouplesAnims() -> bool:
	return state.canDoCouplesAnims()

func getGlobalTransform() -> Transform3D:
	return global_transform

func setGlobalTransform(_tr:Transform3D):
	global_transform = _tr
	var theDoll := getDoll()
	if(theDoll):
		theDoll.global_position = _tr.origin
		theDoll.model_root.global_basis = _tr.basis

func getPersonality() -> Personality:
	return getCharacter().personality

func getSocialExhaustion() -> float:
	return getCharacter().getSocialExhaustion()

func addSocialExhaustion(_am:float):
	getCharacter().addSocialExhaustion(_am)

func getMemoryHolder() -> MemoryHolder:
	return getCharacter().memoryHolder

func isStandingOrCanGetUpEasily() -> bool:
	if(!state.isStandingOrCanGetUpEasily()):
		return false
	return true

func isSittingCanGetUpEasily() -> bool:
	if(!isSittingSomewhere()):
		return false
	if(!state.isStandingOrCanGetUpEasily()):
		return false
	return true

func getUpFromSittingOnSomething() -> bool:
	var curPoseSpot := GM.sitManager.getSeatOfPawn(self)
	if(curPoseSpot):
		var theHandler := curPoseSpot.getHandler()
		if(theHandler is PropHandlerBase):
			var ourSlot:String = theHandler.getSlotOfPawn(self)
			if(ourSlot.is_empty()):
				return false
			
			if(!theHandler.canGetUpFromSlot(ourSlot)):
				return false
			
			# Replace with a SitProp action?
			#theHandler.setSitter(ourSlot, null)
			var _doAct := self.doInteractEntryDo(InteractEntryDo.create(
				"SitProp", [ourSlot],
			), theHandler)
			return true
	return false

func getExtraHoverText() -> String:
	var result:Array[String] = []
	
	#var theSubText:String = submission.getHoverText()
	#if(!theSubText.is_empty()):
	#	result.append(theSubText)
	
	return Util.join(result, "\n")

## If true, attacks towards the other pawn will be ignored. Combat AI will also remove it from the enemies
func shouldIgnoreAttackTowards(_otherPawn:CharacterPawn) -> bool:
	if(submission.shouldIgnoreAttacksTowards(_otherPawn)):
		return true
	if(_otherPawn.isDoingACoupleAnimation() || _otherPawn.isDoingSex()):
		return true # No disturbing the fun
	return false

func shouldObey(_otherPawn:CharacterPawn) -> bool:
	if(submission.isObeyingPawn(_otherPawn)):
		return true
	return false

func updateCollisions():
	var theDoll := getDoll()
	if(theDoll):
		theDoll.updateCollisions()

const MEH_THRESHOLD := 0.15
func showValueChange(_text:String, _am:float, _mult:float = 1.0, _colorGood:Color = Color.GREEN, _colorBad:Color = Color.RED, _colorMeh:Color = Color.YELLOW, _mehThreshold:float = MEH_THRESHOLD) -> void:
	var finalVal:float = _am*_mult
	#var theSign := signf(finalVal)
	
	if(absf(_mult) < _mehThreshold || absf(_am) < 0.01):
		addSmallText(_text+"~~", _colorMeh)
		return
	var charAm:int = 1
	if(absf(finalVal) >= 2.5):
		charAm = 3
	elif(absf(finalVal) >= 1.5):
		charAm = 2
	
	if(finalVal > 0.0):
		var theChars:String = "+".repeat(charAm)
		addSmallText(_text+theChars, _colorGood)
	elif(finalVal < 0.0):
		var theChars:String = "-".repeat(charAm)
		addSmallText(_text+theChars, _colorBad)

func sayReaction(_reaction:String, _talkGesture:int = TalkGesture.Chat, _target:CharacterPawn = null, _args:Dictionary[String, Variant] = {}):
	var theContext := ReactionSystem.ReactionContext.new()
	theContext.main = getCharacter()
	theContext.target = _target.getCharacter() if _target else null
	theContext.args = _args
	var theReaction := GM.main.reactionSystem.generateReaction(_reaction, theContext)
	if(!theReaction):
		Log.Printerr("# WRITE ME: "+_reaction+" #")
		sayText("#WRITE_ME: "+_reaction+"#")
		return
	sayText(theReaction.line, _talkGesture)

func sayText(_text:String, _talkGesture:int = TalkGesture.Chat):
	#print(str(_role)+": "+_text)
	sayAdvanced(CharacterPawn.parseSayTextToArray(_text))
	doTalkGesture(_talkGesture)

func doTalkGesture(_talkGesture:int = TalkGesture.Chat):
	if(_talkGesture == TalkGesture.Angry):
		playGesture(RNG.pick([
			DollGesture.FuckOff,
		]))
	elif(_talkGesture == TalkGesture.Chat):
		playGesture(RNG.pick([
			DollGesture.Talking1Hand,
			DollGesture.Talking2Hands,
			DollGesture.HeadGesture,
			DollGesture.HeadGestureShort,
			DollGesture.HeadNod,
			DollGesture.HappyHand,
			DollGesture.LookAway,
		]))

# Only gets called if we're nearby
func onDefeatingAnotherPawn(_defeatedPawn:CharacterPawn, _weDidLastBlow:bool, _friendlyFight:bool, _cause:DefeatCause):
	ai.goalHandler.onDefeatingAnotherPawn(_defeatedPawn, _weDidLastBlow, _friendlyFight, _cause)
	
# Only gets called if we're nearby
func onDefeatedByAnotherPawn(_winnerPawn:CharacterPawn, _theyDidLastBlow:bool, _friendlyFight:bool, _cause:DefeatCause):
	ai.goalHandler.onDefeatedByAnotherPawn(_winnerPawn, _theyDidLastBlow, _friendlyFight, _cause)
	if(_friendlyFight):
		return
	var theCooldown:float = GM.main.relationshipSystem.getActionCooldown(getID(), _winnerPawn.getID(), SocialCooldown.Defeated)/300.0
	GM.main.relationshipSystem.addActionCooldownPawns(self, _winnerPawn, SocialCooldown.Defeated, 300.0)
	GM.main.memorySystem.addMemory(getID(), BadMemories.Defeated, _winnerPawn.getID())
	if(submission.isObeying()): # If we're dominated, we don't lose affection
		return
	addAffection(_winnerPawn, -0.5 / (1.0 + theCooldown))

func addAffection(_otherPawn:CharacterPawn, _am:float, _showMessage:bool = true, _showMessageOtherPawn:bool = true):
	if(!_otherPawn):
		return
	GM.main.relationshipSystem.addAffection(getID(), _otherPawn.getID(), _am)
	if(_showMessage):
		showValueChange("Affection", _am, 1.0, Color.GREEN, Color.RED, Color.YELLOW)
	if(_showMessageOtherPawn):
		_otherPawn.showValueChange("Affection", _am, 1.0, Color.GREEN, Color.RED, Color.YELLOW)

func getAffection(_otherPawn:CharacterPawn) -> float:
	if(!_otherPawn):
		return 0.0
	return GM.main.relationshipSystem.getAffection(getID(), _otherPawn.getID())

func getLust(_otherPawn:CharacterPawn) -> float:
	if(!_otherPawn):
		return 0.0
	return GM.main.relationshipSystem.getLust(getID(), _otherPawn.getID())

func getPowerBalance(_otherPawn:CharacterPawn) -> float:
	if(!_otherPawn):
		return 0.0
	return GM.main.relationshipSystem.getPowerBalance(getID(), _otherPawn.getID())

func addLust(_otherPawn:CharacterPawn, _am:float, _showMessage:bool = true, _showMessageOtherPawn:bool = true):
	if(!_otherPawn):
		return
	GM.main.relationshipSystem.addLust(getID(), _otherPawn.getID(), _am)
	if(_showMessage):
		showValueChange("Lust", _am, 1.0, Color.HOT_PINK, Color.RED, Color.YELLOW)
	if(_showMessageOtherPawn):
		_otherPawn.showValueChange("Lust", _am, 1.0, Color.HOT_PINK, Color.RED, Color.YELLOW)

func addPowerBalance(_otherPawn:CharacterPawn, _am:float, _showMessage:bool = true, _showMessageOtherPawn:bool = true):
	if(!_otherPawn):
		return
	
	GM.main.relationshipSystem.addPowerBalance(getID(), _otherPawn.getID(), _am)
	if(_showMessage):
		showValueChange("Power Balance", _am, 1.0, Color.PURPLE, Color.CYAN, Color.YELLOW)
	if(_showMessageOtherPawn):
		_otherPawn.showValueChange("Power Balance", -_am, 1.0, Color.PURPLE, Color.CYAN, Color.YELLOW)


func playPawnNoise(_noiseType:int, _volumeAdd:float = 0.0, _pitch:float = 1.0, _dist:float = 20.0):
	if(!PawnNoise.NOISE_TYPE_TO_NOISE.has(_noiseType)):
		return
	var theStream:AudioStream = PawnNoise.NOISE_TYPE_TO_NOISE[_noiseType]
	Audio.playSound3DAdvanced(self, theStream, _volumeAdd, _pitch, _dist)
	if(Network.isServerNotSingleplayer()):
		Network.rpcClients(playPawnNoise_RPC.bind(_noiseType, _volumeAdd, _pitch, _dist))

@rpc("authority", "call_remote", "reliable")
func playPawnNoise_RPC(_noiseType:int, _volumeAdd:float, _pitch:float, _dist:float):
	playPawnNoise(_noiseType, _volumeAdd, _pitch, _dist)

func onOrgasmAny():
	var theChar := getCharacter()
	if(theChar):
		theChar.onOrgasmAny()

func onOrgasm(_orgasm:SexOrgasmInfo, _causer:SexParticipantInfo):
	var theChar := getCharacter()
	if(theChar):
		theChar.onOrgasm(_orgasm, _causer)

# ehh. But what do. Called from the social interaction
func notifySocialInteractionEnd(_interaction:InteractionSocialBase, _role:int):
	var theChar := getCharacter()
	if(!theChar):
		return
	theChar.effectsHolder.notifySocialInteractionEnd(_interaction, _role)

func onInteractionEnd(_interaction:InteractionBase, _role:int):
	ai.goalHandler.onInteractionEnd(_interaction, _role)

func onSexEngineResult(_result:SexEngineResult):
	var theChar := getCharacter()
	if(!theChar):
		return
	theChar.effectsHolder.onSexEngineResult(_result)

func onGettingAttackedEnemyAdded(_attacker:CharacterPawn, _changeAffection:bool = true):
	if(!_attacker):
		return
	#ai.goalHandler.addGoal("PunishIfDefeated", [_attacker])
	if(_changeAffection):
		var currentCooldown := GM.main.relationshipSystem.getActionCooldownPawns(self, _attacker, SocialCooldown.Attacked)/300.0
		var theAffectionMult:float = maxf(currentCooldown + 1.0, 1.0)
		var toRemoveAffection:float = -0.5 / theAffectionMult
		addAffection(_attacker, toRemoveAffection)
	GM.main.memorySystem.addMemory(self.getCharID(), "Attacked", _attacker.getCharID())
	GM.main.relationshipSystem.addActionCooldownPawns(self, _attacker, SocialCooldown.Attacked, 300.0)
	addAnnoyance(_attacker, 1.0)

func canStartFight(_otherPawn:CharacterPawn, _playerAlwaysCan:bool = true) -> bool:
	if(!_otherPawn):
		return false
	if(combatAI.canAddEnemy(_otherPawn) || (_playerAlwaysCan && isControlledByAnyPlayer())):
		return true
	return false

func addEnemy(_pawn:CharacterPawn, _type:int = CombatPawnAI.ENEMY_GENERIC) -> CombatPawnAI.ActiveEnemy:
	return combatAI.addEnemy(_pawn, _type)

func notifyOnDelete():
	onPawnDelete.emit()

func getVision() -> PawnVision:
	return ai.vision

func addCooldown(_id:String, _seconds:float):
	cooldowns.addCooldown(_id, _seconds)

func getCooldown(_id:String) -> float:
	return cooldowns.getCooldown(_id)

func hasCooldown(_id:String) -> bool:
	return cooldowns.hasCooldown(_id)

func addCooldownForPawn(_otherPawn:CharacterPawn, _id:String, _seconds:float):
	if(!_otherPawn):
		return
	cooldowns.addCharIDCooldown(_otherPawn.getCharID(), _id, _seconds)

func getCooldownForPawn(_otherPawn:CharacterPawn, _id:String) -> float:
	if(!_otherPawn):
		return 0.0
	return cooldowns.getCharIDCooldown(_otherPawn.getCharID(), _id)

func hasCooldownForPawn(_otherPawn:CharacterPawn, _id:String) -> bool:
	if(!_otherPawn):
		return false
	return cooldowns.hasCharIDCooldown(_otherPawn.getCharID(), _id)

# Fairly slow, use rarely
# Calculates a total score of how many social actions we can do with certain ai tags, used for ai decisions
func getSocialInteractionsTotalScoreBasedOnTags(_targetPawn:CharacterPawn, _actionTags:Dictionary[int, float]) -> float:
	var theSocialContext:SocialInteractionContext = SocialInteractionContext.new()
	theSocialContext.setup(self, _targetPawn)
	
	var result:float = 0.0
	# Somehow only get the interactions that have our needed tags?
	var allTheInteractions := GlobalRegistry.getInteractionsBySocialType(InteractionType.Talking)
	for theInteraction:InteractionBase in allTheInteractions:
		#if(theInteraction is InteractionSocialBase): # Filter based on tags?
		#	var _theirTags := theInteraction.socialIATags
		#	var _haveAny:bool = false
		var theActions := theInteraction.getSocialActions(theSocialContext)
		
		for theAction:InteractionAction in theActions:
			if(theAction.disabled):
				continue
			#if(!theAction.shouldShowAction(theInteraction, self)):
			#	continue
			var theScore:float = theAction.score
			
			var _theirTags:Dictionary[int, float] = theAction.aiTags
			for _ourTag:int in _actionTags:
				if(!_theirTags.has(_ourTag)):
					continue
				theScore += _theirTags[_ourTag]*_actionTags[_ourTag]
			
			theScore *= theAction.chance
			if(theScore > 0.0):
				result += theScore
	return result

func getTraits() -> Array[TraitBase]:
	var theChar:BaseCharacter = getCharacter()
	if(!theChar):
		return []
	return theChar.traitHolder.getTraits()

func getTraitHolder() -> TraitHolder:
	var theChar:BaseCharacter = getCharacter()
	if(!theChar):
		return null
	return theChar.traitHolder

func getTraitValueMult(_traitValue:int) -> float:
	var theTraitHolder:TraitHolder = getTraitHolder()
	if(!theTraitHolder):
		return 1.0
	return theTraitHolder.getTraitValueMult(_traitValue)

func getTraitValueSum(_traitValue:int) -> float:
	var theTraitHolder:TraitHolder = getTraitHolder()
	if(!theTraitHolder):
		return 0.0
	return theTraitHolder.getTraitValueSum(_traitValue)

func hasItemsCanGift() -> bool:
	for theItem:ItemBase in getCharacter().inventory.items:
		if(theItem.canGiftItemAtAll()):
			return true
	return false

func getReactionText(_reaction:String, _target:CharacterPawn = null, _args:Dictionary[String, Variant] = {}) -> String:
	var theContext := ReactionSystem.ReactionContext.new()
	theContext.main = getCharacter()
	theContext.target = _target.getCharacter() if _target else null
	theContext.args = _args
	var theReaction := GM.main.reactionSystem.generateReaction(_reaction, theContext)
	if(!theReaction):
		Log.Printerr("# WRITE ME: "+_reaction+" #")
		return "#WRITE_ME: "+_reaction+"#"
	return theReaction.line








# LEASH STUFF
const LEASH_TYPE_PAWN = 0

@onready var backup_leash_point: LeashPoint = %BackupLeashPoint

var dollLeashPoints:Dictionary[String, DollLeashPoint] = {}
var dollLeashPointsAll:Dictionary[String, Array] = {}
var leashConnections:Array = []

func registerLeashPoint(_dollLeashPoint:DollLeashPoint):
	var theID:String = _dollLeashPoint.leashPointID
	
	if(!dollLeashPointsAll.has(theID)):
		var newAr:Array[DollLeashPoint] = [_dollLeashPoint]
		dollLeashPointsAll[theID] = newAr
	else:
		dollLeashPointsAll[theID].append(_dollLeashPoint)
	
	updateMainLeashPoint(theID)
	
	#if(dollLeashPoints.has(theID)):
		##TODO: PROBABLY REMOVE THIS ERROR?
		#Log.Printerr("A LEASH POINT WITH ID '"+str(theID)+"' WAS ALREADY REGISTERED IN PAWN "+str(getCharID()))
		#var curLeashPoint:DollLeashPoint = dollLeashPoints[theID]
		#if(curLeashPoint.leashPointPriority >= _dollLeashPoint.leashPointPriority):
			#return
		#pass
	#
	#dollLeashPoints[theID] = _dollLeashPoint
	#print(str(self)+" REGISTERED LEASH POINT "+str(_dollLeashPoint))

func updateMainLeashPoint(theID:String):
	if(!dollLeashPointsAll.has(theID) || dollLeashPointsAll[theID].is_empty()):
		if(dollLeashPoints.has(theID)):
			dollLeashPoints.erase(theID)
		return
	
	var theBestPoint:DollLeashPoint = null
	var thePoints:Array[DollLeashPoint] = dollLeashPointsAll[theID]
	for thePoint in thePoints:
		if(!theBestPoint || thePoint.leashPointPriority > theBestPoint.leashPointPriority):
			theBestPoint = thePoint
	if(theBestPoint):
		dollLeashPoints[theID] = theBestPoint

func unregisterLeashPoint(_dollLeashPoint:DollLeashPoint):
	#print(str(self)+" UN-REGISTERED LEASH POINT "+str(_dollLeashPoint))
	var theID:String = _dollLeashPoint.leashPointID
	#if(dollLeashPoints.has(theID) && dollLeashPoints[theID] == _dollLeashPoint):
	#	dollLeashPoints.erase(theID)
	if(dollLeashPointsAll.has(theID)):
		var thePoints:Array[DollLeashPoint] = dollLeashPointsAll[theID]
		thePoints.erase(_dollLeashPoint)
		if(thePoints.is_empty()):
			dollLeashPointsAll.erase(theID)
	
	updateMainLeashPoint(theID)
	
func getLeashPoint(_id:String) -> LeashPoint:
	if(!dollLeashPoints.has(_id)):
		if(doll):
			return doll.getBackupDollLeashPoint()
		return backup_leash_point
	return dollLeashPoints[_id]

func getDollLeashPointName(_id:String) -> String:
	if(!dollLeashPoints.has(_id)):
		return _id
	return dollLeashPoints[_id].leashPointName

func isLeashingPawn(_otherPawn:CharacterPawn) -> bool:
	var allLeashes := GM.leashSystem.getAllLeashesOfSourceNode(self)
	for leash in allLeashes:
		if(leash.p2con.isSpecificPawn(_otherPawn)):
			return true
	return false

func isLeashingAnyone() -> bool:
	if(!GM.leashSystem.getAllLeashesOfSourceNode(self).is_empty()):
		return true
	return false

func stopLeashingAll() -> bool:
	return doInteractEntryDo(InteractEntryDo.create("LeashLetGoAll"), self)

func isLeashedByAnyone() -> bool:
	if(!GM.leashSystem.getAllLeashesOfTargetNode(self).is_empty()):
		return true
	return false

func isLeashing(_other:CharacterPawn) -> bool:
	return GM.leashSystem.hasAnyLeashesBetween(self, _other)

func isLeashedBy(_other:CharacterPawn) -> bool:
	return GM.leashSystem.hasAnyLeashesBetween(_other, self)

func unleashOther(_other:CharacterPawn):
	GM.leashSystem.deleteAllLeashesBetween(self, _other)

func unleashUsFrom(_other:CharacterPawn):
	GM.leashSystem.deleteAllLeashesBetween(_other, self)

func isDominatedByAnyone() -> bool:
	return submission.isObeying()

# LEASH STUFF END

# INTERACTOR STUFF BEGINS
func getPawnInteractor() -> PawnInteractor:
	return pawn_interactor

func getActionsBigSelf() -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	
	var theSexEngine := GM.main.sex_manager.getSexEngineOfPawn(self)
	
	if(interaction && !theSexEngine):
		var theInteractActions := interaction.getActionsFor(self)
		
		var _i:int = 0
		for theAction:InteractionAction in theInteractActions:
			if(!theAction.shouldShowAction(interaction, self)):
				_i += 1
				continue
			var theEntry:InteractEntryDo = InteractEntryDo.create("InteractionAction", [
				theAction.actionName, _i, theAction.id,
			]).setDisabled(theAction.disabled).setSubCategory(theAction.category)
			theEntry.action.canDoBitfield = theAction.canDoBitfield
			result.append(theEntry)
			_i += 1
	
	if(theSexEngine):
		var theInfo := theSexEngine.getParticipant(getID())
		if(theInfo):
			result.append_array(theSexEngine.dialogue.getActionsFor(theInfo))
	
	internal_checkCanDoActions(result, self)
	return result

func internal_checkCanDoActions(result:Array[InteractEntryDo], _target:Node):
	var theContext := pawnActionContext
	theContext.target = _target
	
	var resAm:int = result.size()
	for _i in resAm:
		var _indx:int = resAm - _i - 1
		var theEntry := result[_indx]
		theContext.args = theEntry.args
		
		if(!theEntry.action.canStartAction(theContext)):
			result.remove_at(_indx)
	theContext.clearContext()

func getQuickActionsSelf() -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	
	# Delayed actions
	if(true):
		var currentDelayedActions := GM.actionSystem.getAllActionsOfUser(self)
		for entry in currentDelayedActions:
			result.append_array(entry.getActionEntriesForUserPawn(self))
	if(true):
		var currentDelayedActions := GM.actionSystem.getAllActionsOfTarget(self)
		for entry in currentDelayedActions:
			result.append_array(entry.getActionEntriesForTargetPawn(self))
	# Delayed actions end
	
	# Interactions (now handled by Big Actions instead)
	if(false && interaction):
		var theInteractActions := interaction.getActionsFor(self)
		
		var _i:int = 0
		for theAction in theInteractActions:
			result.append(InteractEntryDo.create("InteractionAction", [
				theAction.actionName, _i, theAction.id,
			]))
			_i += 1
	
	#var theContext := pawnActionContext
	#theContext.clearContext()
	for pawnAction in GlobalRegistry.pawnQuickActionsAlwaysSelf:
		#if(!pawnAction.canDoAction(theContext)):
		#	continue
		result.append(InteractEntryDo.create(pawnAction.id))
	
	#internal_checkCanDoActions(result, self)
	
	return result

# self is target in this case
func getQuickActions(_actor:CharacterPawn) -> Array[InteractEntryDo]:
	var result:Array[InteractEntryDo] = []
	
	#var theContext := _actor.pawnActionContext
	#theContext.clearContext()
	#theContext.target = self
	for pawnAction in GlobalRegistry.pawnQuickActionsAlwaysOtherPawn:
		#if(!pawnAction.canDoAction(theContext)):
		#	continue
		result.append(InteractEntryDo.create(pawnAction.id))
	#theContext.target = null
	
	#internal_checkCanDoActions(result, self)
	
	return result

func getInteractEntriesSelf() -> Array[InteractEntryBase]:
	var result:Array[InteractEntryBase] = []
	
	result.append(InteractEntryText.create("You are "+str(getCharacter().getFullName())))
	
	#var theContext := pawnActionContext
	#theContext.clearContext()
	for pawnAction in GlobalRegistry.pawnActionsAlwaysSelf:
		#if(!pawnAction.canDoAction(theContext)):
		#	continue
		result.append(InteractEntryDo.create(pawnAction.id))
	
	return result

# self is target in this case
func getInteractEntries(_actor:CharacterPawn) -> Array[InteractEntryBase]:
	var result:Array[InteractEntryBase] = []
	
	var theChar:BaseCharacter = getCharacter()
	
	#var theContext := _actor.pawnActionContext
	#theContext.clearContext()
	#theContext.target = self
	for pawnAction in GlobalRegistry.pawnActionsAlwaysOtherPawn:
		#if(!pawnAction.canDoAction(theContext)):
		#	continue
		result.append(InteractEntryDo.create(pawnAction.id))
	#theContext.target = null
	
	#result.append(InteractEntryDo.create(
		#"Leash", "leash"
	#))
	for leashpointID in theChar.getAllLeashingPoints():
		result.append(InteractEntryDo.create("LeashSpecific", [leashpointID]))
	
	var theStatusHolder:StatusEffectsHolder = theChar.effectsHolder
	if(!theStatusHolder.effects.is_empty()):
		result.append(InteractEntryText.create(" - Status Effects -") )
	for theEffectID:String in theStatusHolder.effects:
		var theEffect:StatusEffectBase = theStatusHolder.effects[theEffectID]
		var theTimeStr:String = theEffect.getTimeStringForUI()
		if(!theTimeStr.is_empty()):
			theTimeStr = " - "+theTimeStr
		result.append(InteractEntryText.create(theEffect.getName()+theTimeStr) )
	
	return result

func askDoInteractEntryDo(_entry:InteractEntryDo, _target):
	doInteractEntryDo(_entry, _target)

func doInteractEntryDoByIndex(_indx:int, _target, _actionID:String):
	var theEntry:InteractEntryDo = pawn_interactor.findInteractEntryDo(_indx, _target, _actionID)
	if(!theEntry):
		Log.Printerr("Interact entry not found: Indx="+str(_indx)+", Action id="+_actionID)
		return
	
	doInteractEntryDo(theEntry, _target)
	pass

func isDoingSomething() -> bool:
	if(isDoingACoupleAnimation() || isDoingAnyDelayedActions() || isTargetOfAnyDelayedActions()):
		return true
	return false
	#return GM.actionSystem.isUserDoingSomething(self)

func isDoingSex() -> bool:
	return GM.main.sex_manager.isParticipatingInSex(self)

func isInCombat() -> bool:
	if(combatAI.hasEnemies()):
		return true
	# If anyone around you has You as their enemy?
	
	# combat timer? if you hit someone or get hit
	if(combatTimer > 0.0): 
		return true
	return false

func markInCombat():
	combatTimer = maxf(3.0, combatTimer)

func canDoInteractEntryDo(_entry:InteractEntryDo, _target) -> bool:
	var theAction:PawnActionBase = _entry.action
	if(!theAction):
		return false
	pawnActionContext.args = _entry.args
	pawnActionContext.target = _target#_entry.target
	if(!theAction.canStartAction(pawnActionContext)):
		pawnActionContext.args = []
		pawnActionContext.target = null
		return false
	pawnActionContext.clearContext()
	return true

func doInteractEntryDo(_entry:InteractEntryDo, _target) -> bool:
	#Only support self actions for now
	#if(_entry.user != self):
		#_entry.user.askDoInteractEntryDo(_entry)
		#return
	var theAction:PawnActionBase = _entry.action
	
	if(!theAction):
		return false
	
	updateDelayedActionCache()
	
	pawnActionContext.args = _entry.args
	pawnActionContext.target = _target#_entry.target
	
	if(!theAction.canStartAction(pawnActionContext)):
		pawnActionContext.args = []
		pawnActionContext.target = null
		return false
	#Log.Print("DOING AN ACTION!!!")
	var theRes := theAction.doAction(pawnActionContext)
	ai.onAction(theAction, pawnActionContext)
	pawnActionContext.clearContext()
	updateDelayedActionCache()
	return theRes

func onDelayedActionEnd(_entry:ActionSystemEntry, _res:bool):
	ai.onDelayedActionEnd(_entry, _res)

func isInInteractRangeOf(_node:Node) -> bool:
	if(!_node):
		return false
	if(_node == self):
		return true
	
	if(_node is CharacterPawn):
		var otherPawnInteractor:PawnInteractor = _node.pawn_interactor
		if(pawn_interactor.nearbyPawns.has(otherPawnInteractor)):
			return true
	
	if(_node is Node3D):
		for interactable in pawn_interactor.interactables:
			if(interactable.target == _node):
				return true
	
	return false

func getActionSystemSpeed() -> Vector3:
	var theDoll := getDoll()
	if(!theDoll):
		return Vector3(0.0, 0.0, 0.0)
	var theResult := theDoll.velocity
	theResult.y = 0.0
	return theResult

var isDoingAnyDelayedActionCached:bool = false
var isTargetOfAnyDelayedActionsCached:bool = false

func updateDelayedActionCache():
	isDoingAnyDelayedActionCached = !GM.actionSystem.getAllActionsOfUser(self).is_empty()
	isTargetOfAnyDelayedActionsCached = !GM.actionSystem.getAllActionsOfTarget(self).is_empty()

func isDoingAnyDelayedActions() -> bool:
	return isDoingAnyDelayedActionCached

func isTargetOfAnyDelayedActions() -> bool:
	return isTargetOfAnyDelayedActionsCached

var progressBarsValuesCached:Array[float]
var progressBarsTextsCached:Array[String]

@export var progressBarsData:PackedByteArray: set = onSyncProgressData

func onSyncProgressData(_data:PackedByteArray):
	progressBarsData = _data
	
	var newProgressBarsValues:Array[float]
	var newProgressBarsTexts:Array[String]
	
	var theData := Bins.readUncompressed(_data)
	theData.loadStart()
	var theAm:int = theData.readU16()
	for _i in theAm:
		var theValue := theData.readFloat()
		var theText := theData.readStrShort()
		newProgressBarsValues.append(theValue)
		newProgressBarsTexts.append(theText)
	theData.endLoad()

	progressBarsValuesCached = newProgressBarsValues
	progressBarsTextsCached = newProgressBarsTexts

func calcHoverTextProgressBarInfo():
	if(!Network.isServer()):
		return
	var newProgressBarsValues:Array[float]
	var newProgressBarsTexts:Array[String]
	
	var theActions := GM.actionSystem.getAllActionsOfUser(self)
	for theAction in theActions:
		var theValue := theAction.getProgressValue()
		var theText := theAction.getActionText()
		
		newProgressBarsValues.append(theValue)
		newProgressBarsTexts.append(theText)
	
	progressBarsValuesCached = newProgressBarsValues
	progressBarsTextsCached = newProgressBarsTexts
	
	if(Network.isServerNotSingleplayer()):
		var theData:Array = [
			Bins.U16, progressBarsValuesCached.size(),
		]
		for _i in progressBarsValuesCached.size():
			theData.append_array([
				Bins.Float, progressBarsValuesCached[_i],
				Bins.StrShort, progressBarsTextsCached[_i],
			])
		var theBins:Bins = Bins.saveStartEnd(theData)
		progressBarsData = theBins.getBytes()

func getLeashedPawns() -> Array[CharacterPawn]:
	var result:Array[CharacterPawn]
	
	var allLeashes := GM.leashSystem.getAllLeashesOfSourceNode(self)
	for theLeash in allLeashes:
		if(theLeash.isTargetAPawn()):
			result.append(theLeash.getTargetPawn())

	return result

# INTERACTOR STUFF ENDS




func getInventory() -> Inventory:
	if(!inventory):
		return getCharacter().inventory
	return inventory

func addCredits(_am:int):
	var theInv:Inventory = getInventory()
	if(theInv):
		theInv.addCredits(_am)

func removeCredits(_am:int):
	var theInv:Inventory = getInventory()
	if(theInv):
		theInv.removeCredits(_am)

func getCredits() -> int:
	var theInv:Inventory = getInventory()
	if(theInv):
		return theInv.getCredits()
	return 0

func canBeLootedAtAll() -> bool:
	if(hasStatusEffect(StatusEffect.RecentlyLooted)):
		return false
	return true

func canBeLootedBy(_thief:CharacterPawn) -> bool:
	if(!canBeLootedAtAll()):
		return false
	return true

const LOOTING_STEAL:int = 0
const LOOTING_SEARCH:int = 1

# returns [ [uniqueItemID, amount], [uniqueItemID, amount], ... ]
func calcPossibleLoot(_thief:CharacterPawn, _lootType:int = LOOTING_STEAL, _maxEntries:int = 5) -> Array:
	var theInv:Inventory = getInventory()
	if(!theInv):
		return []
	
	var possible:Array = []
	for theSlot:int in theInv.equipped:
		var theItem:ItemBase = theInv.equipped[theSlot]
		if(!theItem.canBeStolenWhileEquipped()):
			continue
		var theChance:float = theItem.getLootChance(_lootType, true)
		if(!RNG.chance(theChance*100.0)):
			continue
		possible.append([theItem.uniqueID, theItem.amount])
	
	for theItem:ItemBase in theInv.items:
		var theChance:float = theItem.getLootChance(_lootType, false)
		var theCanStealAm:int = Util.rollStealAmount(theItem.amount, theChance)
		if(theCanStealAm <= 0):
			continue
		possible.append([theItem.uniqueID, theCanStealAm])
	
	var result:Array = []
	while(!possible.is_empty() && _maxEntries > 0):
		result.append(RNG.grab(possible))
		_maxEntries -= 1
	return result

func doLootEntry(_thief:CharacterPawn, _entry:Array) -> bool:
	var theThiefInv:Inventory = _thief.getInventory()
	var ourInv:Inventory = getInventory()
	if(!theThiefInv || !ourInv || _entry.size() != 2):
		return false
	var theUniqueID:int = _entry[0]
	var theAmount:int = _entry[1]
	
	var theItem:ItemBase = ourInv.findItemByUniqueID(theUniqueID)
	if(!theItem):
		return false
	var theStolenItem:ItemBase = theItem.split(theAmount)
	if(!theStolenItem):
		return false
	
	var theBag:ItemBase = theThiefInv.findOrAddStolenItemsBagFor(getID())
	if(!theBag):
		return false
	
	theBag.items.addItem(theStolenItem)
	return true

func getHeldItemInfo() -> HeldItemInfo:
	var theInv:Inventory = getInventory()
	if(!theInv):
		return null
	var theHeldItem:ItemBase = theInv.getHeldItem()
	if(!theHeldItem):
		return null
	return theHeldItem.getHeldItemInfo()

func setPropUI(_propUI:PropUI):
	GM.main.prop_ui_system.setPropForPawn(self, _propUI)

func clearPropUI():
	GM.main.prop_ui_system.setPropForPawn(self, null)

func hasPropUI() -> bool:
	return GM.main.prop_ui_system.pawnToProp.has(self)

func getPropUI() -> PropUI:
	return GM.main.prop_ui_system.getPropForPawn(self)

## Only call inside rpc functions!
func isControlledByRPCSender() -> bool:
	var thePlayer:NetworkPlayerInfo = Network.getSenderPlayerInfo()
	if(!thePlayer):
		return false
	return Network.getCharIDOfPlayer(thePlayer) == getID()

func getCharTypeID() -> int:
	return getCharacter().getCharTypeID()

func isInmate() -> bool:
	return getCharacter().isInmate()

func isStaff() -> bool:
	return getCharacter().isStaff()

func isHoldingAPickaxe() -> bool:
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	var theItem:ItemBase = theInv.getHeldItem()
	if(!theItem):
		return false
	return theItem.flags & ItemBase.FLAG_IS_PICKAXE

func canHoldAnyItem() -> bool:
	var theInv:Inventory = getInventory()
	if(!theInv):
		return false
	return !theInv.unableToUseSlot(InventorySlot.Holding)

func updatePoseHandler():
	poseHandler.processRare(0.0)
