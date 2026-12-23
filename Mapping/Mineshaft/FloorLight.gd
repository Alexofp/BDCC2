@tool
extends PropBasic

@onready var spot_light_3d: SpotLight3D = %SpotLight3D
@onready var light_shaft: MeshInstance3D = %LightShaft
@onready var floor_light: MeshInstance3D = %FloorLight

@export var lightColor:Color = Color("00E0FF"):
	set(value):
		lightColor = value
		notifySetEditorValue("lightColor", value)
@export_range(0.0, 2.0, 0.05) var lightSpecular:float = 0.2:
	set(value):
		lightSpecular = value
		notifySetEditorValue("lightSpecular", value)
@export_range(0.0, 500.0, 1.0) var lightRange:float = 15.0:
	set(value):
		lightRange = value
		notifySetEditorValue("lightRange", value)
@export_range(0.0, 100.0, 0.1) var lightEnergy:float = 8.0:
	set(value):
		lightEnergy = value
		notifySetEditorValue("lightEnergy", value)

func getEditorOptionsEasy() -> Dictionary:
	var theSettings:Dictionary =  {
		"lightColor": {type="colorLight"},
		"lightSpecular": {type="float"},
		"lightRange": {type="float"},
		"lightEnergy": {type="float"},
	}
	return theSettings

func applyEditorOption(_id, _value):
	super.applyEditorOption(_id, _value)
	if(_id == "lightColor"):
		if(spot_light_3d):
			spot_light_3d.light_color = _value
		if(light_shaft):
			light_shaft.setColor(_value)
		if(floor_light):
			var theMat:StandardMaterial3D = floor_light.get_surface_override_material(1)
			if(theMat):
				theMat.emission = _value
	if(_id == "lightSpecular"):
		if(spot_light_3d):
			spot_light_3d.light_specular = _value
	if(_id == "lightRange"):
		if(spot_light_3d):
			spot_light_3d.spot_range = _value
	if(_id == "lightEnergy"):
		if(spot_light_3d):
			spot_light_3d.light_energy = _value

func getEditorOptionsID() -> String:
	return EDITOR_OPTIONS_ID_FLOORLIGHT
