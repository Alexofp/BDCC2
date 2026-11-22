extends GenericPart
class_name GenericItemPart

#var itemID:String = ""
var itemRef:WeakRef

func setItem(_item:ItemBase):
	itemRef = weakref(_item) if _item else null
	#itemID = _item.id if _item else ""
	id = _item.id if _item else ""

func getItem() -> ItemBase:
	return itemRef.get_ref() if itemRef else null

func getOptionValue(_optionID:String) -> Variant:
	return getItem().get(_optionID)

func setOptionValue(_optionID:String, _value:Variant):
	getItem().setOptionValue(_optionID, _value)

func applyOption(_optionID:String, _value:Variant):
	getItem().set(_optionID, _value)

func getName() -> String:
	return getItem().getName()

func getEditorName() -> String:
	return getName()

func getOptions() -> Dictionary:
	return getItem().getOptions()

func getOptionsFinal() -> Dictionary:
	return getItem().getOptions()

func getScenePath(_slot:int) -> String:
	return getItem().getScenePath(_slot)

func getCharacter() -> BaseCharacter:
	return getItem().getCharacter()
