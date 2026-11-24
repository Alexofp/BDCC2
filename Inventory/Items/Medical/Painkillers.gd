extends ItemBase

func _init():
	id = "Painkillers"

func getName() -> String:
	return "Painkillers"

func getDescription() -> String:
	return "Helps against pain."

func canCombine() -> bool:
	return true

func getActions() -> Array:
	var theActions:Array = []
	theActions.append(itemAction("Use", "Use the painkillers", "use"))
	return theActions

func tryDoActionSelf(_id:String, _args:Array):
	if(_id == "use"):
		startDelayedDoActionGesture(DollGesture.HeadNodHard, 0.5, _id, _args, "{user.You} {user.youVerb use} painkillers.")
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
