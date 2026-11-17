extends AIEvent
class_name AIEventInteractionUpdate

var interaction:InteractionBase

static func create(_interaction:InteractionBase) -> AIEventInteractionUpdate:
	var theEvent:AIEventInteractionUpdate = AIEventInteractionUpdate.new()
	theEvent.interaction = _interaction
	return theEvent
