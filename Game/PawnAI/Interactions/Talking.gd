extends InteractionBase

var didSomething:bool = false
var socialContext:SocialInteractionContext = SocialInteractionContext.new()

func saveData() -> Dictionary:
	var _data:Dictionary = super.saveData()
	_data["didSomething"] = didSomething
	return _data

func loadData(_data:Dictionary):
	super.loadData(_data)
	didSomething = SAVE.loadBool(_data, "didSomething")
	socialContext.setup(getPawn(ROLE_MAIN), getPawn(ROLE_TARGET))

func _init() -> void:
	id = "Talking"

func getRequiredRoles(_args:Array) -> Dictionary[int, String]:
	return {
		ROLE_MAIN: "main",
		ROLE_TARGET: "target",
	}

func shouldSkipGreet(_c:SocialInteractionContext) -> bool:
	if(_c.target.submission.isObeyingPawn(_c.main)):
		return true
	return false

func start(_roles:Dictionary, _args:Array):
	socialContext.setup(getPawn(ROLE_MAIN), getPawn(ROLE_TARGET))
	
	lookAt(ROLE_MAIN, ROLE_TARGET)
	if(!shouldSkipGreet(socialContext)):
		say(ROLE_MAIN, "Greet", ROLE_TARGET) #"Talk"
		pushDelay(1.0)
		pushLookAt(ROLE_TARGET, ROLE_MAIN)
		
		var theAnnoyance:float = GM.main.relationshipSystem.getAnnoyancePawns(getPawn(ROLE_TARGET), getPawn(ROLE_MAIN))
		
		if(theAnnoyance > 0.0 && !isPlayer(ROLE_TARGET)):
			pushSay(ROLE_TARGET, "GreetFailAnnoyed", ROLE_MAIN)
			pushStopInteraction()
	
	#startSubInteraction("someTag", "Chat", {main=ROLE_MAIN, target=ROLE_TARGET}, [])
	#stopSubInteraction()

func processRareAlways(_dt:float):
	if(checkTooFarAutoStop()):
		return
	if(!subInteraction || !subInteraction.doesSupportCombat()):
		if(isAnyoneInCombat()):
			stopInteraction()

func _actions(_role:int):
	if(_role == ROLE_MAIN):
		var haveVeryImportantButtons:bool = false
		if(true):
			var allTheInteractions := GlobalRegistry.getInteractionsBySocialType(InteractionType.VeryImportant)
			for theInteraction in allTheInteractions:
				var theActions := theInteraction.getSocialActions(socialContext)
				
				for theAction in theActions: 
					theAction.id = "startSocial" # A little hacky but whatever
					theAction.args = [theInteraction, theAction.args]
					addAction(theAction)
					haveVeryImportantButtons = true

		if(!haveVeryImportantButtons):
			var allTheInteractions := GlobalRegistry.getInteractionsBySocialType(InteractionType.Talking)
			for theInteraction in allTheInteractions:
				var theActions := theInteraction.getSocialActions(socialContext)
				
				for theAction in theActions: 
					theAction.id = "startSocial" # A little hacky but whatever
					theAction.args = [theInteraction, theAction.args]
					
					addAction(theAction)
			
			#addAction(action("fight", "Friendly fight!", 0.0))
			
			addAction(action("stop", "Never mind", 0.0).setFallback(1.0).setOnTimeout(4.0))
		

func _do(_role:int, _action:InteractionAction):
	if(_action.id == "startSocial"):
		var theInteraction:InteractionBase = _action.args[0]
		var theStartArgs:Array = _action.args[1]
		didSomething = true
		startSubInteraction("subInteractionTag", theInteraction.id, {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)}, theStartArgs)
		return
	
	if(_action.id == "stop"):
		#sayText(ROLE_MAIN, "Never mind.")
		if(!shouldSkipGreet(socialContext)):
			if(didSomething):
				say(ROLE_MAIN, "EnoughChat", ROLE_TARGET)
			else:
				say(ROLE_MAIN, "NeverMind", ROLE_TARGET)
		
		stopLookAt(ROLE_MAIN)
		stopLookAt(ROLE_TARGET)
		stopInteraction()
	if(_action.id == "fight"):
		#startSubInteraction("ff", "FriendlyFight", {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)})
		startInteraction("FriendlyFight", {main=getPawn(ROLE_MAIN),target=getPawn(ROLE_TARGET)})
	if(_action.id == "base_cancel_talk"):
		if(!isObeying(ROLE_TARGET, ROLE_MAIN)):
			say(ROLE_TARGET, "TalkStopWastingTime", ROLE_MAIN)
			addAnnoyanceTarget(0.2)
		stopLookAt(ROLE_MAIN)
		stopLookAt(ROLE_TARGET)
		stopInteraction()

func getActionsFor(_pawn:CharacterPawn) -> Array[InteractionAction]:
	var theActions := super.getActionsFor(_pawn)
	
	#if(subInteraction && (subInteraction is InteractionSocialBase) && subInteraction.canDoActions()):
	if(!subInteraction && canDoActions() && getRoleOf(_pawn) != ROLE_MAIN):
		if(!isObeying(ROLE_TARGET, ROLE_MAIN)):
			addAction(action("base_cancel_talk", "Cancel talk").setOnTimeout(25.0).setShowAfter(5.0))
	
	return theActions

func getActions(_role:int):
	pass

func doAction(_role:int, _action:InteractionAction):
	pass

func onQueueEvent(_eventID:String, _args:Array):
	pass

func plan(_role:int, _action:AIActionBase) -> AIPlan:
	if(_role == ROLE_MAIN):
		return _action.makePlan().add("Face", [getPawn(ROLE_TARGET)])
	elif(_role == ROLE_TARGET):
		return _action.makePlan().add("Face", [getPawn(ROLE_MAIN)])
	return null

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	if(_role == ROLE_MAIN):
		_action.setAction(AIAction.facePawn(getPawn(ROLE_TARGET)))
	if(_role == ROLE_TARGET):
		_action.setAction(AIAction.facePawn(getPawn(ROLE_MAIN)))

func onSubActionResult(_role:int, _pawn:CharacterPawn, _ai:PawnAI, _action:AIActionBase, _tag:String, _status:int, _result:Array):
	pass

func onGettingHit(_role:int, _attackContext:AttackContext) -> bool:
	#if(_attackContext.attacker != getPawn(ROLE_MAIN) && _attackContext.attacker != getPawn(ROLE_TARGET)):
	#	stopInteraction()
	#	return false
	#return true
	stopInteraction()
	return false

func isHandlingCombat(_role:int) -> bool:
	return true

func onSubInteractionEnd(_interaction:InteractionBase):
	if(_interaction is InteractionSocialBase):
		if(_interaction.socialFlags & InteractionSocialBase.SOCIALFLAG_SHOULD_END_TALKING):
			stopInteraction()
