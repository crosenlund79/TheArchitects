class_name TownSound
extends AmbienceMixer
## M002: the town and its countryside. By day: the nature bed, a soft wind,
## birds, cars passing, a dog, the church bell now and then. By night:
## crickets, the forest, owls, a far-off dog, a train horn from the line in
## the south. Placeholder sounds, replaceable through custom/audio/.


func _ready() -> void:
	super()
	bed("town/day_bed", -14.0, "day")
	bed("town/wind_day", -20.0, "day")
	bed("ambient/traffic_far", -26.0, "day")
	bed("town/crickets", -18.0, "night")
	bed("ambient/forest_bed", -16.0, "night")
	bed("ambient/wind", -22.0, "night")
	event("town/birds", 3, Vector2(4.0, 12.0), -12.0, "day", Vector3.INF, 60.0, 30.0)
	event("town/car_pass", 2, Vector2(10.0, 26.0), -10.0, "day", Vector3.INF, 120.0, 40.0)
	event("town/car_pass", 2, Vector2(30.0, 80.0), -14.0, "night", Vector3.INF, 160.0, 40.0)
	event("ambient/dog", 2, Vector2(25.0, 60.0), -14.0, "", Vector3.INF, 200.0, 40.0)
	event("town/bell", 1, Vector2(70.0, 140.0), -10.0, "day", Vector3(1380, 30, 1090), 0.0, 120.0)
	event("town/train_horn", 1, Vector2(60.0, 140.0), -12.0, "night", Vector3(1400, 15, 1580), 0.0, 200.0)
	event("ambient/owl", 3, Vector2(20.0, 50.0), -12.0, "night", Vector3.INF, 150.0, 40.0)
	event("ambient/wildlife", 2, Vector2(40.0, 90.0), -16.0, "night", Vector3.INF, 250.0, 40.0)
	event("ambient/disturbance", 2, Vector2(120.0, 260.0), -18.0, "night", Vector3.INF, 300.0, 60.0)
