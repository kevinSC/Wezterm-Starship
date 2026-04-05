#!/usr/bin/env bash
# =============================================================================
#  install.sh — Wezterm-Starship Dotfiles
#
#  Crea symlinks del repo al sistema. Antes de cada symlink, hace backup
#  automático del archivo existente (si no es ya un symlink).
#
#  Uso:
#    chmod +x install.sh
#    ./install.sh
# =============================================================================

set -e   # salir inmediatamente si algo falla

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m'  # No Color

# Directorio raíz del repo (donde está este script)
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# Función principal: backup + symlink
# =============================================================================
#
# Argumentos:
#   $1 = ruta FUENTE (archivo en el repo)
#   $2 = ruta DESTINO (donde va el symlink en el sistema)
#
# Comportamiento:
#   - Si el destino existe y NO es symlink → hace backup con timestamp
#   - Si el destino ya ES un symlink → lo reemplaza sin backup
#   - Crea el directorio padre si no existe
#   - Crea el symlink

backup_and_link() {
  local src="$1"
  local dest="$2"
  local timestamp
  timestamp="$(date +%Y%m%d_%H%M%S)"

  # 1. Crear directorio padre si no existe
  local dest_dir
  dest_dir="$(dirname "$dest")"
  if [[ ! -d "$dest_dir" ]]; then
    mkdir -p "$dest_dir"
    echo -e "  ${BLUE}📁 Creado directorio:${NC} $dest_dir"
  fi

  # 2. Backup si existe y no es symlink
  if [[ -e "$dest" && ! -L "$dest" ]]; then
    local backup="${dest}.bak.${timestamp}"
    mv "$dest" "$backup"
    echo -e "  ${YELLOW}💾 Backup:${NC} $(basename "$dest") → $(basename "$backup")"
  fi

  # 3. Crear symlink (-sf: forzar aunque ya exista como symlink)
  ln -sf "$src" "$dest"
  echo -e "  ${GREEN}✓ Linked:${NC} $dest"
  echo -e "      ${PURPLE}→${NC} $src"
}

# =============================================================================
# BANNER
# =============================================================================

echo ""
echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║${NC}   Wezterm-Starship Dotfiles Installer  ${BLUE}║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Repositorio:${NC} $REPO_DIR"
echo ""

# =============================================================================
# VERIFICACIONES PREVIAS
# =============================================================================

echo -e "${BLUE}▸ Verificando dependencias...${NC}"

# Starship
if command -v starship &>/dev/null; then
  echo -e "  ${GREEN}✓${NC} starship $(starship --version | head -1)"
else
  echo -e "  ${RED}✗ starship no encontrado${NC}"
  echo -e "    Instalá desde: https://starship.rs/installing/"
  exit 1
fi

# Zsh
if command -v zsh &>/dev/null; then
  echo -e "  ${GREEN}✓${NC} zsh $(zsh --version)"
else
  echo -e "  ${RED}✗ zsh no encontrado${NC}"
  exit 1
fi

# Plugin: zsh-autosuggestions
if [[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh ]]; then
  echo -e "  ${GREEN}✓${NC} zsh-autosuggestions"
else
  echo -e "  ${YELLOW}⚠${NC} zsh-autosuggestions no encontrado en /usr/share/zsh/plugins/"
  echo -e "    Arch: sudo pacman -S zsh-autosuggestions"
fi

# Plugin: zsh-syntax-highlighting
if [[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.plugin.zsh ]]; then
  echo -e "  ${GREEN}✓${NC} zsh-syntax-highlighting"
else
  echo -e "  ${YELLOW}⚠${NC} zsh-syntax-highlighting no encontrado"
  echo -e "    Arch: sudo pacman -S zsh-syntax-highlighting"
fi

# Plugin: zsh-history-substring-search
if [[ -f /usr/share/zsh/plugins/zsh-history-substring-search/zsh-history-substring-search.zsh ]]; then
  echo -e "  ${GREEN}✓${NC} zsh-history-substring-search"
else
  echo -e "  ${YELLOW}⚠${NC} zsh-history-substring-search no encontrado"
  echo -e "    Arch: sudo pacman -S zsh-history-substring-search"
fi

echo ""

# =============================================================================
# CREAR SYMLINKS
# =============================================================================

echo -e "${BLUE}▸ Creando symlinks...${NC}"
echo ""

# 1. .zshrc
echo -e "  ${PURPLE}[1/5] Zsh config${NC}"
backup_and_link \
  "$REPO_DIR/config/zshrc" \
  "$HOME/.zshrc"

echo ""

# 2. starship.toml
echo -e "  ${PURPLE}[2/5] Starship prompt${NC}"
backup_and_link \
  "$REPO_DIR/config/starship.toml" \
  "$HOME/.config/starship.toml"

echo ""

# 3. WezTerm
echo -e "  ${PURPLE}[3/5] WezTerm config${NC}"
backup_and_link \
  "$REPO_DIR/config/wezterm/wezterm.lua" \
  "$HOME/.config/wezterm/wezterm.lua"
backup_and_link \
  "$REPO_DIR/config/wezterm/dropdown.lua" \
  "$HOME/.config/wezterm/dropdown.lua"
backup_and_link \
  "$REPO_DIR/config/wezterm/base.lua" \
  "$HOME/.config/wezterm/base.lua"

echo ""

# 4. WezTerm toggle script
echo -e "  ${PURPLE}[4/5] WezTerm toggle script${NC}"
backup_and_link \
  "$REPO_DIR/scripts/wezterm-toggle.sh" \
  "$HOME/.config/wezterm/bin/wezterm-toggle.sh"

echo ""

# 5. Logseq journal
echo -e "  ${PURPLE}[5/5] Logseq journal${NC}"
BRAIN_DIR="$HOME/Documents/brain/pages"
if [[ -d "$BRAIN_DIR" ]]; then
  backup_and_link \
    "$REPO_DIR/logseq/Starship Setup.md" \
    "$BRAIN_DIR/Starship Setup.md"
else
  echo -e "  ${YELLOW}⚠ $BRAIN_DIR no existe — saltando symlink de Logseq${NC}"
  echo -e "    Creá el directorio o ajustá la ruta en install.sh"
fi

echo ""

# =============================================================================
# VERIFICACIÓN DE SYMLINKS
# =============================================================================

echo -e "${BLUE}▸ Verificando symlinks creados...${NC}"
echo ""

check_link() {
  local link="$1"
  if [[ -L "$link" ]]; then
    local target
    target="$(readlink "$link")"
    echo -e "  ${GREEN}✓${NC} $link → $target"
  else
    echo -e "  ${RED}✗ No es symlink:${NC} $link"
  fi
}

check_link "$HOME/.zshrc"
check_link "$HOME/.config/starship.toml"
check_link "$HOME/.config/wezterm/wezterm.lua"
check_link "$HOME/.config/wezterm/dropdown.lua"
check_link "$HOME/.config/wezterm/base.lua"
[[ -d "$BRAIN_DIR" ]] && check_link "$BRAIN_DIR/Starship Setup.md"

echo ""

# =============================================================================
# VALIDAR STARSHIP CONFIG
# =============================================================================

echo -e "${BLUE}▸ Validando starship.toml...${NC}"
# starship print-config valida el TOML y muestra la config resuelta
if starship print-config &>/dev/null; then
  echo -e "  ${GREEN}✓ Config válida (TOML parseado correctamente)${NC}"
else
  echo -e "  ${RED}✗ Error en starship.toml — revisá la sintaxis TOML${NC}"
fi

echo ""

# =============================================================================
# INSTRUCCIONES FINALES
# =============================================================================

echo -e "${GREEN}╔════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║           ¡Instalación completa!        ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Para activar los cambios, ejecutá:"
echo -e "  ${BLUE}exec zsh${NC}"
echo ""
echo -e "  Para inspeccionar qué módulos están activos:"
echo -e "  ${BLUE}starship explain${NC}"
echo ""
echo -e "  Rollback (si algo no funciona):"
echo -e "  ${BLUE}cp ~/.zshrc.bak.* ~/.zshrc && rm ~/.config/starship.toml${NC}"
echo ""
