extends InteractionBase

var didSomething:bool = false
var socialContext:SocialInteractionContext = SocialInteractionContext.new()
var hasBagsToSteal:bool = false

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["didSomething"] = didSomething
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	didSomething = SAVE.loadBool(_data, "didSomething")
	socialContext.setup(getPawn(ROLE_MAIN), getPawn(ROLE_TARGET))

func _init() -> void:
	id = "ApproachDefeated"

func getRequiredRoles(_args:Array) -> Dictionary[int, String]:
	return {
		ROLE_MAIN: "main",
		ROLE_TARGET: "target", # Defeated npc/pc
	}

func start(_roles:Dictionary, _args:Array):
	socialContext.setup(getPawn(ROLE_MAIN), getPawn(ROLE_TARGET))
	lookAt(ROLE_MAIN, ROLE_TARGET)
	emoteText(ROLE_MAIN, "approaches "+getPawn(ROLE_TARGET).getFullName())
	#say(ROLE_MAIN, "ApproachDefeatedWhatDo", ROLE_TARGET) #"Talk"
	#pushDelay(1.0)
	#pushLookAt(ROLE_TARGET, ROLE_MAIN)

	var theTargetInv:Inventory = getPawn(ROLE_TARGET).getInventory()
	var theMainStolenBags:Array[ItemBase] = theTargetInv.findStolenItemBagsOf(getPawn(ROLE_MAIN).getID())
	hasBagsToSteal = !theMainStolenBags.is_empty()

func processRareAlways(_dt:float):
	if(checkTooFarAutoStop()):
		return
	if(!getPawn(ROLE_TARGET).isDefeated() || getPawn(ROLE_MAIN).isDefeated()):
		stopInteraction()
		return

func _actions(_role:int):
	if(_role == ROLE_MAIN):
		#var allTheInteractions := GlobalRegistry.getInteractionsBySocialType(InteractionType.Defeated)
		#for theInteraction in allTheInteractions:
		#	var theActions := theInteraction.getSocialActions(socialContext)
		#	
		#	for theAction in theActions: 
		#		theAction.id = "startSocial" # A little hacky but whatever
		#		theAction.args = [theInteraction, theAction.args]
		#		
		
		var theTarget:CharacterPawn = getPawn(ROLE_TARGET)
		var theMain:CharacterPawn = getPawn(ROLE_MAIN)
		
		if(theTarget.canBeHelpedToRecoverFromDefeat(theMain)):
			addAction(action("offerhelp", "Help to get up"))
		if(theTarget.canBeLootedBy(theMain)):
			addAction(action("loot", "Steal something"))
		if(theTarget.submission.canBeEasilyDominatedBy(theMain)):
			addAction(action("dominate", "Dominate"))
		
		if(hasBagsToSteal):
			addAction(action("returnStolen", "Return stolen items!", 12.0))
		
		addAction(action("stop", "Never mind", 0.0).setFallback(1.0))
		

func _do(_role:int, _action:InteractionAction):
	if(_action.id == "startSocial"):
		var theInteraction:InteractionBase = _action.args[0]
		var theStartArgs:Array = _action.args[1]
		didSomething = true
		startSubInteraction("subInteractionTag", theInteraction.id, {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)}, theStartArgs)
		return
	if(_action.id == "dominate"):
		didSomething = true
		startSubInteraction("DominateDefeated", "DominateDefeated", {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)})
		return
	if(_action.id == "loot"):
		didSomething = true
		startSubInteraction("Loot", "Loot", {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)})
		return
	if(_action.id == "offerhelp"):
		say(ROLE_MAIN, "ApproachDefeatedOfferHelp", ROLE_TARGET)
		pushDelay()
		pushSetState("offerhelp")
		return
	if(_action.id == "returnStolen"):
		getPawn(ROLE_MAIN).emote("returns stolen items.")
		
		var theTargetInv:Inventory = getPawn(ROLE_TARGET).getInventory()
		var theMainStolenBags:Array[ItemBase] = theTargetInv.findStolenItemBagsOf(getPawn(ROLE_MAIN).getID())
		for theBag:ItemBase in theMainStolenBags:
			theBag.doOpenForPawn(getPawn(ROLE_MAIN))
		
		hasBagsToSteal = false
		return
	
	if(_action.id == "stop"):
		#sayText(ROLE_MAIN, "Never mind.")
		if(didSomething):
			say(ROLE_MAIN, "ApproachDefeatedGoAway", ROLE_TARGET)
		else:
			say(ROLE_MAIN, "ApproachDefeatedNeverMind", ROLE_TARGET)
		stopLookAt(ROLE_MAIN)
		stopLookAt(ROLE_TARGET)
		stopInteraction()

func offerhelp_actions(_role:int):
	if(_role == ROLE_MAIN):
		addAction(action("stop", "Never mind", 0.0).setShowAfter(3.0).setOnTimeout(5.0))
	if(_role == ROLE_TARGET):
		addAction(action("offerhelp_allow", "Yes", 1.0))
		addAction(action("offerhelp_no", "No", 0.0))

func offerhelp_do(_role:int, _action:InteractionAction):
	if(_action.id == "stop"):
		say(ROLE_MAIN, "NeverMind", ROLE_TARGET)
		stopLookAt(ROLE_MAIN)
		stopLookAt(ROLE_TARGET)
		stopInteraction()
	if(_action.id == "offerhelp_no"):
		# Add some status effect?
		say(ROLE_TARGET, "ApproachDefeatedDenyGettingHelp", ROLE_MAIN)
		pushDelay(1.0)
		pushStopLookAt(ROLE_MAIN)
		pushStopLookAt(ROLE_TARGET)
		pushStopInteraction()
	if(_action.id == "offerhelp_allow"):
		pushSay(ROLE_TARGET, "ApproachDefeatedAllowGettingHelp", ROLE_MAIN)
		pushSetState("helping")

func helping_processRare(_dt:float):
	#if(getPawn(ROLE_MAIN).isControlledByAnyPlayer()):
	getPawn(ROLE_MAIN).doInteractEntryDo(InteractEntryDo.create("DefeatedHelpGetUp"), getPawn(ROLE_TARGET))
	if(getPawn(ROLE_MAIN).isDefeated()):
		stopInteraction()
		return
	if(!getPawn(ROLE_TARGET).isDefeated()):
		if(!hasActionCooldown(ROLE_TARGET, ROLE_MAIN, id+"_HELPED")):
			addActionCooldown(ROLE_TARGET, ROLE_MAIN, id+"_HELPED", 600.0)
			addAffection(ROLE_TARGET, ROLE_MAIN, 0.3)
		stopInteraction()
		return

func getActions(_role:int):
	#if(state == "lockme"):
	#	return
	#addAction(action("stop", "Never mind", 0.0).setFallback())
	#addAction(action("lock", "Lock me up!", 0.0))
	#addAction(action("fight", "Friendly fight!", 0.0))
	#addAction(action("fight123", "TEST!", 0.0).setDisabled(true))
	pass

func doAction(_role:int, _action:InteractionAction):
	pass

func onQueueEvent(_eventID:String, _args:Array):
	pass

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	if(_role == ROLE_MAIN):
		_action.setAction(AIAction.followPawn(getPawn(ROLE_TARGET), 3.0))
	if(_role == ROLE_TARGET):
		_action.setAction(AIAction.facePawn(getPawn(ROLE_MAIN)))

func onGettingHit(_role:int, _attackContext:AttackContext) -> bool:
	stopInteraction()
	return false

func isHandlingCombat(_role:int) -> bool:
	return true

func onSubInteractionEnd(_interaction:InteractionBase):
	if(_interaction.interactionTag == "Loot"):
		return
	stopInteraction()

func isRoleAllowedToRecoverFromDefeat(_role:int) -> bool:
	if(_role == ROLE_TARGET):
		return false
	return true
