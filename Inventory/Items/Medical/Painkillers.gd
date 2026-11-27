extends ItemBase

func _init():
	id = "Painkillers"
	flags = FLAG_AI_DO_ACTIONS

func getName() -> String:
	return "Painkillers"

func getDescription() -> String:
	return "Helps against pain."

func canCombine() -> bool:
	return true

func getItemActions(_context:ItemUseContext) -> Array[Dictionary]:
	return [
		{
			A_NAME: "Use",
			A_DESC: "Use the painkillers",
			A_ACTION: "use",
			A_DELAY: 2.5,
			A_DELAY_MESSAGE: "{user.You} {user.youVerb use} painkillers.",
			A_DELAY_GESTURE: DollGesture.HeadNodHard,
		},
	]

func doItemAction(_context:ItemUseContext, _id:String, _action:Dictionary) -> int:
	if(_id == "use"):
		var theChar:BaseCharacter = getCharacter()
		if(theChar):
			theChar.charState.addPain(-1.0)
		removeOne()
		return ITEM_USE_OK
	
	return ITEM_USE_UNHANDLED

func getActions() -> Array:
	var theActions:Array = []
	theActions.append(itemAction("Use", "Use the painkillers", "use", [], 1.0))
	return theActions

func getActionAIScore(_user:CharacterPawn, _target:Node, _id:String, _args:Array, _actionScore:float) -> float:
	if(_id == "use"):
		var thePainLevel:float = _user.getCharacter().getPainLevel()
		if(thePainLevel > (0.5 - minf(amount*0.1, 0.3))):
			return thePainLevel*0.1
		return 0.0
	return _actionScore

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "use"):
		startDelayedDoActionGesture(DollGesture.HeadNodHard, 2.5, _id, _args, "{user.You} {user.youVerb use} painkillers.")
		return
	doActionFinal(_id, _args)

func doAction(_id:String, _args:Array):
	if(_id == "use"):
		var theChar:BaseCharacter = getCharacter()
		if(theChar):
			theChar.charState.addPain(-1.0)
		removeOne()

func getStealChance() -> float:
	return 0.8
