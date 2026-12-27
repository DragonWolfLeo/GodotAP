# Mod-Friendly GodotAP
This is a modification of [GodotAP](https://github.com/EmilyV99/GodotAP) to be more compatible as a mod.
GodotAP provides a text console to display messages from [Archipelago](https://archipelago.gg), as well as functions
for an implementation to interact with the server.

## About
The default project is set up as a console window separate from the main game. It is set up to export a mod for
[Godot Mod Loader](https://github.com/GodotModding/godot-mod-loader) right out the box. For other mod loaders or even plain
resource pack loads, just move `res://mods-unpacked/Author-Archipelago/mod_main.gd` where your target game needs it to be.
An export preset for mods is automatically provided by the helper addon. You may need to reload Godot after opening it the
first time to see it.

## Differences from main
Autoloads and global classes have been removed since they often don't carry over as a mod. Types are now locally defined
within the scripts. Additionally, custom types are now prepended with an underscore so they are less likely to collide
with the game you're modding, as long as the game follows conventions to not make globals like that.

If you're making your own game, it's best to use the original GodotAP to have the convenience of using its global classes.

## How to access GodotAP
GodotAP provides the single class name `GodotAP` to access the main script, and has most of the other scripts defined within
it. However, depending on how mod support is implemented, you may not be able to access it this way.

If the game uses `ProjectSettings.load_resource_pack()` while set to replace files, or if using [ezsetup](https://github.com/CodeTriangle/godot-mod-loader-ezsetup) fork of Godot Mod Loader, you may be able to use `GodotAP` and class names in general.

Otherwise, you'll have to load script paths directly like this in your files:
```
const GodotAP := preload("res://godot_ap/autoloads/archipelago.gd")
```

## Compatibility
This is compatible with Godot 4.4 and possibly later versions. (Later versions have not been tested yet)