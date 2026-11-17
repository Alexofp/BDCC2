extends AIEvent
class_name AIEventDelayedActionEnded

var entry:ActionSystemEntry
var result:bool

static func create(_entry:ActionSystemEntry, _result:bool) -> AIEventDelayedActionEnded:
	var theEvent:AIEventDelayedActionEnded = AIEventDelayedActionEnded.new()
	theEvent.entry = _entry
	theEvent.result = _result
	return theEvent
