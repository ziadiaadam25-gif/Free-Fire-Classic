extends Node
## Local foundation for the independent Free Fire Classic prototype.
## This stores player preferences and owned catalog IDs on-device.
## It does not pretend to provide online friends, chat, or Garena services.

var save_path := "user://classic_profile.cfg"
const DEFAULT_SETTINGS := {
    "language": "ar",
    "graphics_quality": "low",
    "fps_limit": 30,
    "shadows": false,
    "music_volume": 0.65,
    "effects_volume": 0.8,
    "sensitivity_general": 50,
    "sensitivity_red_dot": 45,
    "sensitivity_2x": 40,
    "sensitivity_4x": 35,
    "sensitivity_sniper": 20,
    "sensitivity_free_look": 50,
    "hud_edit_mode": false,
    "hud_scale": 1.0
}
const VAULT_CATEGORIES := [
    "characters", "outfits", "emotes", "weapon_skins",
    "backpacks", "parachutes", "boards", "avatars", "banners"
]
const LEGACY_SEASONS := [1, 2, 3, 4, 5, 6]

var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var vault: Dictionary = {}
var season_state: Dictionary = {
    "active_season": 7,
    "season_points": 0,
    "claimed_rewards": [],
    "completed_missions": [],
    "event_progress": {}
}
var profile: Dictionary = {
    "display_name": "PLAYER",
    "level": 1,
    "experience": 0,
    "friends": [],
    "inbox": []
}

func _ready() -> void:
    _load_profile()

func load_profile_for_identity(identity: String) -> void:
    var cleaned_identity := identity.strip_edges()
    if cleaned_identity.is_empty():
        return
    var target_path := "user://classic_profile_" + cleaned_identity.sha256_text() + ".cfg"
    var migration_marker := "user://classic_profile_identity_migrated.cfg"
    if not FileAccess.file_exists(target_path) and not FileAccess.file_exists(migration_marker):
        save_path = target_path
        _save_profile()
        var marker := FileAccess.open(migration_marker, FileAccess.WRITE)
        if marker != null:
            marker.store_string(cleaned_identity.sha256_text())
            marker.close()
    save_path = target_path
    _load_profile()

func _load_profile() -> void:
    var cfg := ConfigFile.new()
    if cfg.load(save_path) != OK:
        _initialize_vault()
        _save_profile()
        return
    settings = cfg.get_value("player", "settings", DEFAULT_SETTINGS.duplicate(true))
    vault = cfg.get_value("player", "vault", {})
    season_state = cfg.get_value("player", "season_state", season_state)
    profile = cfg.get_value("player", "profile", profile)
    for key in DEFAULT_SETTINGS:
        if not settings.has(key):
            settings[key] = DEFAULT_SETTINGS[key]
    for category in VAULT_CATEGORIES:
        if not vault.has(category):
            vault[category] = []

func _initialize_vault() -> void:
    # Historical item IDs are intentionally not fabricated. Add verified,
    # properly licensed catalog IDs here when their reference assets exist.
    vault = {}
    for category in VAULT_CATEGORIES:
        vault[category] = []

func _save_profile() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("player", "settings", settings)
    cfg.set_value("player", "vault", vault)
    cfg.set_value("player", "season_state", season_state)
    cfg.set_value("player", "profile", profile)
    cfg.save(save_path)

func set_setting(key: String, value: Variant) -> bool:
    if not DEFAULT_SETTINGS.has(key):
        return false
    settings[key] = value
    _save_profile()
    return true

func get_setting(key: String, fallback: Variant = null) -> Variant:
    return settings.get(key, fallback)

func set_display_name(value: String) -> bool:
    var cleaned := value.strip_edges()
    if cleaned.is_empty() or cleaned.length() > 18:
        return false
    profile["display_name"] = cleaned
    _save_profile()
    return true

func add_owned_item(category: String, item_id: String) -> bool:
    if not VAULT_CATEGORIES.has(category) or item_id.strip_edges().is_empty():
        return false
    if not vault[category].has(item_id):
        vault[category].append(item_id)
        _save_profile()
    return true

func owns_item(category: String, item_id: String) -> bool:
    return vault.get(category, []).has(item_id)

func add_season_points(amount: int) -> int:
    if amount <= 0:
        return int(season_state.get("season_points", 0))
    season_state["season_points"] = int(season_state.get("season_points", 0)) + amount
    _save_profile()
    return int(season_state["season_points"])

func claim_season_reward(reward_id: String, category: String, item_id: String, required_points: int) -> bool:
    if reward_id.is_empty() or int(season_state.get("season_points", 0)) < required_points:
        return false
    var claimed: Array = season_state.get("claimed_rewards", [])
    if claimed.has(reward_id):
        return false
    if not add_owned_item(category, item_id):
        return false
    claimed.append(reward_id)
    season_state["claimed_rewards"] = claimed
    _save_profile()
    return true

func complete_mission(mission_id: String, points: int) -> bool:
    var completed: Array = season_state.get("completed_missions", [])
    if mission_id.is_empty() or completed.has(mission_id):
        return false
    completed.append(mission_id)
    season_state["completed_missions"] = completed
    add_season_points(points)
    _save_profile()
    return true

func reset_for_new_season(next_season: int) -> bool:
    if next_season != int(season_state.get("active_season", 7)) + 1:
        return false
    season_state["active_season"] = next_season
    season_state["season_points"] = 0
    season_state["claimed_rewards"] = []
    season_state["completed_missions"] = []
    _save_profile()
    return true

func add_friend_local(friend_id: String) -> bool:
    # Local prototype list only; online friend requests require a backend.
    var friends: Array = profile.get("friends", [])
    if friend_id.is_empty() or friends.has(friend_id):
        return false
    friends.append(friend_id)
    profile["friends"] = friends
    _save_profile()
    return true

func add_inbox_message_local(sender: String, body: String) -> void:
    var inbox: Array = profile.get("inbox", [])
    inbox.append({"sender": sender, "body": body, "read": false})
    profile["inbox"] = inbox
    _save_profile()
