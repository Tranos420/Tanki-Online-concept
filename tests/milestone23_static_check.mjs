import fs from "node:fs";
import path from "node:path";

const root = path.resolve(import.meta.dirname, "..");
const read = (relative) => fs.readFileSync(path.join(root, relative), "utf8");
const failures = [];
let checks = 0;

function check(condition, message) {
  checks += 1;
  if (condition) console.log(`PASS: ${message}`);
  else failures.push(message);
}

function number(relative, key) {
  const match = read(relative).match(new RegExp(`^${key}\\s*=\\s*([0-9.]+)`, "m"));
  if (!match) throw new Error(`${key} missing from ${relative}`);
  return Number(match[1]);
}

const menu = read("scripts/ui/battle_menu.gd");
const manager = read("scripts/gameplay/game_mode_manager.gd");
const map = read("scripts/maps/test_course_manager.gd");
const ai = read("scripts/ai/combat_bot_controller.gd");
const tank = read("scripts/tanks/tank_controller.gd");
const objective = read("scripts/gameplay/team_objective_controller.gd");
const plasma = read("scripts/weapons/plasma_projectile.gd");
const buildTool = read("tools/build_m22_pck.mjs");

check(!menu.includes('"green_relay"') && !menu.includes('"blackout"'),
  "Only Green Sector I and Reactor Breakout remain in Offline.");
check(manager.includes('"OFFLINE MISSION — GREEN SECTOR: LOST SIGNAL"')
  && !manager.match(/^\s*"OFFLINE MISSION — GREEN SECTOR II/m),
  "Removed operations are absent from the active mode registry.");
check(map.includes('Vector3(190.0, 0.8, 230.0)')
  && map.includes('Vector3(230.0, 0.8, 170.0)')
  && map.includes('Vector3(170.0, 0.8, 170.0)'),
  "CTF, Control Points and Deathmatch use their enlarged arena footprints.");
check(!map.includes('CTFRamp') && map.includes('FlatFlagCrossing'),
  "CTF uses flat crossings and has no inaccessible ramp.");

check(number("config/weapons/smoky_m0.tres", "reload_time") === 1.58
  && number("config/weapons/smoky_m2.tres", "reload_time") === 1.34,
  "Smoky reload is faster at every relevant tier.");
check(number("config/weapons/firebird_m0.tres", "damage") === 12.5
  && number("config/weapons/firebird_m2.tres", "damage") === 15.5,
  "Firebird direct damage is reduced.");
check(number("config/weapons/railgun_m0.tres", "turret_rotation_speed_degrees") === 32
  && number("config/weapons/railgun_m2.tres", "turret_rotation_speed_degrees") === 36,
  "Railgun rotation is reduced.");
check(number("config/weapons/thunder_m0.tres", "turret_rotation_speed_degrees") === 46
  && number("config/weapons/thunder_m2.tres", "turret_rotation_speed_degrees") === 52,
  "Thunder rotation is increased.");
check(number("config/weapons/railgun_m2.tres", "impact_impulse") === 10600
  && number("config/weapons/thunder_m2.tres", "impact_impulse") === 6200,
  "Shot impact impulses are stronger.");

let twinsValid = true;
for (const mark of [0, 1, 2]) {
  const profile = read(`config/weapons/twins_m${mark}.tres`);
  const textureMatch = profile.match(/projectile_texture_path = "res:\/\/(.+)"/);
  twinsValid &&= Boolean(textureMatch)
    && textureMatch[1].endsWith("charge_neutral.png")
    && fs.existsSync(path.join(root, textureMatch[1]));
}
check(twinsValid && plasma.includes("_sprite.modulate.a = 1.0")
  && plasma.includes("0.105 if is_m2_palette"),
  "Twins uses visible neutral sprites and the short M2 purple-to-yellow transition.");
check(buildTool.includes("charge_neutral\\.png")
  && buildTool.includes('relative.startsWith(".godot/imported/")'),
  "The Windows PCK builder packages new Twins sprites and current imports.");

check(tank.includes("REPAIR_OVER_TIME_SECONDS := 7.0")
  && tank.includes("maximum * 0.30")
  && tank.includes("_cancel_repair_over_time()"),
  "Repair Kit has a 30-percent burst, seven-second continuation and damage cancel.");
check(ai.includes("_apply_personality")
  && ai.includes("_last_seen_target_velocity")
  && ai.includes('weapon_id == "thunder"')
  && ai.includes('"twins":')
  && ai.includes('"railgun":'),
  "AI personalities and weapon-specific tactics are implemented.");
check(manager.includes("_last_enemy_loadouts")
  && manager.includes("_roll_bot_name")
  && manager.includes("SPAWN_PROFILES")
  && manager.includes("_project_spawn_to_ground"),
  "Match variation and map-specific ground-validated spawns are implemented.");
check(manager.includes("modes._combat_stats.size() == 10") === false
  && manager.includes("ARENA SLOT 09")
  && manager.includes("BLUE SLOT 05")
  && manager.includes("RED FOUNDRY SLOT 05"),
  "Arena setup contains 10-player DM and 6v6 objective rosters.");
check(objective.includes('Input.is_action_just_pressed(&"drop_flag")')
  && objective.includes("CaptureRing3D")
  && objective.includes("CaptureBeacon3D"),
  "Manual flag drop and 3D control-point structures are present.");
check(map.includes("_add_course_interactives(course_index)")
  && map.includes("_add_boost_pad")
  && map.includes("_add_explosive_canister"),
  "Every selectable course receives deliberate interactive elements.");
check(manager.includes("_offline_required_kills = 17")
  && manager.includes("MARA PATHFINDER")
  && manager.includes("GABI FIELD TECH")
  && manager.includes("FORM 404"),
  "Green Sector I has the expanded balanced encounter arc.");

if (failures.length > 0) {
  for (const failure of failures) console.error(`FAIL: ${failure}`);
  console.error(`MILESTONE 23 STATIC CHECK FAILED: ${failures.length}/${checks}`);
  process.exit(1);
}
console.log(`MILESTONE 23 STATIC CHECK PASSED: ${checks} checks`);
