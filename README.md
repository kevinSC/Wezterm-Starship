# Wezterm-Starship Dotfiles

Configuración personal de terminal: **Zsh + Starship 100% custom** con paleta GitHub Dark.
Diseño inspirado en Powerlevel10k pero sin Oh-My-Zsh ni presets — cada línea escrita y entendida.

Este repo instala tu shell/prompt y la config base de WezTerm para la ventana normal. El dropdown vive en `Wezternconf` como proyecto separado.

> 📖 La aventura completa está documentada en [`logseq/Starship Setup.md`](logseq/Starship%20Setup.md)

## Vista previa

```
󱄅 kevin@eva-23  ~/Experiments/Wezterm/Wezterm-Starship   main ✓        Sab 04 19:43:05
❯ 
```

**Paleta GitHub Dark:**
- 🔵 Directorio: `#58A6FF`
- 🟠 Git: `#FFA657`
- 🟢 Usuario/Host: `#7EE787`
- 🟣 Tiempo/Hora: `#D2A8FF`

## Prerequisitos

Antes de instalar, asegurate de tener:

| Dependencia | Cómo instalar | Verificar |
|------------|---------------|-----------|
| **Zsh** | `sudo pacman -S zsh` (Arch) | `zsh --version` |
| **Starship** | `curl -sS https://starship.rs/install.sh \| sh` | `starship --version` |
| **JetBrainsMono Nerd Font** | `sudo pacman -S ttf-jetbrains-mono-nerd` (Arch) | `fc-list \| grep JetBrains` |
| **zsh-autosuggestions** | `sudo pacman -S zsh-autosuggestions` | `ls /usr/share/zsh/plugins/zsh-autosuggestions/` |
| **zsh-syntax-highlighting** | `sudo pacman -S zsh-syntax-highlighting` | `ls /usr/share/zsh/plugins/zsh-syntax-highlighting/` |
| **zsh-history-substring-search** | `sudo pacman -S zsh-history-substring-search` | `ls /usr/share/zsh/plugins/zsh-history-substring-search/` |

> **Ubuntu/Debian:** reemplazá `pacman -S` por `apt install`. Los paths de plugins pueden variar — ajustar en `config/zshrc`.

## Instalación

```bash
# 1. Clonar el repo
git clone https://github.com/TU_USUARIO/Wezterm-Starship.git ~/Experiments/Wezterm/Wezterm-Starship
cd ~/Experiments/Wezterm/Wezterm-Starship

# 2. Ejecutar el instalador (hace backup automático de tus archivos actuales)
chmod +x install.sh
./install.sh

# 3. Recargar el shell
exec zsh
```

> Podés clonar el repo en cualquier ruta. `install.sh` calcula `REPO_DIR` dinámicamente; `~/Experiments/Wezterm/Wezterm-Starship` es solo la ubicación recomendada si agrupás tus proyectos de terminal bajo `Wezterm/`.

El script crea symlinks y hace **backup automático** de cualquier archivo existente antes de reemplazarlo (formato: `archivo.bak.20240405_194300`).

Instala `~/.zshrc`, `~/.config/starship.toml`, `~/.config/wezterm/wezterm.lua`, `~/.config/wezterm/base.lua` y el symlink del journal de Logseq. El dropdown de WezTerm se instala aparte desde `Wezternconf`.

## Estructura del repositorio

```
Wezterm-Starship/
├── README.md                    ← Esta guía
├── install.sh                   ← Script de symlinks con backup
├── .gitignore
├── config/
│   ├── zshrc                    ← Tu .zshrc (symlink → ~/.zshrc)
│   ├── starship.toml            ← Prompt custom (symlink → ~/.config/starship.toml)
│   └── wezterm/
│       ├── base.lua             ← Base compartida para la ventana normal de WezTerm
│       └── wezterm.lua          ← Config principal de WezTerm (launcher normal)
├── logseq/
│   └── Starship Setup.md        ← Journal de la aventura (symlink → ~/Documents/brain/pages/)
└── .atl/
    └── skill-registry.md        ← Metadata interna del proyecto
```

## ¿Qué configura?

### `config/zshrc`
- Opciones de Zsh (autocd, historial deduplicado, corrección de typos)
- Completions con menú visual y case-insensitive
- Keybindings: Home/End, Ctrl+←→, history-substring-search con ↑↓
- Plugins cargados directamente del sistema (sin gestor):
  - **zsh-autosuggestions**: sugerencias mientras escribís
  - **zsh-syntax-highlighting**: colores en tiempo real (verde válido, rojo inválido)
  - **zsh-history-substring-search**: ↑↓ filtran por lo que ya escribiste
- Reloj en tiempo real (prompt se actualiza cada segundo vía `TRAPALRM`)

### `config/starship.toml`
- Prompt 2 líneas: info a la izquierda, hora a la derecha
- Módulos: OS icon, usuario@host (siempre), directorio (truncado), git branch+status
- Tiempo de ejecución del último comando (solo si > 2s)
- Reloj con formato `Sab 04 19:43:05`
- Módulos de lenguaje condicionales: Node, Python, Rust, Go

### `config/wezterm/*.lua`
- `base.lua`: fuente, opacidad, ligaduras y paleta compartida para la ventana normal
- `wezterm.lua`: entrypoint de WezTerm para el launcher normal
- El dropdown no se instala desde este repo; vive en `Wezternconf`

## Desinstalar / Rollback

```bash
# Restaurar backups
cp ~/.zshrc.bak.* ~/.zshrc
rm ~/.config/starship.toml
rm ~/Documents/brain/pages/Starship\ Setup.md
```

## Créditos

- [Starship](https://starship.rs/) — el prompt
- [Nerd Fonts](https://www.nerdfonts.com/) — íconos
- Inspiración visual: [Powerlevel10k](https://github.com/romkatv/powerlevel10k)
