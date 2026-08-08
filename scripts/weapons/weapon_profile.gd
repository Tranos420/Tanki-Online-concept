class_name WeaponProfile
extends Resource

enum ShotKind { HITSCAN, PROJECTILE }


@export_group("Shot")
@export_range(0.0, 1000.0, 1.0) var damage: float = 55.0
@export_range(0.05, 20.0, 0.01) var reload_time: float = 1.15
@export_range(1.0, 500.0, 1.0) var range_m: float = 120.0
@export var shot_kind: ShotKind = ShotKind.HITSCAN
@export_range(1.0, 200.0, 0.5) var projectile_speed: float = 45.0
@export_range(0.05, 5.0, 0.05) var projectile_radius: float = 0.22
@export var alternate_barrels: bool = false
@export_range(0.0, 100000.0, 10.0) var impact_impulse: float = 4700.0
@export_range(0.0, 100000.0, 10.0) var recoil_impulse: float = 1550.0
@export_range(1.0, 8.0, 0.1) var recoil_angular_multiplier: float = 2.6

@export_group("Visual effects")
@export_file("*.png", "*.webp") var muzzle_flash_texture_path: String
@export_range(0.001, 0.1, 0.001) var muzzle_pixel_size: float = 0.018
@export_file("*.png", "*.webp") var impact_texture_path: String
@export_range(1, 128, 1) var impact_frames: int = 23
@export_range(1.0, 120.0, 1.0) var impact_fps: float = 42.0
@export_range(0.001, 0.1, 0.001) var impact_pixel_size: float = 0.009

@export_group("Audio")
@export_file("*.wav", "*.ogg", "*.mp3") var shot_sound_path: String
@export_file("*.wav", "*.ogg", "*.mp3") var impact_sound_path: String
@export_range(-80.0, 12.0, 0.1) var shot_volume_db: float = -4.0
@export_range(1.0, 500.0, 1.0) var audible_distance_m: float = 90.0
