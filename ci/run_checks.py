import os, subprocess, sys, uuid
from pathlib import Path
root = Path(__file__).resolve().parents[1]
override = root / "override.cfg"
previous = override.read_bytes() if override.exists() else None
checks = ["town_integration", "town_connected_walk", "world_smoke", "farming_loop", "fishing", "tea", "mining", "item_moment", "backpack", "storage", "upgrades_weather", "calendar", "routines", "ambient", "progression", "stewardship", "polish", "farm_systems", "region_layout", "daily_polish", "walk_feedback", "home_recovery", "runtime_art", "layout_feedback", "movement_recovery", "open_regions", "feedback_release", "tea_tasting", "door_routes", "town_interiors", "town_activities", "player_feedback", "world_comfort", "indoor_clock", "expansion_fifty", "save_soak", "game_audio", "ranch_services", "everyday_life", "year_cycle", "farm_dog", "story_arc", "home_weather", "recipe_book", "home_expansion", "construction_journal", "everyday_controls", "visual_cues"]
checks[:0] = ["photo_revision", "navigation_edges", "reload_equipment_audit", "connected_save_audit", "world_connections", "outdoor_seam", "relationship_moments", "bench_pose", "village_interactions", "relationships", "local_expansion", "resident_routines", "outdoor_flow", "shrine_falls", "phone_revision", "deep_review", "angled_world", "angled_world_regressions", "phone_feedback"]
checks[:0] = ["soft_shore", "world_access_routes", "tidepool_return", "audio_refresh", "character_visibility", "overhead_fixture_actions", "overhead_consistency", "overhead_interiors", "painted_world", "preview_save_isolation", "connected_pace_audit", "overhead_review", "overhead_playtest"]
checks[:0] = ["resident_frontages", "walk_smoothing", "path_clarity", "polish_pass"]
try:
    checks.append("outdoor_finish")
    checks.append("deep_scan_regressions")
    checks.append("dialogue_resize")
    checks.append("counter_and_conversation")
    checks.append("indoor_commands")
    checks.append("thumb_play")
    checks.append("valley_daily_loop")
    checks.append("seasonal_crops")
    checks.append("october_feedback")
    checks.append("joined_land")
    checks.append("wall_furniture")
    checks.append("door_intent")
    checks.append("door_motion")
    checks.append("tidepool_cove")
    checks.append("world_consistency_audit")
    checks.append("area_memory")
    checks.append("village_traditions")
    only = os.environ.get("FARM_CHECK_ONLY", "")
    if only: checks = only.split(",")
    start = os.environ.get("FARM_CHECK_START", "")
    if start:
        checks = checks[checks.index(start):]
    for name in checks:
        override.write_text('[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="CoastalFarmCI/' + name + '-' + uuid.uuid4().hex + '"\n', encoding="utf-8")
        touch_args = ["--", "--thumb-controls", "--test-session=" + name] if name in ("thumb_play", "indoor_commands", "valley_daily_loop") else []
        result = subprocess.run([os.environ.get("GODOT_BIN", "godot"), "--headless", "--path", str(root),
                                 "--script", "res://tests/" + name + ".gd", "--quit-after", (str(2400) if name in ["door_motion","overhead_playtest"] else str(600))] + touch_args,
                                capture_output=True, text=True, timeout=90)
        output = result.stdout + result.stderr
        if result.returncode or "PASS:" not in output or "SCRIPT ERROR" in output or "ERROR:" in output:
            print(output)
            raise RuntimeError("Failed check: " + name)
        print(next(line for line in output.splitlines() if line.startswith("PASS:")))
finally:
    if previous is None: override.unlink(missing_ok=True)
    else: override.write_bytes(previous)
