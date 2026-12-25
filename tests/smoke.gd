extends SceneTree

var mode := "explore"
var started_at := 0

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() > 0:
        mode = args[0]
    started_at = Time.get_ticks_msec()
    run.call_deferred()

func fail(msg: String) -> void:
    push_error(msg)
    quit(1)

func run() -> void:
    if mode not in ["explore", "solo"]:
        fail("Expected explore or solo")
        return
    var main := str(ProjectSettings.get_setting("application/run/main_scene"))
    if change_scene_to_file(main) != OK:
        fail("Cannot open initial scene")
        return
    await scene_changed
    await process_frame
    var home := current_scene
    if home == null or home.scene_file_path != "res://title183.tscn":
        fail("Incorrect initial scene")
        return
    for id in ["TitleStart", "TitleFPS", "TitleSettings"]:
        if not home.find_child(id, true, false) is Button:
            fail("Missing action " + id)
            return
    print("OK title ", main)
    var first: Button = home.find_child("TitleStart" if mode == "explore" else "TitleFPS", true, false)
    first.pressed.emit()
    if mode == "solo":
        await process_frame
        for j in 4:
            if not home.find_child("Mode" + str(j), true, false) is Button:
                fail("Missing mode " + str(j))
                return
        var solo := home.find_child("Solo", true, false) as Button
        if solo == null or not home.find_child("Network", true, false) is Button:
            fail("Missing arena actions")
            return
        print("OK four formats + LAN action")
        solo.pressed.emit()
    while Time.get_ticks_msec() - started_at < 120000:
        await process_frame
        if current_scene == null or current_scene.scene_file_path != "res://campus.tscn":
            continue
        var world := current_scene
        if not world.get("boot_done17"):
            continue
        var player := world.get("player") as Node3D
        if not is_instance_valid(player) or not player.is_inside_tree():
            fail("Missing player")
            return
        var arena: Node
        for child in world.find_children("Survival", "", true, false):
            if child.get_script() != null and child.get_script().resource_path == "res://arena185.gd":
                arena = child
                break
        if is_instance_valid(arena) != (mode == "solo"):
            fail("Incorrect mode")
            return
        if arena != null and arena.get("pending"):
            continue
        for j in 24:
            await physics_frame
        if not is_instance_valid(player) or not player.global_position.is_finite():
            fail("Player was lost")
            return
        if arena != null:
            var bots: Dictionary = arena.get("bots")
            if not arena.get("started") or arena.get("human_count") != 1 or bots.size() != 15:
                fail("Incorrect solo participant count")
                return
            print("OK solo 1 + ", bots.size())
        print("OK campus mode=", mode, " nodes=", get_node_count(), " elapsed_ms=", Time.get_ticks_msec() - started_at)
        quit(0)
        return
    fail("Scene load timed out")
