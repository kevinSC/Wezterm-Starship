-- wezterm.lua
-- Standard WezTerm configuration — loaded when launching from the app launcher.
local wezterm = require 'wezterm'
local base = require 'base'
local config = wezterm.config_builder()

-- Aplicamos la base compartida
base.apply(config)

-- Configuraciones específicas para la ventana normal
config.hide_tab_bar_if_only_one_tab = true
config.window_decorations       = "TITLE | RESIZE"

return config
