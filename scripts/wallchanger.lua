#!/usr/bin/env lua5.1

-- Hyprpaper Wallpaper Changer
-- Requer: lgi (LuaGI), hyprpaper

local lgi = require("lgi")
local Gtk = lgi.require("Gtk", "3.0")
local Gdk = lgi.require("Gdk", "3.0")
local GdkPixbuf = lgi.GdkPixbuf
local GLib = lgi.GLib

-- Configurações
local WALLPAPER_DIR = os.getenv("HOME") .. "/Pictures/Wallpapers"
local CONFIG = os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config"
local HYPRPAPER_CONFIG = CONFIG .. "/hypr/hyprpaper.conf"
local HYPRLOCK_CONFIG = CONFIG .. "/hypr/hyprlock.conf"

-- Criar diretório se não existir
GLib.mkdir_with_parents(WALLPAPER_DIR, 448)

-- ==========================================================
-- CSS - visual da aplicação
-- ==========================================================
local CSS = [[
window { background: @aura_low; color: @aura_text; font-family: "Adwaita Sans", sans-serif; }
.header-bar { background: @aura_inverse; color: @aura_inverse_ink; border-radius: 22px 22px 22px 5px; padding: 12px 16px; }
.app-title { color: @aura_inverse_ink; font-size: 22px; font-weight: 700; }
.app-subtitle { color: @aura_container; font-size: 12px; }
combobox button, entry, button { background: @aura_surface; color: @aura_text; border: none; box-shadow: none; border-radius: 8px; padding: 6px 12px; }
entry:focus, button:hover { background: @aura_high; }
button.suggested { background: @aura_primary; color: @aura_ink; border-radius: 16px; font-weight: 700; }
scrolledwindow, flowboxchild:selected { background: transparent; }
flowboxchild { padding: 0; }
.wallpaper-card { background: @aura_surface; color: @aura_text; border: 2px solid transparent; border-radius: 6px 18px 18px 18px; padding: 7px; }
.wallpaper-card:hover { background: @aura_high; }
.wallpaper-card.selected { background: @aura_container; border-color: @aura_primary; }
.thumb-frame { border-radius: 10px; background: @aura_low; }
.thumb-placeholder { color: @aura_variant; font-size: 32px; }
.wallpaper-name { color: @aura_text; font-weight: 600; font-size: 12px; }
.status-bar { color: @aura_variant; padding: 4px 10px; font-size: 12px; }
scrollbar slider { background: @aura_high; min-width: 6px; border-radius: 5px; }
]]

local function apply_css()
	local provider = Gtk.CssProvider()
	local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
	local palette = io.open(config .. "/quickshell/gtk-palette.generated.css", "r") or io.open(config .. "/quickshell/gtk-palette.css", "r")
	if not palette then return end
	local colors = palette:read("*a")
	palette:close()
	provider:load_from_data(colors .. CSS)
	Gtk.StyleContext.add_provider_for_screen(
		Gdk.Screen.get_default(),
		provider,
		Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
	)
end

-- Função para obter lista de wallpapers
local function get_wallpapers()
	local wallpapers = {}
	local output, _, status = GLib.spawn_sync(nil, {"find", WALLPAPER_DIR, "-type", "f",
		"(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png",
		"-o", "-iname", "*.jxl", ")"}, nil, "SEARCH_PATH", nil)
	if status == 0 and output then
		for file in tostring(output):gmatch("[^\r\n]+") do table.insert(wallpapers, file) end
		table.sort(wallpapers)
	end
	return wallpapers
end

-- Função para obter monitores
local function get_monitors()
	local monitors = {}

	-- Método mais confiável: hyprctl monitors com grep
	local handle = io.popen("hyprctl monitors 2>/dev/null | grep -E '^Monitor' | awk '{print $2}'")
	if handle then
		for monitor in handle:lines() do
			if monitor and monitor ~= "" then
				table.insert(monitors, monitor)
			end
		end
		handle:close()
	end

	-- Fallback se não encontrou nada
	if #monitors == 0 then
		table.insert(monitors, "HDMI-A-1")
		table.insert(monitors, "eDP-1")
		table.insert(monitors, "DP-1")
	end

	return monitors
end

-- Função para aplicar wallpaper
local function apply_wallpaper(image_path, monitor)
	if not monitor or image_path:find("[\r\n]") then return false end
	local process = lgi.Gio.Subprocess.new({"hyprctl", "hyprpaper", "wallpaper",
		monitor .. "," .. image_path .. ",cover"}, "NONE")
	if not process or not process:wait_check(nil) then return false end
	local paper = ("splash = false\npreload = %s\n\nwallpaper {\n    monitor = %s\n    path = %s\n    fit_mode = cover\n}\n")
		:format(image_path, monitor, image_path)
	assert(GLib.file_set_contents(HYPRPAPER_CONFIG, paper))
	local lock = io.open(HYPRLOCK_CONFIG, "r")
	if lock then
		local original = lock:read("*a")
		lock:close()
		local updated = original:gsub("(\n[ \t]*path = )[^\n]*", function(prefix) return prefix .. image_path end, 1)
		if updated ~= original then assert(GLib.file_set_contents(HYPRLOCK_CONFIG, updated)) end
	end
	return true
end

-- Criar janela principal
local function create_window()
	apply_css()

	local window = Gtk.Window({
		title = "Hyprpaper Wallpaper Changer",
		default_width = 980,
		default_height = 640,
		window_position = Gtk.WindowPosition.CENTER,
		on_destroy = Gtk.main_quit,
	})
	window:set_border_width(14)

	local main_box = Gtk.Box({
		orientation = Gtk.Orientation.VERTICAL,
		spacing = 12,
	})

	-- ===================== Header =====================
	local header_bar = Gtk.Box({
		orientation = Gtk.Orientation.HORIZONTAL,
		spacing = 14,
	})
	header_bar:get_style_context():add_class("header-bar")

	local title_box = Gtk.Box({
		orientation = Gtk.Orientation.VERTICAL,
		spacing = 0,
	})
	local title_label = Gtk.Label({ label = "Papéis de parede", xalign = 0 })
	title_label:get_style_context():add_class("app-title")
	local subtitle_label = Gtk.Label({ label = WALLPAPER_DIR, xalign = 0 })
	subtitle_label:get_style_context():add_class("app-subtitle")
	title_box:pack_start(title_label, false, false, 0)
	title_box:pack_start(subtitle_label, false, false, 0)

	local search_entry = Gtk.SearchEntry({
		placeholder_text = "Buscar imagem",
		hexpand = true,
	})

	local monitor_label = Gtk.Label({ label = "Monitor" })
	monitor_label:get_style_context():add_class("app-subtitle")

	local monitor_combo = Gtk.ComboBoxText()
	local monitors = get_monitors()
	for _, monitor in ipairs(monitors) do
		monitor_combo:append_text(monitor)
	end
	monitor_combo:set_active(0)

	local refresh_btn = Gtk.Button({ label = "Atualizar" })
	refresh_btn:get_style_context():add_class("suggested")

	local monitor_box = Gtk.Box({ orientation = Gtk.Orientation.HORIZONTAL, spacing = 6 })
	monitor_box:pack_start(monitor_label, false, false, 0)
	monitor_box:pack_start(monitor_combo, false, false, 0)

	header_bar:pack_start(title_box, false, false, 0)
	header_bar:pack_start(search_entry, true, true, 0)
	header_bar:pack_start(monitor_box, false, false, 0)
	header_bar:pack_start(refresh_btn, false, false, 0)

	-- ===================== Grid =====================
	local scrolled = Gtk.ScrolledWindow({
		hscrollbar_policy = Gtk.PolicyType.NEVER,
		vscrollbar_policy = Gtk.PolicyType.AUTOMATIC,
	})

	local flowbox = Gtk.FlowBox({
		valign = Gtk.Align.START,
		max_children_per_line = 5,
		min_children_per_line = 2,
		selection_mode = Gtk.SelectionMode.NONE,
		column_spacing = 14,
		row_spacing = 14,
		homogeneous = true,
		margin = 4,
	})

	-- Tabela para mapear widgets (o "card") para caminhos de wallpapers
	local wallpaper_paths = {}
	local card_widgets = {}
	local selected_card = nil

	local function select_card(card)
		if selected_card then
			selected_card:get_style_context():remove_class("selected")
		end
		selected_card = card
		if selected_card then
			selected_card:get_style_context():add_class("selected")
		end
	end

	-- Status bar (declarado antes para poder atualizar a contagem)
	local status_label = Gtk.Label({ xalign = 0, use_markup = true })
	status_label:get_style_context():add_class("status-bar")

	local function update_status(shown, total)
		status_label:set_markup(string.format("<b>%d</b> de %d wallpapers", shown, total))
	end

	-- Função para carregar wallpapers no flowbox
	local all_wallpapers = {}

	local function build_card(path)
		local card = Gtk.Box({
			orientation = Gtk.Orientation.VERTICAL,
			spacing = 8,
		})
		card:get_style_context():add_class("wallpaper-card")

		-- Frame do thumbnail
		local thumb_frame = Gtk.Box({
			orientation = Gtk.Orientation.VERTICAL,
			halign = Gtk.Align.CENTER,
			valign = Gtk.Align.CENTER,
		})
		thumb_frame:get_style_context():add_class("thumb-frame")
		thumb_frame:set_size_request(200, 130)

		local success, pixbuf = pcall(function()
			return GdkPixbuf.Pixbuf.new_from_file_at_scale(path, 200, 130, false)
		end)

		if success and pixbuf then
			local image = Gtk.Image({ pixbuf = pixbuf })
			thumb_frame:pack_start(image, true, true, 0)
		else
			local placeholder = Gtk.Label({ label = "📷" })
			placeholder:get_style_context():add_class("thumb-placeholder")
			thumb_frame:pack_start(placeholder, true, true, 0)
		end

		-- Nome do arquivo
		local filename = path:match("([^/]+)$")
		local label = Gtk.Label({
			label = filename,
			max_width_chars = 22,
			ellipsize = 3, -- ELLIPSIZE_END
			tooltip_text = filename,
			xalign = 0.5,
		})
		label:get_style_context():add_class("wallpaper-name")

		card:pack_start(thumb_frame, false, false, 0)
		card:pack_start(label, false, false, 0)

		-- Clique aplica o wallpaper (evita depender do double-click do FlowBox)
		local event_box = Gtk.EventBox({ visible_window = false })
		event_box:add(card)
		event_box:add_events(Gdk.EventMask.BUTTON_PRESS_MASK)
		event_box.on_button_press_event = function()
			select_card(card)
			local monitor = monitor_combo:get_active_text()
			local ok, applied = pcall(apply_wallpaper, path, monitor)

			local dialog = Gtk.MessageDialog({
				transient_for = window,
				modal = true,
				message_type = Gtk.MessageType.INFO,
				buttons = Gtk.ButtonsType.OK,
				text = ok and applied and "Papel de parede aplicado" or "Falha ao aplicar o papel de parede",
				secondary_text = filename .. "  →  " .. (monitor or ""),
			})
			dialog:run()
			dialog:destroy()
			return false
		end

		return event_box, card
	end

	local function populate(filter)
		filter = (filter or ""):lower()

		local children = flowbox:get_children()
		for i = 1, #children do
			flowbox:remove(children[i])
		end
		wallpaper_paths = {}
		card_widgets = {}
		selected_card = nil

		local shown = 0
		for _, path in ipairs(all_wallpapers) do
			local filename = (path:match("([^/]+)$") or ""):lower()
			if filter == "" or filename:find(filter, 1, true) then
				local event_box, card = build_card(path)
				event_box:show_all()
				flowbox:add(event_box)
				wallpaper_paths[card] = path
				table.insert(card_widgets, card)
				shown = shown + 1
			end
		end

		update_status(shown, #all_wallpapers)
	end

	local function load_wallpapers()
		all_wallpapers = get_wallpapers()
		populate(search_entry.text)
	end

	search_entry.on_search_changed = function()
		populate(search_entry.text)
	end

	-- Botão refresh
	refresh_btn.on_clicked = function()
		load_wallpapers()
	end

	scrolled:add(flowbox)

	main_box:pack_start(header_bar, false, false, 0)
	main_box:pack_start(scrolled, true, true, 0)
	main_box:pack_start(status_label, false, false, 0)

	window:add(main_box)

	-- Carregar wallpapers inicialmente
	load_wallpapers()

	window:show_all()
	return window
end

-- Inicializar aplicação
Gtk.init()
create_window()
Gtk.main()
