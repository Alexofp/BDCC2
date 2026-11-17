extends AIEvent
class_name AIEventGoalSwitch

var goal:AIGoalBase

static func create(_goal:AIGoalBase) -> AIEventGoalSwitch:
	var theEvent:AIEventGoalSwitch = AIEventGoalSwitch.new()
	theEvent.goal = _goal
	return theEvent
