class_name StationSound
extends AmbienceMixer
## M002: The Old Station's sound. Ventilation and the hum of equipment
## everywhere; radio static and the receivers in the Listening Room; the
## boiler in the basement; the town outside (distant traffic by day, wind,
## a dog, an owl by night). Every minute or so, the signal comes through
## the static. Placeholder sounds, replaceable through custom/audio/.


func _ready() -> void:
	super()
	bed("hq/vent", -24.0)
	bed("ambient/traffic_far", -22.0, "day")
	bed("ambient/wind", -24.0)
	bed("ambient/forest_bed", -30.0, "night")
	loop_at("hq/radio_static", Vector3(29.6, 4.4, 14.8), -8.0, 3.0, "", 26.0)
	loop_at("ambient/hum", Vector3(26.6, 4.0, 16.3), -16.0, 2.0, "", 14.0)
	loop_at("ambient/hum", Vector3(22.0, 1.2, 6.4), -10.0, 3.0, "", 22.0)          # the boiler
	loop_at("ambient/hum", Vector3(11.8, 6.6, 12.0), -22.0, 2.0, "", 12.0)         # the workshop tube
	loop_at("ambient/tv_static", Vector3(11.5, 8.0, 17.4), -22.0, 2.0, "night", 12.0)
	event("hq/signal", 3, Vector2(35.0, 70.0), -6.0, "", Vector3(29.6, 4.4, 14.8), 0.0, 6.0)
	event("hq/relay", 1, Vector2(6.0, 18.0), -16.0, "", Vector3(30.4, 4.0, 14.6), 0.0, 3.0)
	event("ambient/creak", 4, Vector2(12.0, 30.0), -14.0, "", Vector3.INF, 8.0, 4.0)
	event("town/car_pass", 2, Vector2(14.0, 40.0), -10.0, "day", Vector3(18.0, 3.5, 29.0), 0.0, 10.0)
	event("town/car_pass", 2, Vector2(40.0, 90.0), -12.0, "night", Vector3(18.0, 3.5, 29.0), 0.0, 10.0)
	event("ambient/dog", 2, Vector2(40.0, 90.0), -18.0, "night", Vector3.INF, 60.0, 12.0)
	event("ambient/owl", 3, Vector2(30.0, 70.0), -18.0, "night", Vector3.INF, 50.0, 12.0)
	event("town/birds", 3, Vector2(8.0, 20.0), -16.0, "day", Vector3.INF, 30.0, 10.0)
