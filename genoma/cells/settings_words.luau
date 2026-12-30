--!strict
-- What the search of the compositor's page and NIRI's finds each well by,
-- beside its label (components/page.luau, `p.section`'s `words`): what its
-- rows are about, in the words a person would type. One table for both
-- pages, so the same well answers to the same words on either.
return {
    ["GAPS"] = "spacing space between windows margin outer inner",
    ["BORDER"] = "frame outline colour color width active inactive focus",
    ["DO NOT DISTURB IN GAMES"] = "notifications quiet silence dnd fullscreen steam gaming",
    ["DO NOT DISTURB WHILE SHARING"] = "notifications quiet silence dnd screen share record cast obs meeting",
    ["NIGHT LIGHT"] = "blue light warm colour color temperature kelvin evening sunset sunrise redshift gammastep",
    ["FOCUS RING"] = "border frame outline colour color width active inactive gradient",
    ["FOCUS FOLLOWS THE POINTER"] = "mouse hover cursor focus",
    ["POINTER GOES WITH THE FOCUS"] = "warp mouse cursor jump centre center middle dock keyboard switcher",
    ["CENTRE A LONE WINDOW"] = "center middle single column",
    ["HOT CORNERS"] = "corner overview screen edge pointer",
    ["RESTORE THE SESSION"] = "reopen windows programs applications last session login",
    ["SOFTEN BEHIND A CELL"] = "blur windows focus depth open cell behind effect",
    ["NUM LOCK AT START"] = "numlock keypad keyboard numbers",
    ["MOUSE"] = "pointer acceleration speed sensitivity flat natural scroll left handed buttons",
    ["TOUCHPAD"] = "trackpad tap click natural scroll disable while typing pointer",
    ["TITLE BARS"] = "decorations titlebar title bar buttons close fullscreen scratchpad mouse drag move maximize",
    ["STEAM REMOTE PLAY"] = "steam link deck streaming stream resolution size override manual external monitor ultrawide aspect ratio game match device",
    ["WINDOW OPACITY"] = "transparency transparent alpha focus unfocused",
    ["LAYOUT"] = "scrolling dwindle monocle tiling columns monitor workspace",
    ["ZONES"] = "snap areas grid divide split preset",
    ["WORKSPACES"] = "rooms named desktops",
    ["AT STARTUP"] = "applications programs autostart login boot launch command spawn",
    ["SERVICES"] = "systemd daemons units background enable disable autostart login boot",
    ["WINDOW RULES"] = "application app floating width opacity workspace open tabs group rack",
    ["TISSUES"] = "bind group together side by side application app windows automatic",
    ["PERMISSIONS"] = "screen capture screenshot record input type allowed forget privacy",
} :: { [string]: string }
