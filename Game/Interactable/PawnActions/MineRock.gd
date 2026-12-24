extends PawnActionBase

func _init() -> void:
	id = "MineRock"

func getVisibleName(_context:PawnActionContext) -> String:
	return "Mine rock"

func canDoAction(_context:PawnActionContext) -> bool:
	if(!_context.target):
		return false
	if(_context.pawn.getSitPropHandler() != _context.target):
		return false
	return true

func doAction(_context:PawnActionContext) -> bool:
	startDelayedAction("{user.You} {user.youAre} mining ore!", _context, GM.GB.mineableRockTime, _context.args).setUserMove(ActionSystemEntry.MOVE_NO_MOVEMENT)
	return true

func doDelayedAction(_context:PawnActionContext) -> bool:
	_context.pawn.addCredits(1)
	_context.pawn.sendToChat("You earned a credit for mining ore.")
	if(_context.target):
		_context.target.doMine(_context.pawn)
		if(!_context.target.canBeMined()):
			_context.pawn.sendToChat("This rock has been exhausted!")
			_context.pawn.getUpFromSittingOnSomething()
	return true

func onDelayedActionCancelled(_context:PawnActionContext) -> bool:
	_context.pawn.getUpFromSittingOnSomething()
	#return true
	return false
