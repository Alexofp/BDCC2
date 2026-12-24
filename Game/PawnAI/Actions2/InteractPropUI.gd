extends AIAction2Base

var propUI:PropUI
var intent:String
var intentArgs:Array
var didThinkOnce:bool = false

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["pui"] = GI.getUniqueIDOf(propUI)
	theData["in"] = intent
	theData["ina"] = intentArgs
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	propUI = GI.getNodeByUniqueID(SAVE.loadArray(_data, "pui"))
	intent = SAVE.loadStr(_data, "in")
	intentArgs = SAVE.loadArray(_data, "ina")

func _init() -> void:
	id = "InteractPropUI"
	flags = FLAG_THINK_WHILE_SUBACTION

func tryCombine(_otherAction:AIAction2Base) -> bool:
	propUI = _otherAction.propUI
	intent = _otherAction.intent
	intentArgs = _otherAction.intentArgs
	return true

func isPossible() -> bool:
	if(propUI):
		return true
	return false

func think():
	if(!propUI):
		impossibleAction()
		return
	if(pawn.isDoingSex()):
		return
	
	var currentPropUI:PropUI = pawn.getPropUI()
	if(!currentPropUI || currentPropUI != propUI):
		var thePos:Vector3 = propUI.aiStandMarker.global_position
		setAction(AIAction.goTo(thePos, false, 5.0, 5.0))
		if(getDistSquaredTo(thePos) <= 26.0):
			# Only one can interact, others just gonna wait
			if(GM.main.prop_ui_system.getPawnsOfProp(propUI).is_empty()):
				pawn.setPropUI(propUI)
				return # Adds delay
			else:
				return
		else:
			return
	
	
	#var theTarget:PropHandlerBase = propUI.target
	var theTarget:Node = propUI.target
	
	theTarget.onPropUIDoThink(propUI, pawn, self, intent, intentArgs)
	if(!didThinkOnce):
		didThinkOnce = true # Just a delay
		return
	
	var theNextAction:Dictionary = theTarget.getPropUINextAIAction(propUI, pawn, intent, intentArgs)
	if(theNextAction.is_empty()):
		impossibleAction()
		return
	
	if(theNextAction.has("wait") && theNextAction["wait"]):
		return
	var theActionID:String = theNextAction["action"] if theNextAction.has("action") else ""
	var theActionArgs:Array = theNextAction["args"] if theNextAction.has("args") else []
	var shouldCompleteOnOk:int = theNextAction["complete"] if theNextAction.has("complete") else false
	
	if(theActionID.is_empty()):
		impossibleAction()
		return
	
	var theStatus:int = theTarget.onPropUIDoAction(propUI, pawn, theActionID, theActionArgs)
	
	if(theStatus == PropUI.ACTION_OK || theStatus == PropUI.ACTION_OK_STOP):
		if(shouldCompleteOnOk):
			pawn.setPropUI(null)
			completeAction()
			return
		return
	else:
		failAction()
		return
	
func shouldInteractWithPropUI(_propUI:PropUI) -> bool:
	if(_propUI == propUI):
		return true
	return super.shouldInteractWithPropUI(_propUI)
