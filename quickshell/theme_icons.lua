-- Resolve the user's GTK icon theme, including its inherited themes and pixmaps.
-- Both lua51-lgi and GTK are also used by the installed wallpaper picker.
local lgi = require("lgi")
local Gtk = lgi.require("Gtk", "3.0")
local theme = Gtk.IconTheme.get_default()
local override = os.getenv("QS_ICON_THEME")
if override and override ~= "" then
    theme = Gtk.IconTheme.new()
    theme:set_custom_theme(override)
end
for _, name in ipairs(arg) do
    local path
    if name:sub(1,1) == "/" and lgi.GLib.file_test(name, "IS_REGULAR") then
        path = name
    else
        if name:sub(1,1) == "/" then name = name:match("([^/]+)$") or "" end
        local info = theme:lookup_icon(name:gsub("%.%w+$", function(ext)
            return (ext == ".svg" or ext == ".png" or ext == ".xpm") and "" or ext
        end), 48, 0)
        path = info and info:get_filename()
    end
    print(path and lgi.GLib.filename_to_uri(path) or "")
end
