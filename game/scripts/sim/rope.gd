class_name SimRope
extends RefCounted
## Halat durumu — docs/faz1/01-fizik-kural-kitabi.md §4.

enum State { FLYING, ATTACHED }

const HOOK_SPEED := 60.0
const MAX_FLY := 0.4
const MIN_LENGTH := 4.0
const SPRING_K := 40.0
const DAMPING := 6.0
const MAX_AGE := 14.0          ## sonra halat çözülür (sonsuza dek çekilmesin)
const OVERLOAD_BREAK := 0.75
const BLOCKED_BREAK := 1.0
const RANGE_BREAK_FACTOR := 2.6
const TOW_LENGTH := 2.5        ## iki gövde arasında kalan çeki boşluğu (m)
const MAX_STRETCH := 2.5       ## halat boyunun en fazla bu kadar üstüne uzayabilir; ötesi gergin bağ (ADR-0038)

var owner: SimBody
var target: SimBody
var state := State.FLYING
var fly_t := 0.0
var fly_total := 0.0
var length := 0.0
var age := 0.0
var overload_t := 0.0
var blocked_t := 0.0
var tension := 0.0          ## kN (görsel ve test için)
var fmax := 10.0

func taut() -> bool:
	return state == State.ATTACHED and owner.pos.distance_to(target.pos) > length

func hook_pos() -> Vector2:
	if state == State.ATTACHED:
		return target.pos
	var k := clampf(fly_t / maxf(fly_total, 0.001), 0.0, 1.0)
	return owner.pos.lerp(target.pos, k)
