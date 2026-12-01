extends RefCounted
## The Garden Engine's board: a pachinko field whose pegs are the live cells of
## Conway's Life. The automaton keeps growing while the ball falls, so the same
## seed and generation always give the same run.
##
## Board space: x runs 0..COLS across, y runs 0..ROWS down, one unit per cell. A
## live cell at (col, row) is a peg at (col + .5, row + .5). Gravity pulls +y. The
## ball enters from a chute above column two and must land in the middle pocket
## (the seed vault) to win; the outer pockets drain it.
##
## The simulation is deterministic and free of nodes, so it runs in tests and in
## headless tuning without a renderer. The scene calls advance() with fixed steps.

const COLS := 9
const ROWS := 12

const PEG_RADIUS := 0.20
const BALL_RADIUS := 0.19
const GRAVITY := 24.0
const PEG_BOUNCE := 0.46
const WALL_BOUNCE := 0.28
const TANGENT_KEEP := 0.93
const MAX_SPEED := 18.0

## The automaton beats at this rate once the ball is away.
const CA_BEAT := 0.55
const CA_START := 0.35

const SEPARATOR_X := [3.0, 6.0]
const SEPARATOR_HALF := 0.07
const SEPARATOR_TOP := ROWS - 1.25

const CHUTE_COL := 2   ## The chute's guide: no peg ever stands in these cells.
const CHUTE_ROWS := 3
const CHUTE_X := 2.5
const SPAWN_Y := 0.3
const SPAWN_VX := 0.15
const SPAWN_VY := 0.0

const MAX_FALL := 30.0
const STILL_SPEED := 0.06
const STILL_TIME := 2.4
const TRAIL_EVERY := 0.03
const TRAIL_LENGTH := 46
const STEP := 1.0 / 120.0

## The starting garden: a small, quiet pattern with nothing above the chute.
## Rows are written top to bottom; X is a live cell.
const SEED_ROWS := [
	".........",
	".........",
	".....XX..",
	"....XX...",
	".....X...",
	".........",
	".........",
	".........",
	".........",
	".........",
	".........",
	".........",
]

enum Outcome { NONE, JACKPOT, LEFT, RIGHT, STUCK, TIMEOUT }

var cells := PackedByteArray()   ## Current generation, row-major.
var generation := 0
var ball_active := false
var ball_pos := Vector2.ZERO
var ball_vel := Vector2.ZERO
var elapsed := 0.0
var outcome := Outcome.NONE
var trail := PackedVector2Array()
var bounces := 0                 ## Peg and wall contacts, for the scene's ticks.
var ca_clock := 0.0
var _still := 0.0
var _trail_clock := 0.0


func _init() -> void:
	reset()


## The unfallen board: the seed at generation zero, no ball.
func reset() -> void:
	cells = seed_cells()
	generation = 0
	ball_active = false
	ball_pos = Vector2(CHUTE_X, SPAWN_Y)
	ball_vel = Vector2.ZERO
	elapsed = 0.0
	outcome = Outcome.NONE
	trail = PackedVector2Array([ball_pos])
	bounces = 0
	ca_clock = 0.0
	_still = 0.0
	_trail_clock = 0.0


static func seed_cells() -> PackedByteArray:
	var result := PackedByteArray()
	result.resize(COLS * ROWS)
	for row in ROWS:
		var line: String = SEED_ROWS[row]
		for col in COLS:
			result[row * COLS + col] = 1 if line[col] == "X" else 0
	return result


static func index_of(col: int, row: int) -> int:
	return row * COLS + col


static func peg_at(col: int, row: int) -> Vector2:
	return Vector2(col + 0.5, row + 0.5)


func is_alive(col: int, row: int) -> bool:
	return col >= 0 and col < COLS and row >= 0 and row < ROWS \
		and cells[index_of(col, row)] != 0


func set_alive(col: int, row: int, alive: bool) -> void:
	if col < 0 or col >= COLS or row < 0 or row >= ROWS:
		return
	cells[index_of(col, row)] = 1 if alive else 0


## The top row is the chute's housing, so it never takes a peg.
static func can_plant(col: int, row: int) -> bool:
	return col >= 0 and col < COLS and row >= 0 and row < ROWS \
		and not (col == CHUTE_COL and row < CHUTE_ROWS)


func toggle(col: int, row: int) -> bool:
	if not can_plant(col, row):
		return false
	var now := not is_alive(col, row)
	set_alive(col, row, now)
	return now


func live_count() -> int:
	var count := 0
	for value in cells:
		if value != 0:
			count += 1
	return count


## One generation of Conway's Life (B3/S23). The board has hard edges: everything
## outside it is dead, so the pattern cannot wrap round.
func step() -> void:
	var previous := cells
	var next := PackedByteArray()
	next.resize(COLS * ROWS)
	for row in ROWS:
		for col in COLS:
			var n := 0
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					if is_alive(col + dx, row + dy):
						n += 1
			var here := previous[index_of(col, row)] != 0
			next[index_of(col, row)] = 1 if (here and (n == 2 or n == 3)) or (not here and n == 3) else 0
	cells = next
	generation += 1
	_clear_ball_from_new_pegs(previous)


## Puts the ball in the chute and lets the garden grow underneath it.
func drop() -> void:
	reset_ball()
	ball_active = true


## Puts the ball back in the chute without touching the garden.
func reset_ball() -> void:
	ball_pos = Vector2(CHUTE_X, SPAWN_Y)
	ball_vel = Vector2(SPAWN_VX, SPAWN_VY)
	elapsed = 0.0
	outcome = Outcome.NONE
	trail = PackedVector2Array([ball_pos])
	ca_clock = 0.0
	_still = 0.0
	_trail_clock = 0.0
	bounces = 0
	ball_active = false


func is_done() -> bool:
	return outcome != Outcome.NONE


## Advances the run by `delta` seconds in fixed steps. A frame-rate change cannot
## change the outcome because the arithmetic is stepped on STEP.
func advance(delta: float) -> void:
	if not ball_active or is_done():
		return
	var left := maxf(delta, 0.0)
	var guard := 0
	while left > 0.0 and guard < 4096 and not is_done():
		var h := minf(left, STEP)
		_integrate(h)
		left -= h
		guard += 1


func _integrate(dt: float) -> void:
	elapsed += dt
	ball_vel.y += GRAVITY * dt
	ball_vel = ball_vel.limit_length(MAX_SPEED)
	ball_pos += ball_vel * dt

	_collide_walls()
	_collide_pegs()
	_collide_separators()
	_trail(dt)

	ca_clock += dt
	if elapsed >= CA_START and ca_clock >= CA_BEAT:
		ca_clock -= CA_BEAT
		step()

	if ball_pos.y > ROWS + 0.2:
		_finish_pocket()
	elif elapsed >= MAX_FALL:
		outcome = Outcome.TIMEOUT
		ball_active = false
	elif ball_vel.length() < STILL_SPEED:
		_still += dt
		if _still >= STILL_TIME:
			outcome = Outcome.STUCK
			ball_active = false
	else:
		_still = 0.0


func _collide_walls() -> void:
	if ball_pos.x < BALL_RADIUS:
		ball_pos.x = BALL_RADIUS
		if ball_vel.x < 0.0:
			ball_vel.x = -ball_vel.x * WALL_BOUNCE
			bounces += 1
	elif ball_pos.x > COLS - BALL_RADIUS:
		ball_pos.x = COLS - BALL_RADIUS
		if ball_vel.x > 0.0:
			ball_vel.x = -ball_vel.x * WALL_BOUNCE
			bounces += 1


func _collide_pegs() -> void:
	var reach := PEG_RADIUS + BALL_RADIUS
	for row in ROWS:
		for col in COLS:
			if cells[index_of(col, row)] == 0:
				continue
			_bounce_off_point(peg_at(col, row), reach, PEG_BOUNCE)


func _collide_separators() -> void:
	for sx: float in SEPARATOR_X:
		var nearest := Vector2(
			clampf(ball_pos.x, sx - SEPARATOR_HALF, sx + SEPARATOR_HALF),
			clampf(ball_pos.y, SEPARATOR_TOP, ROWS + 2.0))
		_bounce_off_point(nearest, BALL_RADIUS, WALL_BOUNCE)


## Circle-vs-point contact: move the ball out and reflect its inward velocity.
func _bounce_off_point(center: Vector2, reach: float, bounce: float) -> void:
	var offset := ball_pos - center
	var distance := offset.length()
	if distance >= reach:
		return
	var normal := offset / distance if distance > 0.00001 else Vector2.RIGHT
	ball_pos = center + normal * (reach + 0.0005)
	var inward := ball_vel.dot(normal)
	if inward < 0.0:
		ball_vel -= normal * inward * (1.0 + bounce)
		ball_vel = normal * ball_vel.dot(normal) + (ball_vel - normal * ball_vel.dot(normal)) * TANGENT_KEEP
		bounces += 1


## A cell that is born under the ball pushes it clear rather than trapping it.
func _clear_ball_from_new_pegs(previous: PackedByteArray) -> void:
	if not ball_active:
		return
	var reach := PEG_RADIUS + BALL_RADIUS
	for row in ROWS:
		for col in COLS:
			var i := index_of(col, row)
			if cells[i] == 0 or previous[i] != 0:
				continue
			var offset := ball_pos - peg_at(col, row)
			if offset.length() >= reach:
				continue
			var normal := offset.normalized() if offset.length() > 0.00001 else Vector2.RIGHT
			ball_pos = peg_at(col, row) + normal * (reach + 0.002)
			if ball_vel.dot(normal) < 0.0:
				ball_vel -= normal * ball_vel.dot(normal) * 1.4


func _finish_pocket() -> void:
	ball_active = false
	if ball_pos.x < SEPARATOR_X[0]:
		outcome = Outcome.LEFT
	elif ball_pos.x < SEPARATOR_X[1]:
		outcome = Outcome.JACKPOT
	else:
		outcome = Outcome.RIGHT


func _trail(dt: float) -> void:
	_trail_clock += dt
	if _trail_clock < TRAIL_EVERY:
		return
	_trail_clock = 0.0
	trail.append(ball_pos)
	if trail.size() > TRAIL_LENGTH:
		trail.remove_at(0)


## The pocket name for a finished (or running) ball, for the scene and tests.
func pocket() -> String:
	match outcome:
		Outcome.JACKPOT:
			return "jackpot"
		Outcome.LEFT:
			return "left"
		Outcome.RIGHT:
			return "right"
		Outcome.STUCK:
			return "stuck"
		Outcome.TIMEOUT:
			return "timeout"
	return ""


func won() -> bool:
	return outcome == Outcome.JACKPOT


## Plain data for the save file, or {} after a win.
func save_state() -> Dictionary:
	return {"gen": generation, "cells": to_text(cells)}


func load_state(state: Dictionary) -> void:
	var gen := int(state.get("gen", 0))
	var parsed := from_text(str(state.get("cells", "")))
	if parsed.size() == COLS * ROWS:
		cells = parsed
		generation = maxi(gen, 0)
	else:
		reset()


static func to_text(board: PackedByteArray) -> String:
	var text := ""
	for value in board:
		text += "1" if value != 0 else "0"
	return text


static func from_text(text: String) -> PackedByteArray:
	var result := PackedByteArray()
	if text.length() != COLS * ROWS:
		return result
	result.resize(COLS * ROWS)
	for i in COLS * ROWS:
		if text[i] != "0" and text[i] != "1":
			return PackedByteArray()
		result[i] = 1 if text[i] == "1" else 0
	return result
