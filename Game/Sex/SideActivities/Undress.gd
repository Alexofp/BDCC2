extends SexSideActivity

const ROLE_USER = "user"
const ROLE_TARGET = "target"

func _init():
	id = "Undress"

func getStartActions(_sexEngine:SexEngine, _info:SexParticipantInfo, _target:SexParticipantInfo):
	if(!_info.canDoDomActions() && _info != _target):
		return
	#addAction(action("UNDRESS!").delay(0.3).start(id, {main=_info}))
	var targetChar:BaseCharacter = _target.getChar()
	var targetInv:Inventory = targetChar.getInventory()
	var charCatName:String = targetChar.getName() if _info != _target else "You"
	
	var theContext := getContext()
	for invSlot in targetInv.getEquippedItems():
		var theItem := targetInv.getEquippedItem(invSlot)
		var theItemName := theItem.getName()
		var itemCatName:String = theItem.getName()
		var finalCat:Array[String] = ["Inventory", charCatName, itemCatName]
		
		if(targetInv.isItemCoveredUpByOtherItems(theItem)):
			continue
		
		if(!_info.canDoDomActions() && !_sexEngine.doesItemBelongTo(theItem, _info.getID())):
			continue
		
		if(theItem.canUnequipInSex(theContext)):
			var takeOffScore:float = _info.taskScore(SexTask.Undress, _target)
			if(theItem.isStrapon()):
				#TODO: This seems weird. Can we soft-lock because of this somehow?
				takeOffScore = 1.0 - _info.taskScore(SexTask.WearStrapon, _target)
			addAction(action("Take off")
			.setRoles({ROLE_USER:_info,ROLE_TARGET:_target})
			.setScore(takeOffScore)
			.setCat(finalCat)
			.consent(SexConsentType.Undress, [ROLE_TARGET], conTexts("{user.You} {user.youVerb try|tries} to take off {target.your} "+theItemName+".", "{user.You} {user.youVerb try|tries} to forcefully take off {target.your} "+theItemName+"!"))
			.start(id, {ROLE_USER:_info,ROLE_TARGET:_target}, {action={
				ItemBase.A_NAME: "Unequip",
				ItemBase.A_ACTION: "BASE_unequip",
				ItemBase.A_SEX_DELAY: 0.3,
			}, slot=invSlot}))
		
		#var displaceActions := theItem.getDisplaceActions(theContext)
		var displaceActions := theItem.getDisplaceItemActionsForSex(ItemUseContext.makeSex(_sexEngine, _info, _target))
		for actionEntry:Dictionary in displaceActions:
			var actionName:String = actionEntry.get(ItemBase.A_NAME)#actionEntry["name"]
			
			#var actionID:String = actionEntry["action"]
			var displaceScore:float = _info.taskScore(SexTask.Undress, _target)
			addAction(action(actionName)
			.setRoles({ROLE_USER:_info,ROLE_TARGET:_target})
			.setScore(displaceScore)
			.setCat(finalCat)
			.consent(SexConsentType.Undress, [ROLE_TARGET], conTexts("{user.You} {user.youVerb try|tries} to displace {target.your} "+theItemName+".", "{user.You} {user.youVerb try|tries} to forcefully displace {target.your} "+theItemName+"!"))
			.start(id, {ROLE_USER:_info,ROLE_TARGET:_target}, {action=actionEntry, slot=invSlot}))
	
func start(_roles:Dictionary, _args:Dictionary):
	setupRoles(_roles, [ROLE_USER, ROLE_TARGET])
	
	var invSlot:int = _args["slot"]
	var actionEntry:Dictionary = _args["action"]
	var actionDelay:float = actionEntry.get(ItemBase.A_SEX_DELAY, actionEntry.get(ItemBase.A_DELAY, 0.3))
	
	#addActionText("STARTED THE UNDRESS!")
	pushDelay(actionDelay)
	pushEvent(SexEvent.make("DoUndress", [invSlot, actionEntry]))

func start_event(_event:SexEvent):
	var invSlot:int = _event.args[0]
	
	var userChar:BaseCharacter = getRoleChar(ROLE_USER)
	var targetChar:BaseCharacter = getRoleChar(ROLE_TARGET)
	var targetInv:Inventory = targetChar.getInventory()
	var theItem:ItemBase = targetInv.getEquippedItem(invSlot)
	
	var theActionEntry:Dictionary = _event.args[1]
	var actionID:String = theActionEntry.get(ItemBase.A_ACTION, "")#_event.args[1]
	#var actionArgs:Array = theActionEntry.get(ItemBase.A_ARGS, [])#_event.args[2]
	var theUndressMessage:String = theActionEntry.get(ItemBase.A_SEX_MESSAGE, theActionEntry.get(ItemBase.A_DELAY_MESSAGE, "{user.You} {user.youVerb take} off {target.your} "+theItem.getName()+"!"))#_event.args[3]
	
	doText(ROLE_TARGET, theUndressMessage)
	doHitAnimationRandom(ROLE_TARGET, 0.5)
	
	if(theItem):
		#if(actionID == "BASE_unequip"):
		#	if(theItem.shouldAutoEquipAfterSex()):
		#		addAutoEquipAfterEnd(ROLE_TARGET, invSlot, theItem.uniqueID)
		theItem.doItemActionFinal(ItemUseContext.makeSex(getSexEngine(), getRoleInfo(ROLE_USER), getRoleInfo(ROLE_TARGET)), actionID, theActionEntry)
		#theItem.doDisplaceAction(actionID, actionArgs, getContext())
		if(theItem && !theItem.isEquipped()):
			if(getSexEngine().isItemTemporary(theItem)):
				theItem.removeSelf()
			elif(theItem.isInInventory() && getSexEngine().doesItemBelongTo(theItem, userChar.getID())):
				if(targetInv.removeItem(theItem)):
					userChar.getInventory().addItem(theItem)
			elif(theItem.shouldAutoEquipAfterSex()):
				addAutoEquipAfterEnd(ROLE_TARGET, invSlot, theItem.uniqueID)
	
	endActivity()
