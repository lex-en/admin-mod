# Lex_EN's Admin Mod
Admin mod for trailmakers. Also on the steam workshop (https://steamcommunity.com/sharedfiles/filedetails/?id=3807883516) for easy download but you can also download it here for the experimental branch.
Everything with [] are placeholders.


## Commands with descriptions:
?list - Lists all players with an ID number next to their name. That ID is used for every other command, but you can also use their name or part of their name. (not case sensitive.)

?admin [player] - Makes a player an admin so that they can use chat commands. Can only be used by the host. Persistent across servers.

?revoke [player] - Removes admin from someone.

?manager [player] - Makes someone a manager, they can permaban people and manage admins.

?unmanager [player] - Removes manager from a player.

?kick [player] - Temporarily kicks someone, they can rejoin immediately.

?ban [player] - Bans someone, they can rejoin if you restart the server just like the built-in kick feature.

?pb [player] - Permanently bans a player. This is permanent across servers as long as you have the mod on and can be revoked in the GUI. Host/manager only. Not comprehensive as the target could reset their profile. The developers have publicly said that they will not be changing this so it will never be perfect.

?comp [number] - Changes the complexity limit.

?gunlimit [number] - Changes the weapon limit. Counts all weapons in their build and if it's over the limit, the build gets deleted.

?time [0-100 or day/sunset/night] - Changes the time to the selected value.

?timeprog [on/off] - Turns time progression on or off.

?lag [on/off] - Turns the anti-lag feature on or off. Just checks if a build doesn't have a seat and clears it every 20-60 seconds.

?tp [player] - Teleports to a player, your build follows. Can be used by everyone.

?rainbow [player/all] - Adds a rainbow effect to a player's build. Can also use ?gay and ?rb because funny.

?wind [number] - Sets the wind speed.

?windrotation [0-360] - Sets the wind angle, 0 is north, 90 is east, 180 is south and 270 is west.

?rules - Shows the current rules. Also showed when a player joins as a private message.

?setrules - [rules] set the rules, rules are separated with * so an example would be "?setrules no lag * no gun spam * no griefing" saves across servers.

?addrule [text] - Adds a rule, self explanatory.

?melvin

?del [player] - Deletes a player's build. Cannot be used on players in build mode because that isn't cool.

?clear - Force clears all builds that no one is currently sitting in.

?countdown [number] - Counts down from the selected number.

/help, ?help, or --help - Shows a list of all current commands. Probably updated more often than this description.

## Installation

### Windows
Make a folder in your Trailmakers mods folder (Steam/steamapps/common/Trailmakers/mods/). Name it whatever you want, e.g "Lex_en's Admin Mod experimental". The folder name will become the name in game.

Put main.lua into the folder.

Start a Trailmakers server and enable the mod from the mod list in the session settings.

Trailmakers will handle the rest automatically.

### Linux
Run ```git clone https://github.com/lex-en/admin-mod.git ~/.local/share/Steam/steamapps/common/Trailmakers/mods```
(Replace the last part with another folder if you have the game on another drive than your system drive.)

Start Trailmakers.

Enable the mod in the session settings.

Update with ```git pull``` when in the mod folder. (Could clear your permabans, admins, and managers though so maybe just replace main.lua)
