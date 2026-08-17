import fs from "node:fs";
import path from "node:path";

const projectRoot = path.resolve(process.argv[2] ?? ".");
const read = (relative) => fs.readFileSync(path.join(projectRoot, relative), "utf8");
const checks = [];

function check(condition, message) {
  if (!condition) throw new Error(`Milestone 23 contract failed: ${message}`);
  checks.push(message);
}

function property(relative, name) {
  const source = read(relative);
  const match = source.match(new RegExp(`^${name}\\s*=\\s*(.+)$`, "m"));
  if (!match) throw new Error(`Missing ${name} in ${relative}`);
  return match[1].trim();
}

function numberProperty(relative, name) {
  const value = Number.parseFloat(property(relative, name));
  if (!Number.isFinite(value)) throw new Error(`Invalid ${name} in ${relative}`);
  return value;
}

function functionBody(source, functionName) {
  const start = source.indexOf(`func ${functionName}`);
  if (start < 0) throw new Error(`Missing function ${functionName}`);
  const next = source.indexOf("\nfunc ", start + 6);
  return source.slice(start, next < 0 ? source.length : next);
}

const weaponFamilies = ["twins", "smoky", "firebird", "thunder", "railgun"];
for (const family of weaponFamilies) {
  const damages = [0, 1, 2].map((mod) =>
    numberProperty(`config/weapons/${family}_m${mod}.tres`, "damage"));
  check(damages[0] <= damages[1] && damages[1] <= damages[2], `${family} upgrades remain ordered`);
  check(damages[2] / damages[0] <= 1.30, `${family} M1/M2 damage gap is compressed`);
}

const oldM0WeaponBaselines = {
  twins: { damage: 18.0, reload: 0.32 },
  smoky: { damage: 55.0, reload: 1.92 },
  thunder: { damage: 122.0, reload: 3.30 },
  railgun: { damage: 235.0, reload: 5.10 },
};
for (const [family, old] of Object.entries(oldM0WeaponBaselines)) {
  const relative = `config/weapons/${family}_m0.tres`;
  check(numberProperty(relative, "damage") > old.damage, `${family} M0 damage is stronger than M22`);
  check(numberProperty(relative, "reload_time") < old.reload, `${family} M0 reload is stronger than M22`);
}

const hullFamilies = [
  ["classic_tanki", 500.0, 11.5],
  ["wasp_light", 380.0, 13.8],
  ["mammoth_heavy", 775.0, 5.7],
];
for (const [family, oldHealth, oldSpeed] of hullFamilies) {
  const files = [
    `config/tanks/${family}.tres`,
    `config/tanks/${family}_m1.tres`,
    `config/tanks/${family}_m2.tres`,
  ];
  const effectiveHealth = files.map((relative) =>
    numberProperty(relative, "maximum_health") / numberProperty(relative, "armor_factor"));
  check(numberProperty(files[0], "maximum_health") > oldHealth, `${family} M0 health is stronger than M22`);
  check(numberProperty(files[0], "maximum_speed") < oldSpeed, `${family} M0 speed is deliberately slower`);
	check(numberProperty(files[0], "maximum_speed") < numberProperty(files[1], "maximum_speed"), `${family} M1 remains faster than M0`);
  check(effectiveHealth[2] / effectiveHealth[0] <= 1.34, `${family} M1/M2 durability gap is compressed`);
}

check(numberProperty("config/weapons/firebird_m0.tres", "damage") <= 14.0, "Firebird M0 direct damage is reduced");
check(numberProperty("config/weapons/firebird_m2.tres", "damage") <= 17.0, "Firebird M2 direct damage is reduced");
check(numberProperty("config/weapons/firebird_m2.tres", "burning_damage_per_second") <= 17.0, "Firebird burn damage is reduced");
check(numberProperty("config/weapons/smoky_m0.tres", "reload_time") <= 1.68, "Smoky M0 reload is faster");
check(numberProperty("config/weapons/smoky_m2.tres", "reload_time") <= 1.48, "Smoky M2 reload is faster");
check(numberProperty("config/weapons/railgun_m0.tres", "turret_rotation_speed_degrees") === 32.0, "Railgun rotation is slower");
check(numberProperty("config/weapons/thunder_m2.tres", "turret_rotation_speed_degrees") === 48.0, "Thunder rotation is faster");
for (const [relative, minimum] of [
  ["config/weapons/twins_m0.tres", 1350.0],
  ["config/weapons/smoky_m0.tres", 3500.0],
  ["config/weapons/thunder_m0.tres", 5000.0],
  ["config/weapons/railgun_m0.tres", 9000.0],
]) check(numberProperty(relative, "impact_impulse") >= minimum, `${relative} has stronger physics impact`);

const twinsM2 = read("config/weapons/twins_m2.tres");
check(twinsM2.includes("twins_m1/charge.png"), "Twins M2 uses the lavender launch sheet");
check(property("config/weapons/twins_m0.tres", "projectile_start_tint") === "Color(1, 1, 1, 1)", "Twins M0 starts white and opaque");
check(property("config/weapons/twins_m0.tres", "projectile_end_tint") === property("config/weapons/twins_m1.tres", "projectile_start_tint"), "Twins M0 light blue continues into M1");
check(property("config/weapons/twins_m1.tres", "projectile_end_tint") === property("config/weapons/twins_m2.tres", "projectile_start_tint"), "Twins M1 purple continues into M2");
check(twinsM2.includes("Color(0.82, 0.58, 1, 1)"), "Twins M2 starts purple and opaque");
check(twinsM2.includes("Color(1, 0.94, 0.42, 1)"), "Twins M2 finishes yellow and opaque");
check(numberProperty("config/weapons/twins_m2.tres", "projectile_launch_duration") >= 0.30, "Twins M2 color transition is smooth and long enough to read");
const plasma = read("scripts/weapons/plasma_projectile.gd");
check(plasma.includes("smoothstep") && plasma.includes("sqrt(1.0 - blend)") && !plasma.includes("SphereMesh.new"), "Twins projectiles cross-fade smoothly without a white core");

const tank = read("scripts/tanks/tank_controller.gd");
check(tank.includes("const REPAIR_OVER_TIME_DURATION := 7.0"), "Repair Kit gradual phase lasts seven seconds");
check(tank.includes("handling.maximum_health * 0.30"), "Repair Kit heals 30 percent immediately");
check(tank.includes('_powerup_timers.erase("repair_kit")'), "incoming damage cancels Repair Kit regeneration");
check(tank.includes("paint_profile.get_protection"), "paint protection is applied in the central damage path");
check(tank.includes("linear_velocity *= 0.78") && !functionBody(tank, "apply_death_blast").includes("linear_velocity = Vector3.ZERO"), "wrecks retain and progressively lose momentum");
check(tank.includes("var physical_recoil := impulse * 1.16"), "turret recoil produces a stronger natural hull response");

const input = read("scripts/input/input_bootstrap.gd");
const objectives = read("scripts/gameplay/team_objective_controller.gd");
check(input.includes('&"drop_flag": [KEY_F]'), "F is registered as the manual flag-drop control");
check(input.includes('&"cycle_paint": [KEY_P]'), "P is registered as the paint selector");
check(objectives.includes("func _drop_flag") && objectives.includes("CaptureRing3D") && objectives.includes("CaptureBeacon3D"), "CTF flag drop and 3D control points are implemented");
for (const marker of ["escort_carrier", '"return"', "_get_safe_flag_hold_position"]) {
  check(objectives.includes(marker), `CTF strategy includes ${marker}`);
}

const paintProfile = read("scripts/tanks/tank_paint_profile.gd");
check(paintProfile.includes("0.0, 0.15"), "paint protections are capped at fifteen percent");
for (const paint of ["forest", "arctic", "ember", "amethyst", "graphite"]) {
  const paintSource = read(`config/paints/${paint}.tres`);
  const protections = [...paintSource.matchAll(/"(twins|smoky|firebird|thunder|railgun)"\s*:\s*(0\.\d+)/g)];
  check(protections.length >= 1 && protections.length <= 3, `${paint} protects against one to three turrets`);
  check(protections.every((match) => Number(match[2]) >= 0.05 && Number(match[2]) <= 0.15), `${paint} protections stay in the five-to-fifteen-percent range`);
}

const modes = read("scripts/gameplay/game_mode_manager.gd");
const menu = read("scripts/ui/battle_menu.gd");
check(!menu.includes('"green_relay"') && !menu.includes('"blackout"'), "discarded offline missions are absent from the menu");
check((modes.match(/\{"name":/g) ?? []).length >= 24, "enemy roster contains at least 24 distinct identities");
check(modes.includes("if roster_name not in _recent_enemy_names"), "consecutive matches exclude the previous enemy roster");
check(modes.includes("for spawn_slot in range(2, 10)"), "Deathmatch creates ten tanks total");
check((modes.match(/for slot in range\(1, 6\)/g) ?? []).length >= 2, "CTF and Control Points create 6v6 teams");
check(modes.includes("_offline_required_kills = 16") && modes.includes("RANGER LIA") && modes.includes("SCOUT MIRCEA"), "Green Sector is expanded and has two allies");
check(modes.includes("ground_normal.dot(Vector3.UP) < 0.52") && modes.includes("_active_spawn_map_id()"), "all modes resolve respawns against the active map and stable ground");
check(modes.includes("_get_map_respawn_transform(tank, _active_spawn_map_id())"), "testing and offline deaths use current-map respawns");

const ai = read("scripts/ai/combat_bot_controller.gd");
for (const marker of [
  "personality", "_find_railgun_exit_prediction", "_is_thunder_weapon",
  "_is_twins_weapon", "_find_cover_goal", "_target_visible",
]) check(ai.includes(marker), `AI behavior includes ${marker}`);
check(ai.includes("Thunder always keeps shooting at close range"), "Thunder separates retreat movement from firing");
check(ai.includes("_alert_should_replace_target") && ai.includes("attacker_distance > current_distance + 5.0"), "distant damage alerts do not steal a nearby target");

const courses = read("scripts/maps/test_course_manager.gd");
for (const mapId of [
  "straight", "circuit", "obstacles", "parkour", "steelworks",
  "reactor_canyon", "green_sector", "twin_bridges", "triad_foundry",
]) check(courses.includes(`\"${mapId}\"`), `${mapId} has an authored spawn definition`);
for (const builder of [
  "_build_straight_course", "_build_circuit_course", "_build_obstacle_course",
  "_build_deathmatch_arena", "_build_convoy_canyon", "_build_parkour_ridge",
  "_build_green_sector", "_build_capture_the_flag_arena",
  "_build_control_points_arena",
]) check(functionBody(courses, builder).includes("_add_destructible_prop"), `${builder} contains interactive props`);
const ctfBody = functionBody(courses, "_build_capture_the_flag_arena");
check(ctfBody.includes("Vector3(180.0, 0.8, 220.0)"), "CTF arena is enlarged");
check(ctfBody.includes("FlagBridgeFlat") && !ctfBody.includes("_add_ramp"), "CTF uses flat bridges without the bad ramp");
check(ctfBody.includes("FlagBaseClearZone") && !ctfBody.includes("FlagBaseDeck") && !ctfBody.includes("CTFBaseDefense"), "CTF flag bases have no blocking structure");
check(functionBody(courses, "_build_deathmatch_arena").includes("Vector3(168.0, 0.8, 168.0)"), "Deathmatch arena is enlarged");
check(functionBody(courses, "_build_control_points_arena").includes("Vector3(220.0, 0.8, 160.0)"), "Control Points arena is enlarged");
check(!courses.includes("_add_original_prop") && !courses.includes("defense_point.glb"), "bugged Tanki map props are removed");
check(courses.includes("MAP_MATERIALS.CONCRETE_PATH") && courses.includes("MAP_MATERIALS.METAL_PATH"), "internet map materials are centralized");
check(!objectives.includes("OriginalControlPointModel") && objectives.includes("ConcretePedestal"), "Control Points uses clean procedural 3D objectives");
const tankScene = read("scenes/tank/tank.tscn");
check(!tankScene.includes('[node name="TurretCollider" type="CollisionShape3D" parent="."]') && tankScene.includes("max_contacts_reported = 24"), "tank-on-tank physics permits hull-over-hull climbing");
const visuals = read("scripts/tanks/tank_visual_assembler.gd");
check(visuals.includes("_sync_camera_focus") && visuals.includes("turret_pivot.global_position"), "camera focus follows the imported Mammoth turret mount");
check(!modes.includes("_update_generator_capture") && modes.includes("_resolve_bot_spec"), "obsolete convoy branches are removed and bot setup is deduplicated");

const hitscan = read("scripts/weapons/hitscan_weapon.gd");
check(functionBody(hitscan, "_fire_piercing_hitscan").includes('collider.call("apply_damage"'), "Railgun damages interactive props");
check(fs.existsSync(path.join(projectRoot, "tests/milestone23_test.gd")), "Milestone 23 runtime regression test is included");

console.log(JSON.stringify({ project: projectRoot, checks: checks.length, status: "passed" }));
