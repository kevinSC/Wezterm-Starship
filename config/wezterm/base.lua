-- base.lua
-- Shared configuration tokens for all WezTerm instances.
local wezterm = require 'wezterm'

local M = {}

function M.apply(config)
  config.color_scheme              = 'Dracula'
  config.window_background_opacity = 0.85
  -- Definición a prueba de balas: Fuente base + Símbolos Nerd internos
  config.font = wezterm.font_with_fallback({
    'JetBrainsMono NF',
    'Symbols Nerd Font Mono',
  })
  config.font_size                 = 11.0
  -- calt = contextual alternates (->  =>  !=)
  -- liga = standard ligatures
  -- Deshabilitar dibujado de vectores interno para Powerline y usar estrictamente Nerd Font:
  config.custom_block_glyphs       = false
  config.harfbuzz_features         = { 'calt=1', 'liga=1', 'clig=1' }
end

return M
