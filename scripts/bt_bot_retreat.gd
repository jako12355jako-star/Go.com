extends ActionLeaf
## Beehave action (INT4, Beehave 2.9.3): decide RETREAT. Writes
## bt_mode="retreat" on the blackboard; bot.gd executes the
## retreat (real-cover move or flee + callouts) in its own
## _physics_process. Returns SUCCESS immediately — the movement
## is executed by the bot, not by this leaf.

func tick(_actor: Node, blackboard: Blackboard) -> int:
	blackboard.set_value("bt_mode", "retreat")
	return SUCCESS
