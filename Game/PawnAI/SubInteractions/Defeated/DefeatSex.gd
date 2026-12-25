extends InteractionSocialBase

func _init() -> void:
	id = "DefeatSex"
	socialActionName = "Sex here"
	socialDefaultScore = 1.0
	
	registerForInteractionType = [InteractionType.Defeated]
	socialFlags = SOCIALFLAG_ALLOWED_IF_TARGET_DOMINATED

func prepareChanceCalculator():
	setChanceCalculator(SICCAlways.new())

func start(_roles:Dictionary, _args:Array):
	lookAt(ROLE_MAIN, ROLE_TARGET)
	say(ROLE_MAIN, "DefeatSexStart", ROLE_TARGET)
	pushDelay(1.0)

func getActions(_role:int):
	pass

func doAction(_role:int, _action:InteractionAction):
	pass

func onQueueEvent(_eventID:String, _args:Array):
	pass

func onSexEngineResult(_result:SexEngineResult):
	pushSay(ROLE_MAIN, "DefeatSexAfterSex", ROLE_TARGET)
	pushStopDominating(ROLE_MAIN, ROLE_TARGET)
	pushStopInteraction()

func think(_role:int, _pawn:CharacterPawn, _action:AIAction2Base):
	if(getState() == "" && _role == ROLE_MAIN):
		if(_action.getSubActionTag() == "doSex"):
			return
		var theTarget := getPawn(ROLE_TARGET)
		_action.setAction(AIAction.doAction(theTarget, "SexOffer").setTag("doSex"))
		return
	super.think(_role, _pawn, _action)

func onSubActionCompleted(_role:int, _goalAction:AIAction2Base, _status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_action.tag == "doSex"):
		setState("doingSex")
		return true
	return false

func onGettingHit(_role:int, _attackContext:AttackContext) -> bool:
	stopInteraction()
	return false

func isHandlingCombat(_role:int) -> bool:
	return true
