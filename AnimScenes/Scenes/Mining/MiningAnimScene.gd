extends AnimSceneBase

@onready var sit_spot: PoseSpot = %SitSpot

func _init() -> void:
	id = "mining_anim"
	
	animLibs = ["Poses"]

func setupScene() -> void:
	addSeat("dom", sit_spot)
	
	addState("sit", {
		dom = "Poses/PickaxeMining",
	})
	
	setStartState("sit")
	
