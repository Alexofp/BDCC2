extends AIAction2Base

func _init() -> void:
	id = "Obey"
	flags = FLAG_THINK_WHILE_SUBACTION

func tryCombine(_otherAction:AIAction2Base) -> bool:
	return true

func think():
	if(!pawn.submission.isObeying()):
		completeAction()
		return
	var theSubmission:SubmissionHandler = pawn.submission
	var theDomPawn := theSubmission.obeyPawn
	if(!theSubmission.isObeying() || !theDomPawn):
		return
	
	var theTaskID:int = theSubmission.obeyTask
	if(theTaskID == ObeyTask.Look):
		setAction(AIAction.facePawn(theDomPawn))
	elif(theTaskID == ObeyTask.Follow):
		setAction(AIAction.followPawn(theDomPawn, 2.0))
	else:
		setAction(null)
