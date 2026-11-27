class_name GangAlly
extends Actor
## A gang member who fights beside you when your HELPFUL meter is HIGH (see Meter).
## Walks to the nearest enemy and hits it every 1.4 s. Enemies ignore it.

const SPEED := 58.0
const HIT := 4.0

var id := ""
var cd := 0.8


func _ready() -> void:
	room = fight.room
	set_look(Roster.get_char(id).look)


func _process(delta: float) -> void:
	queue_redraw()
	if fight == null or fight.over or Fx.frozen() or get_tree().paused:
		step_anim(delta, false)
		return
	delta = Fx.dt(delta)
	tick_effects(delta)
	cd -= delta
	var target: Node2D = null
	var best := INF
	for e in fight.enemies:
		if is_instance_valid(e) and not e.dead and e.position.distance_to(position) < best:
			best = e.position.distance_to(position)
			target = e
	if target == null:
		step_anim(delta, false)
		return
	var to: Vector2 = target.position - position
	facing = to.normalized()
	if to.length() > 14.0:
		move_by(facing * SPEED * delta)
		step_anim(delta, true)
	else:
		step_anim(delta, false)
		if cd <= 0.0:
			cd = 1.4
			target.take_hit(HIT * (1.0 + 0.1 * (Game.sem - 1)), facing, false)
