-- AURA utility shortcuts. Only named actions may dispatch a command.
local commands = {
    gaming="gaming toggle", games="gaming hub",
    monitor="monitor toggle",
    reveal="composition reveal", barstudio="composition studio",
    launcher="panels launcher",
    files="files toggle", region="utilities region", desktop="utilities desktop", window="utilities window",
    clipboard="utilities clipboard", color="utilities color", record="utilities record",
    center="panels controls", notices="panels notifications", studio="utilities studio"
}
local bindings = {}
local function read(path)
    local file = io.open(path, "r")
    if not file then return end
    for line in file:lines() do
        local action, chord = line:match("^(%w+)\t([%w +_-]+)$")
        if commands[action] and chord then bindings[action] = chord end
    end
    file:close()
end
local home = os.getenv("HOME")
read((os.getenv("XDG_CONFIG_HOME") or home .. "/.config") .. "/quickshell/utilities/defaults.tsv")
read((os.getenv("XDG_STATE_HOME") or home .. "/.local/state") .. "/aura-utilities/keys.tsv")
for action, chord in pairs(bindings) do
    if chord ~= "-" then
        hl.bind(chord, hl.dsp.exec_cmd('qs -p "${XDG_CONFIG_HOME:-$HOME/.config}/quickshell" ipc call ' .. commands[action] .. (action=="files" and " || nautilus" or "")))
    end
end
