extends RefCounted
class_name ItemUseContext

const TYPE_SELF:int = 0
const TYPE_SEX_ENGINE:int = 1

var user:CharacterPawn
var target:Node
var type:int = TYPE_SELF

var sexEngine:SexEngine

func toNetwork() -> Array:
	return [
		GI.getUniqueIDOf(user),
		GI.getUniqueIDOf(target),
		type,
		GI.getUniqueIDOf(sexEngine),
	]

static func fromNetwork(_ar:Array) -> ItemUseContext:
	if(_ar.size() < 4):
		return null
	var theContext:ItemUseContext = ItemUseContext.new()
	theContext.user = GI.getNodeByUniqueID(_ar[0])
	theContext.target = GI.getNodeByUniqueID(_ar[1])
	theContext.type = _ar[2]
	theContext.sexEngine = GI.getNodeByUniqueID(_ar[3])
	return theContext

static func makeSelf(_user:CharacterPawn) -> ItemUseContext:
	if(!_user):
		return null
	if(_user.itemUseContextSelf):
		return _user.itemUseContextSelf
	var theNewCotext:ItemUseContext = ItemUseContext.new()
	theNewCotext.user = _user
	theNewCotext.target = _user
	theNewCotext.type = TYPE_SELF
	_user.itemUseContextSelf = theNewCotext
	return theNewCotext

static func makeSex(_sexEngine:SexEngine, _user:SexParticipantInfo, _target:SexParticipantInfo):
	var theNewCotext:ItemUseContext
	if(!_sexEngine.cachedItemUseContext):
		theNewCotext = ItemUseContext.new()
		theNewCotext.sexEngine = _sexEngine
		theNewCotext.type = TYPE_SEX_ENGINE
		_sexEngine.cachedItemUseContext = theNewCotext
	else:
		theNewCotext = _sexEngine.cachedItemUseContext
	theNewCotext.user = _user.getPawn()
	theNewCotext.target = _target.getPawn()
	return theNewCotext

func getTargetPawn() -> CharacterPawn:
	if(!target || !(target is CharacterPawn)):
		return null
	return (target as CharacterPawn)
