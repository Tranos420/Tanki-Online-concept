class_name TankTrackMixer
extends RefCounted


static func mix(throttle: float, steering: float, moving_steering_mix: float) -> Vector2:
	var steering_amount := steering
	if absf(throttle) > 0.05:
		steering_amount *= moving_steering_mix

	var left_track := clampf(throttle + steering_amount, -1.0, 1.0)
	var right_track := clampf(throttle - steering_amount, -1.0, 1.0)
	return Vector2(left_track, right_track)


static func drive_command(tracks: Vector2) -> float:
	return (tracks.x + tracks.y) * 0.5


static func yaw_command(tracks: Vector2) -> float:
	return clampf(tracks.y - tracks.x, -1.0, 1.0)
