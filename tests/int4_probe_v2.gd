extends SceneTree
## INT4 probe v2 (delete after use): read the settings AFTER the
## tree is initialized (not in _init, which may be too early) and
## report which physics server is actually active.

var _done := false

func _initialize() -> void:
	print("[INT4-V2] _initialize: physics_engine=", str(ProjectSettings.get_setting("physics/3d/physics_engine")), " screen_space_aa=", str(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa")), " shadow.mobile=", str(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size.mobile")))

func _process(_delta: float) -> bool:
	if _done:
		return false
	_done = true
	print("[INT4-V2] frame1: physics_engine=", str(ProjectSettings.get_setting("physics/3d/physics_engine")))
	print("[INT4-V2] frame1: screen_space_aa=", str(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa")))
	print("[INT4-V2] frame1: root.screen_space_aa=", str(root.screen_space_aa), " root.msaa_3d=", str(root.msaa_3d))
	print("[INT4-V2] frame1: PhysicsServer3D class=", PhysicsServer3D.get_class())
	print("[INT4-V2] frame1: rendering_method=", str(ProjectSettings.get_setting("rendering/renderer/rendering_method")), " mobile=", str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")))
	quit()
	return true
