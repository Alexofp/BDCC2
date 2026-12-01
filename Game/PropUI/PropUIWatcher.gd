extends Control

var propUI:PropUI
var ui:PropUIControl

#func _ready() -> void:
#	LoadSpreader.register(self)

func _enter_tree() -> void:
	UIHandler.addUI(self, UIHandler.CLOSE_TRYCLOSEMENU_FUNC)

func _exit_tree() -> void:
	UIHandler.removeUI(self)

func tryCloseMenu() -> bool:
	#onClose.emit()
	if(ui):
		ui.onTryCloseByPlayer()
	#else:
	#	visible = false
	return true

func _ready() -> void:
	visible = false

func _process(_delta: float) -> void:
	updatePropUI()

func updatePropUI():
	var thePawn:CharacterPawn = GM.pcPawn
	var thePropUI:PropUI = GM.main.prop_ui_system.getPropForPawn(thePawn) if thePawn else null
	
	if(thePropUI == propUI):
		return
	if(propUI):
		propUI.tree_exiting.disconnect(onPropUIDeleted.bind(propUI))
		if(ui):
			propUI.onGlobalEventSignal.disconnect(ui.onGlobalEvent)
	propUI = thePropUI
	if(ui):
		ui.tree_exiting.disconnect(onPropUIControlDeleted.bind(ui))
		ui.queue_free()
		ui = null
	if(propUI):
		ui = propUI.createUI()
		propUI.tree_exiting.connect(onPropUIDeleted.bind(propUI))
	if(ui):
		propUI.onGlobalEventSignal.connect(ui.onGlobalEvent)
		ui.tree_exiting.connect(onPropUIControlDeleted.bind(ui))
		add_child(ui, true)
		ui.setPropUI(propUI)
		ui.onOpen()
	updateVisibility()

func onPropUIDeleted(_propUI:PropUI):
	updatePropUI()

func onPropUIControlDeleted(_ui:PropUIControl):
	# Send signal to the server that we want to stop interacting
	GM.main.prop_ui_system.askStopPropUI(GM.pcPawn)
	#updatePropUI()
	pass

func updateVisibility():
	visible = (ui != null)
