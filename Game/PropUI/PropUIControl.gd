extends Control
class_name PropUIControl

var propUI:PropUI

func setPropUI(_propUI:PropUI):
	propUI = _propUI

func onOpen():
	pass

func doAction(_actionID:String, _args:Array = []):
	var thePawn:CharacterPawn = GM.pcPawn
	if(!thePawn || !propUI):
		return
	GM.main.prop_ui_system.doPropUIAction(propUI, thePawn, _actionID, _args)

func onGlobalEvent(_eventID:int, _args:Array):
	pass

func askCloseMe():
	GM.main.prop_ui_system.askStopPropUI(GM.pcPawn)

func onTryCloseByPlayer():
	askCloseMe()
