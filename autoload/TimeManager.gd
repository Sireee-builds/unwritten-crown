extends Node
## The in-game clock (GDD section 31). Time flows while the player is out in
## the world: a day lasts about 16 minutes and a night about 5. Gathering,
## crafting, travelling and sleeping also move it on. Menus and conversations
## hold it still.

signal time_changed(day: int, minute_of_day: int)
signal period_changed(period: Period)
signal day_started(day: int)

enum Period { MORNING, AFTERNOON, EVENING, NIGHT }

const MINUTES_PER_DAY := 24 * 60
const START_MINUTE := 6 * 60
const PERIOD_NAMES := {
	Period.MORNING: "Morning",
	Period.AFTERNOON: "Afternoon",
	Period.EVENING: "Evening",
	Period.NIGHT: "Night",
}
## Starting costs in minutes; balanced during playtesting.
const ACTIVITY_MINUTES := {
	&"gather": 10,
	&"craft": 30,
	&"travel_short": 30,
	&"travel_long": 60,
}

var day := 1
var minute_of_day := START_MINUTE
var paused := false
var _part := 0.0  # of the next minute, 0..1

## Game minutes that pass in one second.
const DAY_FLOW := 1.0
const NIGHT_FLOW := 1.6


## Time passing by itself, called every frame by the world.
func flow(delta: float) -> void:
	if paused:
		return
	_part += delta * (NIGHT_FLOW if period() == Period.NIGHT else DAY_FLOW)
	if _part >= 1.0:
		var whole := int(_part)
		_part -= whole
		advance(whole)


## The minute of the day with its fraction, so that light changes smoothly.
func exact_minute() -> float:
	return minute_of_day + _part


func period() -> Period:
	return period_for(minute_of_day)


static func period_for(minute: int) -> Period:
	var hour := minute / 60
	if hour >= 6 and hour < 12:
		return Period.MORNING
	if hour >= 12 and hour < 18:
		return Period.AFTERNOON
	if hour >= 18 and hour < 22:
		return Period.EVENING
	return Period.NIGHT


func period_name() -> String:
	return PERIOD_NAMES[period()]


func absolute_minutes() -> int:
	return (day - 1) * MINUTES_PER_DAY + minute_of_day


## Moves the clock forward. Returns false (and does nothing) while paused.
func advance(minutes: int) -> bool:
	if paused or minutes <= 0:
		return false
	var old_period := period()
	var total := minute_of_day + minutes
	var days_passed := total / MINUTES_PER_DAY
	minute_of_day = total % MINUTES_PER_DAY
	for i in days_passed:
		day += 1
		day_started.emit(day)
	time_changed.emit(day, minute_of_day)
	if period() != old_period:
		period_changed.emit(period())
	return true


func advance_activity(activity: StringName) -> bool:
	return advance(ACTIVITY_MINUTES.get(activity, 0))


## Sleeping always ends at 6 AM on the next morning.
func sleep() -> void:
	var minutes := MINUTES_PER_DAY - minute_of_day + START_MINUTE
	if minute_of_day < START_MINUTE:
		minutes = START_MINUTE - minute_of_day
	advance(minutes)


func time_string() -> String:
	var hour := minute_of_day / 60
	var minute := minute_of_day % 60
	var suffix := "AM" if hour < 12 else "PM"
	var display_hour := hour % 12
	if display_hour == 0:
		display_hour = 12
	return "%d:%02d %s" % [display_hour, minute, suffix]


func to_dict() -> Dictionary:
	return {"day": day, "minute": minute_of_day}


func from_dict(data: Dictionary) -> void:
	day = maxi(1, int(data.get("day", 1)))
	minute_of_day = clampi(int(data.get("minute", START_MINUTE)), 0, MINUTES_PER_DAY - 1)
	time_changed.emit(day, minute_of_day)


func reset() -> void:
	day = 1
	minute_of_day = START_MINUTE
	_part = 0.0
	paused = false
