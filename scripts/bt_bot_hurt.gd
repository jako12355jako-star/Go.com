extends ConditionLeaf
## Beehave condition (INT4, Beehave 2.9.3): SUCCESS when this bot
## should be retreating — hurt below its learned retreat
## threshold (or already retreating: hysteresis lives in
## bot.gd, which only leaves retreat above 60 HP). Needs a live
## target: with no target there is nothing to retreat from, so
## this FAILs and the tree falls through to patrol. The bot
## owns the predicate (bot.gd bt_should_retreat); this leaf
## only asks it, so the threshold stays in one place.

func tick(actor: Node, _blackboard: Blackboard) -> int:
	if actor == null or not actor.has_method("bt_should_retreat"):
		return FAILURE
	if actor.bt_should_retreat():
		return SUCCESS
	return FAILURE
