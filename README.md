# Mod-Friendly GodotAP
This is a modification of [GodotAP](https://github.com/EmilyV99/GodotAP) to be more compatible as a mod.
GodotAP is a library for Godot 4.x that provides a text console and tools to interface with
[Archipelago](https://archipelago.gg), a multi-game randomizer.

The main branch is for Godot 4.4 and later. Check the branches for older 4.x versions.

## About
The default project is set up as a console window that opens alongside the main game. The script located in
`res://mods-unpacked/Author-Archipelago/mod_main.gd` acts as an example mod init. The default structure is targeted for
use with [Godot Mod Loader](https://github.com/GodotModding/godot-mod-loader), and should work with it right out the box.
For other mod loaders, just move and rename the file where your target game needs it to be.

An export preset for mods is automatically provided by the helper addon. You may need to reload Godot after opening it the
first time to see it.

## Differences from main
Autoloads and global classes have been removed since they sometimes don't carry over as a mod. Types are now locally defined
within the scripts. Additionally, custom types are now prepended with an underscore so they are less likely to collide
with the game you're modding, as long as the game follows conventions to not make globals like that.

If you're making your own game, it's best to use the original GodotAP to have the convenience of using its global classes.

## How to use
GodotAP provides the single class name `GodotAP` to access the main script, and has most of the other scripts defined within
it. However, depending on how mod support is implemented, you may not be able to access it this way.

If the game uses `ProjectSettings.load_resource_pack()` while set to replace files, or if using [ezsetup](https://github.com/CodeTriangle/godot-mod-loader-ezsetup) fork of Godot Mod Loader, you may be able to use `GodotAP` and class names in general.

Otherwise, you'll have to load script paths directly like this in your files:
```swift
const GodotAP := preload("res://godot_ap/autoloads/archipelago.gd")
```

Once you have a way to access GodotAP's main script, you can connect to its signals like this for example:
```swift
func _ready():
	var archipelago := GodotAP.get_inst()
	archipelago.connected.connect(_on_connected)

func _on_connected(conn: GodotAP._ConnectionInfo, json: Dictionary):
	print("Connected!")
```

To make your implementation connect as your game rather than a pure-text client, as well as set other options, change properties
in the Archipelago scene (`res://godot_ap/autoloads/archipelago.tscn`).

## AI
No AI was used to develop this.