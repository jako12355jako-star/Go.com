extends ActionLeaf
## Beehave action (INT4, Beehave 2.9.3): decide PATROL — the
## fall-through when the bot is neither retreating nor in
## combat. Writes bt_mode="patrol" on the blackboard; bot.gd
## wanders to random sanitised points in its _physics_process.
## Returns SUCCESS immediately.

func tick(_actor: Node, blackboard: Blackboard) -> int:
	blackboard.set_value("bt_mode", "patrol")
	return SUCCESS
