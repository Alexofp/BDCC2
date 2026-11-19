extends RefCounted
class_name AIGoalBase

var id:String = "error"
var pawn:CharacterPawn
#var savedPlan:AIPlan

var handlingInteractions:Array[String] # The IDs of the interactions that this goal wants to handle the actions of
var mainGoal:bool = true # if false, the goal will only influence the existing actions, not give new ones
var wasDeleted:bool = false
var importantGoal:bool = false
var goalGenerator:String = "" # Which goal generator created us, used to do a callback

var goalOutcome:int = STATUS_UNDECIDED

const STATUS_UNDECIDED:int = -1
const STATUS_FAILED:int = 0
const STATUS_SATISFIED:int = 1
const STATUS_CANCELLED:int = 2

# FUNCTIONS TO OVERRIDE

func saveData() -> Dictionary:
	return {
		gg = goalGenerator,
		go = goalOutcome,
	}

func loadData(_data:Dictionary):
	goalGenerator = SAVE.loadStr(_data, "gg")
	goalOutcome = SAVE.loadInt(_data, "go", STATUS_UNDECIDED)

func getName() -> String:
	return id

# Goals are sorted by priority once a second
# Higher priority -> checked first
func getPriority() -> float:
	return 0.0

func isImpossible() -> bool:
	return false

# Important goals are prioritized no matter what
func isImportant() -> bool:
	return importantGoal

# Add the interaction id into handlingInteractions array first
func getInteractionActionScoreOverride(_interaction:InteractionBase, _action:InteractionAction, _score:float) -> float:
	return _score

# Anyone performing a certain action, called after that action
func handleInteractionAction(_pawn:CharacterPawn, _interaction:InteractionBase, _action:InteractionAction) -> bool:
	return false

func setArgs(_args:Array):
	pass

func start():
	pass

func processRare(_dt:float):
	pass

func isSameAs(_otherGoal:AIGoalBase) -> bool:
	#if(id != _otherGoal.id):
	#	return false
	return false

func getKeepScore() -> float:
	return maxf(getScore() + 0.1, 1.0)

func getScore() -> float:
	return 0.0

func isMainGoal() -> bool:
	return mainGoal

func doThink(_action:AIAction2Base): # used
	_action.setAction(null)

func onAIEvent(_action:AIAction2Base, _aiEvent:AIEvent) -> bool: # used
	return false

func onSubActionEnded(_goalAction:AIAction2Base, _status:int, _action:AIAction2Base, _args:Array) -> bool:
	if(_status == AIAction2Base.STATUS_COMPLETED):
		satisfyGoal()
		return true
	if(!isStaticGoal()): # Something went wrong
		failGoal()
		return true
	return false

func getPlan() -> AIPlan:
	return null

func onPlanCompleted(_plan:AIPlan):
	satisfyGoal()

func onPlanFail(_plan:AIPlan, _failedAction:AIActionBase, _failStatus:int):
	failGoal()

# Not implemented
func onAction(_action:PawnActionBase, _context:PawnActionContext):
	pass

# Not implemented
func onDelayedAction(_action:ActionSystemEntry, _context:PawnActionContext):
	pass

# is actually implemented
func shouldAllowDelayedAction(_action:ActionSystemEntry) -> bool:
	return false

# FUNCTIONS TO OVERRIDE END

func stopMe():
	if(!pawn):
		return
	pawn.ai.goalHandler.removeGoal(self)

func satisfyGoal():
	goalOutcome = STATUS_SATISFIED
	stopMe()

func failGoal():
	goalOutcome = STATUS_FAILED
	stopMe()

func cancelGoal():
	goalOutcome = STATUS_CANCELLED
	stopMe()

func processRareFinal(_dt:float):
	processRare(_dt)

func startFinal():
	start()

func getPawn(_id:String) -> CharacterPawn:
	return GM.main.pawn_registry.getPawn(_id)

func setPawn(_p:CharacterPawn):
	pawn = _p

func makePlan(_id:String = "") -> AIPlan:
	var newPlan:AIPlan = AIPlan.new()
	newPlan.id = _id
	return newPlan

func isStaticGoal() -> bool:
	return false

func handleInteractionEvent(_interaction:InteractionBase, _eventID:String, _args:Array) -> bool:
	return false

func isStartSocialInteraction(_interaction:InteractionBase, _action:InteractionAction, _socialInteractionID:String, _args:Array = []) -> bool:
	if(_interaction.id != "Talking"):
		return false
	if(_action.id != "startSocial"):
		return false
	if(_action.args[0].id != _socialInteractionID):
		return false
	if(_action.args[1] != _args):
		return false
	return true

func isTalkingInteraction(_interaction:InteractionBase) -> bool:
	if(_interaction.id != "Talking"):
		return false
	return true

func isSocialInteraction(_interaction:InteractionBase) -> bool:
	if(_interaction is InteractionSocialBase):
		return true
	return false

func onInteractionEnd(_interaction:InteractionBase, _role:int):
	pass
