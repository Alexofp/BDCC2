extends AIAction2Base

var timerTotal:float = 3.0

func _init() -> void:
	id = "Wait"

func setTimer(_t:float):
	timerTotal = _t

func onStart():
	super.onStart()
	pushDelay(timerTotal)
	pushCompleteStatus()

func getDebugText() -> String:
	return "Waiting:"+strSmart(timerTotal)
