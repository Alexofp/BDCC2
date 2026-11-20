extends AIAction2Base

var targetPawnID:String = ""

func saveData() -> Dictionary:
	var theData:Dictionary = super.saveData()
	theData["tp"] = targetPawnID
	return theData

func loadData(_data:Dictionary):
	super.loadData(_data)
	targetPawnID = SAVE.loadStr(_data, "tp")

func getTargetPawn() -> CharacterPawn:
	return GM.pawnRegistry.getPawn(targetPawnID)

func _init() -> void:
	id = "Annoyed"

func onStart():
	lookAtPawn(getTargetPawn(), 2.5)
	pushDelay(0.5)
	pushEvent("sayStuff")
	pushDelay(2.5)
	pushCompleteStatus()

func onQueueEvent(_event:String, _args:Array):
	if(_event == "sayStuff"):
		var theTarget:CharacterPawn = getTargetPawn()
		if(theTarget):
			pawn.say(pawn.getReactionText("Annoyed", theTarget))

func think():
	completeAction()
