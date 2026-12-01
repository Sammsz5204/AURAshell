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
    local info = theme:lookup_icon(name, 48, 0)
    local path = info and info:get_filename()
    print(path and lgi.GLib.filename_to_uri(path) or "")
end
