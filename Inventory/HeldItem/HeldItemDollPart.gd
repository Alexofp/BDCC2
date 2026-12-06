extends DollPart

@onready var right_hand: DollAttachTo = %RightHand
var currentItem:Node3D
var currentScenePath:String = ""

func onSpawn(_genericType:int, _bodypartSlot:int, _id:String):
	updateHeldItem()

func updateHeldItem():
	var theHeldInfo:HeldItemInfo = getHeldItemInfo()
	if(!theHeldInfo):
		return
	var theScenePath:String = theHeldInfo.itemScene
	if(theScenePath == currentScenePath):
		return
	currentScenePath = theScenePath
	
	if(currentItem):
		currentItem.name += "_TO_DELETE"
		currentItem.queue_free()
		currentItem = null
	if(theScenePath.is_empty()):
		return
		
	var theCurrentItemScene:PackedScene = await GlobalRegistry.loadThreaded(theScenePath)
	if(!theCurrentItemScene || theScenePath != currentScenePath):
		return
	if(currentItem):
		currentItem.name += "_TO_DELETE"
		currentItem.queue_free()
		currentItem = null
	currentItem = theCurrentItemScene.instantiate()
	# Position it correctly
	if(currentItem is DollHeldItem):
		currentItem.transform = currentItem.holdMarker.transform.inverse()
	
	right_hand.add_child(currentItem)
	

func getHeldItemInfo() -> HeldItemInfo:
	var theGenericPart:GenericPart = getPart()
	if(!theGenericPart || !(theGenericPart is GenericItemPart)):
		return
	var theItemGenericPart:GenericItemPart = theGenericPart
	var theItem:ItemBase = theItemGenericPart.getItem()
	if(!theItem):
		return
	var theHeldInfo:HeldItemInfo = theItem.getHeldItemInfo()
	return theHeldInfo
