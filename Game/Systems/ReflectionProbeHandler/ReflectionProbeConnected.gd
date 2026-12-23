extends ReflectionProbe
class_name ReflectionProbeConnected

func _ready() -> void:
	if(!visible):
		return
	OPTIONS.changedGISetting.connect(updateProbe)
	updateProbe()

func updateProbe():
	var isSDFGI:bool = OPTIONS.graphics.isDynamicGIEnabled()
	
	if(isSDFGI):
		visible = false
	else:
		visible = true
