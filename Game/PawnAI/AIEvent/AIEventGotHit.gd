extends AIEvent
class_name AIEventGotHit

var context:AttackContext

static func create(_context:AttackContext) -> AIEventGotHit:
	var theEvent:AIEventGotHit = AIEventGotHit.new()
	theEvent.context = _context
	return theEvent
