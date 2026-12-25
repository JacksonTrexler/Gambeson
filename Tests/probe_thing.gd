extends Resource

# What the forge shell's probe builder (Tests/probe_builder.gd) builds: a name, a Cue and an icon (the fields a forge can jump from), and a
# knob behind the forge's key.

@export var name := ""
@export var sound: Cue
@export var icon: Texture2D
@export var power := 1.0  # the expanded one
