extends AIAction2Base

var timerTotal:float = 3.0

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tt"] = timerTotal
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	timerTotal = SAVE.loadFloat(_data, "tt", 3.0)

func _init() -> void:
	id = "Wait"

func setTimer(_t:float):
	timerTotal = _t

func tryCombine(_otherAction:AIAction2Base) -> bool:
	timerTotal = _otherAction.timerTotal
	clearQueue()
	pushDelay(timerTotal)
	pushCompleteStatus()
	return true

func onStart():
	pushDelay(timerTotal)
	pushCompleteStatus()

func think():
	completeAction()

func getDebugText() -> String:
	return "Waiting:"+strSmart(timerTotal)
