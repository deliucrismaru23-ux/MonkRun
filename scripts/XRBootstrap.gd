extends Node3D
class_name MonkRunXRBootstrap

## Starts Godot's built-in OpenXR interface when the Quest app launches.
## The Android export preset must use XR Mode = OpenXR.

var _xr_interface: XRInterface

func _ready() -> void:
    call_deferred("_initialize_openxr")

func _initialize_openxr() -> void:
    _xr_interface = XRServer.find_interface("OpenXR")
    if _xr_interface == null:
        push_error("MonkRun: OpenXR interface was not found. Check the Android OpenXR export preset.")
        return

    if not _xr_interface.is_initialized():
        var initialized: bool = _xr_interface.initialize()
        if not initialized:
            push_error("MonkRun: OpenXR failed to initialize on this device.")
            return

    get_viewport().use_xr = true
    print("MonkRun: OpenXR initialized. Quest VR view enabled.")
