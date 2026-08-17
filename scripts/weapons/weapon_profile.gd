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
@export_range(0.0, 2.0, 0.01) var barrel_offset_m: float = 0.0
@export_range(-1.0, 1.0, 0.01) var muzzle_lateral_correction_m: float = 0.0
@export_range(0.0, 60.0, 0.5) var spread_degrees: float = 0.0
@export var continuous_fire: bool = false
@export_range(0, 200, 1) var magazine_capacity: int = 0
@export_range(0.1, 20.0, 0.1) var magazine_reload_time: float = 4.0
@export var requires_charge: bool = false
@export_range(0.05, 5.0, 0.05) var charge_time: float = 1.05
@export_range(0.0, 8.0, 0.05) var charge_light_energy: float = 2.4
@export_range(1.0, 16.0, 0.1) var charge_light_range: float = 7.2
@export var pierces_tanks: bool = false
@export var auto_aim_enabled: bool = true
@export_range(0.0, 20.0, 0.25) var auto_aim_horizontal_degrees: float = 7.0
@export_range(0.0, 30.0, 0.25) var auto_aim_vertical_degrees: float = 18.0
@export_range(0.0, 100000.0, 10.0) var impact_impulse: float = 4700.0
@export_range(0.0, 100000.0, 10.0) var recoil_impulse: float = 1550.0
@export_range(1.0, 8.0, 0.1) var recoil_angular_multiplier: float = 2.6
@export_range(0.0, 1.0, 0.01) var body_recoil_multiplier: float = 0.20
@export_range(1.0, 360.0, 1.0) var turret_rotation_speed_degrees: float = 52.0
@export_range(0.0, 1.0, 0.01) var critical_chance: float = 0.0
@export_range(1.0, 5.0, 0.05) var critical_damage_multiplier: float = 2.0
@export_range(0.0, 20.0, 0.1) var burning_damage_per_second: float = 0.0
@export_range(0.0, 10.0, 0.1) var burning_duration: float = 0.0
@export_range(0.0, 30.0, 0.1) var splash_radius_m: float = 0.0
@export_range(0.0, 1.0, 0.01) var splash_damage_multiplier: float = 0.0
@export_range(0.0, 1.0, 0.01) var splash_impulse_multiplier: float = 0.35
@export_range(0.0, 1.0, 0.01) var splash_self_damage_multiplier: float = 0.0

@export_group("Visual effects")
@export_file("*.png", "*.webp") var muzzle_flash_texture_path: String
@export_range(0.001, 0.1, 0.001) var muzzle_pixel_size: float = 0.018
@export var muzzle_tint: Color = Color.WHITE
@export_file("*.png", "*.webp") var impact_texture_path: String
@export_range(1, 128, 1) var impact_frames: int = 23
@export_range(1.0, 120.0, 1.0) var impact_fps: float = 42.0
@export_range(0.001, 0.1, 0.001) var impact_pixel_size: float = 0.009
@export var impact_tint: Color = Color.WHITE
@export_file("*.png", "*.webp") var beam_texture_path: String
@export_range(0.001, 0.1, 0.001) var beam_pixel_size: float = 0.012
@export var beam_tint: Color = Color.WHITE
@export_range(0.05, 4.0, 0.01) var beam_duration: float = 0.38
@export_range(1.0, 12.0, 0.05) var beam_spread_multiplier: float = 3.0
@export_file("*.png", "*.webp") var charge_part1_texture_path: String
@export_file("*.png", "*.webp") var charge_part2_texture_path: String
@export_file("*.png", "*.webp") var charge_part3_texture_path: String
@export_file("*.png", "*.webp") var projectile_texture_path: String
@export_file("*.png", "*.webp") var projectile_launch_texture_path: String
@export_range(1, 32, 1) var projectile_frames: int = 1
@export_range(1.0, 120.0, 1.0) var projectile_fps: float = 30.0
@export var projectile_start_tint: Color = Color.WHITE
@export var projectile_end_tint: Color = Color.WHITE
@export_range(0.0, 0.5, 0.01) var projectile_color_hold_duration: float = 0.05
@export_range(0.0, 1.0, 0.01) var projectile_launch_duration: float = 0.0

@export_group("Firebird stream")
@export_range(1, 32, 1) var flame_frames: int = 10
@export_range(1.0, 120.0, 1.0) var flame_fps: float = 35.0
@export_range(0.001, 0.1, 0.001) var flame_pixel_size: float = 0.022
@export_range(1.0, 80.0, 0.5) var flame_speed: float = 20.0
@export_range(0.1, 3.0, 0.05) var flame_lifetime: float = 0.55
@export_range(1.0, 120.0, 1.0) var flame_particles_per_second: float = 55.0

@export_group("Audio")
@export_file("*.wav", "*.ogg", "*.mp3") var shot_sound_path: String
@export_file("*.wav", "*.ogg", "*.mp3") var impact_sound_path: String
@export_range(-80.0, 12.0, 0.1) var shot_volume_db: float = -4.0
@export_range(1.0, 500.0, 1.0) var audible_distance_m: float = 90.0
