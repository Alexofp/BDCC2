extends StatusEffectBase

func _init() -> void:
	id = StatusEffect.RecentlyLooted
	timed = true
	defaultTime = 300.0
	#alwaysChecked = true

func getName() -> String:
	return "Recently looted"

func getDescription() -> String:
	return "You can't be looted again since you got some items stolen from you recently."

func getIconPath() -> String:
	return "res://icon.svg"

func getIconBackgroundColor() -> Color:
	return BG_COLOR_DEBUFF

func prepareBuffs() -> Array[Buff]:
	return [
		#Buffs.SocialInteractionChanceBuff.new("OfferSex", 0.5),
	]

#func onSocialInteractionEnd(_interaction:InteractionSocialBase, _role:int):
#	if(_interaction.id == "OfferSex"):
#		removeMe()
#	elif(_interaction.isFail()):
#		removeMe()
#
#func onSexEngineResult(_result:SexEngineResult):
#	removeMe()
