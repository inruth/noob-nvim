local wezterm = require 'wezterm'
local config = wezterm.config_builder()

-- 1. Stability Fixes for Ubuntu/GNOME
config.front_end = "WebGpu"
config.enable_wayland = false -- native Wayland on NVIDIA/GNOME: windows stop repainting; use XWayland

-- 2. Visuals (Corrected Name)
config.color_scheme = 'Greenscreen (dark) (terminal.sexy)'
config.font_size = 14.0
config.window_background_opacity = 0.95

-- 3. UI Cleanup
--config.window_decorations = "RESIZE"
config.enable_tab_bar = true
--config.window_padding = { left = 5, right = 5, top = 5, bottom = 5 }

-- 4. Safe Sizing (Instead of Fullscreen logic)
--config.initial_cols = 160
--config.initial_rows = 45

-- [FastFont.nvim Auto-Generated Hook]
do
	local wezterm = require 'wezterm'
	wezterm.on('user-var-changed', function(window, pane, name, value)
		if name ~= 'FastFontMode' then return end
		local overrides = window:get_config_overrides() or {}
		if value ~= '' then
			overrides.font = wezterm.font_with_fallback { value, 'JetBrainsMono Nerd Font' }
		else
			overrides.font = nil
		end
		window:set_config_overrides(overrides)
	end)
end

return config
