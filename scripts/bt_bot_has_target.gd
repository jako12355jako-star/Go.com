extends ConditionLeaf
## Beehave condition (INT4, Beehave 2.9.3): SUCCESS when this
## bot currently has a live target (bot.gd bt_has_target).
## Without a target the combat branch cannot run, so this FAILs
## and the tree falls through to patrol.

func tick(actor: Node, _blackboard: Blackboard) -> int:
	if actor == null or not actor.has_method("bt_has_target"):
		return FAILURE
	if actor.bt_has_target():
		return SUCCESS
	return FAILURE
