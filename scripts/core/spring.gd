## Damped spring integration that stays stable at any frame time (substeps + semi-implicit Euler).
class_name Spring

const MAX_STEP := 1.0 / 120.0


## Advances a spring at `value` with `velocity` toward 0. Returns Vector2(value, velocity).
static func step(value: float, velocity: float, stiffness: float, damping: float, delta: float) -> Vector2:
	var remaining := minf(delta, 0.25)   # ignore huge hitches entirely
	while remaining > 0.0:
		var h := minf(remaining, MAX_STEP)
		velocity += (-stiffness * value - damping * velocity) * h
		value += velocity * h
		remaining -= h
	return Vector2(value, velocity)
