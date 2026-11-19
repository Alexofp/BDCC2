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
		
		if(getPawn(ROLE_TARGET).canBeHelpedToRecoverFromDefeat(getPawn(ROLE_MAIN))):
			addAction(action("offerhelp", "Help to get up"))
		# if main can loot target
		# addAction(action("loot", "Steal something"))
		if(getPawn(ROLE_TARGET).submission.canBeEasilyDominatedBy(getPawn(ROLE_MAIN))):
			addAction(action("dominate", "Dominate"))
		addAction(action("stop", "Never mind", 0.0).setFallback())
		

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
	if(_action.id == "offerhelp"):
		say(ROLE_MAIN, "ApproachDefeatedOfferHelp", ROLE_TARGET)
		pushDelay()
		pushSetState("offerhelp")
		return
	
	if(_action.id == "stop"):
		#sayText(ROLE_MAIN, "Never mind.")
		say(ROLE_MAIN, "NeverMind", ROLE_TARGET)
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
		say(ROLE_TARGET, "ApproachDefeatedAllowGettingHelp", ROLE_MAIN)
		pushDelay()
		pushSetState("helping")

func helping_plan(_role:int, _action:AIActionBase) -> AIPlan:
	if(_role == ROLE_MAIN):
		return _action.makePlan().add("DoAction", ["DefeatedHelpGetUp", getPawn(ROLE_TARGET), []])
	elif(_role == ROLE_TARGET):
		return _action.makePlan().add("Face", [getPawn(ROLE_MAIN)])
	return null

func helping_processRare(_dt:float):
	if(getPawn(ROLE_MAIN).isControlledByAnyPlayer()):
		getPawn(ROLE_MAIN).doInteractEntryDo(InteractEntryDo.create("DefeatedHelpGetUp"), getPawn(ROLE_TARGET))
	if(!getPawn(ROLE_TARGET).isDefeated()):
		stopInteraction()
		return
	
func helping_planDone(_role:int, _action:AIActionBase, _plan:AIPlan):
	if(_role == ROLE_MAIN):
		stopInteraction()

func helping_planFail(_role:int, _action:AIActionBase, _plan:AIPlan, _failedAction:AIActionBase, _failStatus:int):
	if(_role == ROLE_MAIN):
		stopInteraction()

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

func plan(_role:int, _action:AIActionBase) -> AIPlan:
	if(_role == ROLE_MAIN):
		return _action.makePlan().add("ApproachPawn", [getPawn(ROLE_TARGET)])
	elif(_role == ROLE_TARGET):
		return _action.makePlan().add("Face", [getPawn(ROLE_MAIN)])
	return null

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	if(_role == ROLE_MAIN):
		_action.setAction(AIAction.followPawn(getPawn(ROLE_TARGET), 3.0))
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
	stopInteraction()

func isRoleAllowedToRecoverFromDefeat(_role:int) -> bool:
	if(_role == ROLE_TARGET):
		return false
	return true
