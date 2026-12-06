@tool
extends "res://Game/PawnRegistry/Util/PawnDetectorArea.gd"

@export var notAllowedText:String = "You're not allowed to have a pickaxe here."

func onPawnEnterFunc(_pawn:CharacterPawn):
	super.onPawnEnterFunc(_pawn)
	if(_pawn.isHoldingAPickaxe()):
		_pawn.getInventory().setHeldItem(null)
		_pawn.sendToChat(notAllowedText)
