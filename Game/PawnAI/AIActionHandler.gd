extends RefCounted
class_name AIActionHandler

var pawn:CharacterPawn
var ai:PawnAI
#var goalHandler:AIGoalHandler

var main:AIActionHandlerSet = AIActionHandlerSet.new()
var interrupt:AIActionHandlerSet = AIActionHandlerSet.new()
var doingMain:bool = true

func _init() -> void:
	main.current = true
	interrupt.current = false

func setPawn(_pawn:CharacterPawn):
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
	pawn = _pawn
	pawn.tree_exiting.connect(onPawnDelete)
	ai = pawn.ai
	main.setPawn(_pawn)
	interrupt.setPawn(_pawn)
	#goalHandler = pawn.ai.goalHandler

func onPawnDelete():
	if(pawn):
		pawn.tree_exiting.disconnect(onPawnDelete)
	pawn = null
	ai = null
	#goalHandler = null

func getCurrentSet() -> AIActionHandlerSet:
	if(doingMain):
		return main
	return interrupt

func setDoingMain(_d:bool):
	if(doingMain == _d):
		return
	doingMain = _d
	if(doingMain):
		interrupt.setCurrent(false)
		main.setCurrent(true)
	else:
		main.setCurrent(false)
		interrupt.setCurrent(true)

func updateActionFor(_set:AIActionHandlerSet):
	if(_set == main):
		_set.updateActionBasicAI()

# Called often
func processHandler(_dt:float):
	setDoingMain(!interrupt.action)
	
	if(doingMain):
		main.processHandler(_dt)
	else:
		interrupt.processHandler(_dt)

# Should be called once every second roughly
func processRare(_dt:float):
	if(doingMain):
		main.processRare(_dt)
	else:
		interrupt.processRare(_dt)

func sendAIEventDownTheChain(_event:AIEvent) -> bool:
	if(doingMain):
		return main.sendAIEventDownTheChain(_event)
	return interrupt.sendAIEventDownTheChain(_event)

func sendAIEventUpTheChain(_event:AIEvent) -> bool:
	if(doingMain):
		return main.sendAIEventUpTheChain(_event)
	return interrupt.sendAIEventUpTheChain(_event)

func onAIEvent(_aiEvent:AIEvent) -> bool:
	return false

func stopAll():
	main.stopAll()
	interrupt.stopAll()

func setAction(_action:AIAction2Base, _tryCombine:bool = true) -> bool:
	return main.setAction(_action, _tryCombine)

func setInterruptAction(_action:AIAction2Base, _tryCombine:bool = true) -> bool:
	setDoingMain(!_action)
	#var theRes:bool = interrupt.setAction(_action, _tryCombine)
	return interrupt.setAction(_action, _tryCombine)

func getDebugTexts() -> Array[String]:
	if(doingMain):
		return main.getDebugTexts()
	return interrupt.getDebugTexts()

func saveData() -> Dictionary:
	return {
		d = doingMain,
		m = main.saveData(),
		i = interrupt.saveData(),
	}

func loadData(_data:Dictionary):
	doingMain = SAVE.loadBool(_data, "d", true)
	main.loadData(SAVE.loadDict(_data, "m"))
	interrupt.loadData(SAVE.loadDict(_data, "i"))
	main.current = doingMain
	interrupt.current = !doingMain
