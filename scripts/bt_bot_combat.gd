extends ActionLeaf
## Beehave action (INT4, Beehave 2.9.3): decide COMBAT. Writes
## bt_mode="combat" on the blackboard; bot.gd executes the
## combat sub-behaviour (hold angle / real cover + peek /
## flank / chase, by learned profile weights) in its own
## _physics_process. Returns SUCCESS immediately.

func tick(_actor: Node, blackboard: Blackboard) -> int:
	blackboard.set_value("bt_mode", "combat")
	return SUCCESS
