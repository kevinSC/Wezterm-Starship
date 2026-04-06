# Starship Setup
tags:: [[Terminal]], [[zsh]], [[linux]], [[dotfiles]], [[manjaro]], [[WezTerm]], [[Wayland]], [[KDE Plasma]]
date:: [[2026-04-04]]
public:: false
- ## La historia
	- Llevaba tiempo usando la configuración por defecto de Manjaro: `manjaro-zsh-config` con el prompt de powerline que viene incluido. Funciona bien, pero nunca supe exactamente qué estaba pasando. Era una caja negra.
	- La idea surgió simple: quiero entender cada línea de mi shell. Sin Oh-My-Zsh, sin presets, sin magia invisible. Solo Zsh + Starship escritos a mano.
	- Inspiración visual: Powerlevel10k. Pero no quería instalar p10k — demasiadas opciones, demasiado automatizado. Starship me da el mismo resultado con total control.
- ## ¿Qué es Starship?
	- [[Starship]] es un prompt cross-shell escrito en Rust. Funciona con Zsh, Bash, Fish, y más.
	- Razones para elegirlo:
		- Es **extremadamente rápido** (Rust compiled, no Python, no Node)
		- Configurable con un solo archivo TOML (`~/.config/starship.toml`)
		- Sin framework — se integra directamente a cualquier shell
		- Detecta automáticamente el contexto: lenguaje, git, SSH, etc.
	- Lo que NO usé: presets. Starship tiene presets comunitarios (Pastel Powerline, Tokyo Night, etc.) pero quería diseñar el mío. El objetivo era saber qué hace cada línea.
- ## La paleta de colores — Evolución hasta TokyoNight
	- Empezamos con GitHub Dark buscando coherencia, pasamos por Gruvbox, pero terminamos en **TokyoNight**.
	- ¿Por qué esta paleta final? Porque el fondo del terminal (WezTerm) es un azul oscuro profundo. Gruvbox (al tener bases cálidas y amarronadas) se embarraba por completo, perdiendo contraste. TokyoNight usa tonos fríos (`#7aa2f7` celeste, `#9ece6a` verde cortante, `#1a1b26` bg profundo) que brillan y saltan a la vista sobre fondos azules.
- ## Arquitectura del prompt
	- El prompt tiene 2 líneas distribuidas así:
		- **Línea 1 izquierda**: `[OS]  usuario  directorio  git_branch git_status [lenguajes]` (Conectados al estilo Powerline clásico con ``).
		- **Línea 1 derecha**: `[duración_cmd]  [hostname]  [HH:MM:SS]` (Formateados como pastillas independientes separadas por espacios usando `` y ``).
		- **Línea 2**: `❯` (El carácter de entrada minimalista en la línea inferior).
	- Sequence de colores de izquierda a derecha en la línea principal:
	  ```
	  [#9ece6a bg: OS/user] → [#7aa2f7 bg: dir] → [#ff9e64 bg: git] → [#414868 bg: lenguajes] → transparente
	  ```
- ## Los plugins de Zsh — por qué sin gestor
	- Manjaro ya instala 3 plugins vía pacman:
		- `zsh-autosuggestions`
		- `zsh-syntax-highlighting`
		- `zsh-history-substring-search`
	- La forma usual sería usar un gestor como zinit o antigen. Decidí NO hacerlo.
	- **Razón**: los plugins ya están en `/usr/share/zsh/plugins/`. Un gestor solo agrega:
		- Un paso de inicialización lento
		- Una dependencia externa
		- Complejidad en la instalación en otros PCs
	- La alternativa: `source /ruta/al/plugin.zsh` directo. Tres líneas, cero magia, startup instantáneo.
- ## Re-arquitectura del reloj asíncrono puro (TRAPALRM sin ZLE)
	- Hacer `zle reset-prompt` en `TRAPALRM` resultó ser una muy mala idea a largo plazo: cerraba los menús de autocompletado si el usuario tardaba más de 1 segundo, rompía los comandos largos y era invasivo con Zsh Line Editor.
	- El fix brutal: **Dibujado asincrónico por ANSI Math**.
		- Abandonamos `zle reset-prompt`. Dejamos que Starship maneje el prompt estático estándar.
		- Hacemos que `TRAPALRM` escriba el reloj *directamente sobre el margen derecho de la pantalla* calculando su posición.
		- ```bash
		  local col=$(( COLUMNS - ${#t} ))
		  printf '\e7\e[%dG\e[38;2;...m... %s\e[0m\e8' "$col" "$time_str"
		  ```
		- Secuencia mágica: `\e7` guarda posición cursor, `\e[%dG` lo mueve al límite derecho exacto, dibuja el reloj a fuego con RGB hardcodeado usando ANSI escapado, y `\e8` restaura el cursor original. Totalmente libre de parpadeos y bugs de autocompletado.
- ## Estructura del repositorio — el sistema de dotfiles
	- La filosofía: los archivos viven en el repo. El sistema usa symlinks.
	- ```
	  Wezterm-Starship/
	  ├── config/zshrc           ← fuente real del .zshrc
	  ├── config/starship.toml   ← fuente real del starship.toml
	  ├── logseq/Starship Setup.md  ← este archivo
	  ├── install.sh             ← crea los symlinks
	  └── README.md              ← guía de instalación
	  ```
	- Los symlinks que crea `install.sh`:
		- `~/.zshrc` → `repo/config/zshrc`
		- `~/.config/starship.toml` → `repo/config/starship.toml`
		- `~/Documents/brain/pages/Starship Setup.md` → `repo/logseq/Starship Setup.md`
	- **Ventaja**: editás en el repo, el sistema lo ve en tiempo real. Un `git pull` actualiza todo.
- ## Dificultades y aprendizajes
	- ### `plugins=(git ssh-agent)` era mentira
		- Ese bloque en el `.zshrc` original de Manjaro es sintaxis de Oh-My-Zsh. Sin OMZ instalado, esa línea no hacía absolutamente nada. Los plugins no se cargaban.
		- Aprendizaje: no copies configuración sin entender qué framework la procesa.
	- ### Los bindkeys de history-substring-search DEBEN ir después del source
		- Si ponés los `bindkey '^[[A' history-substring-search-up` antes de hacer source del plugin, los bindings no funcionan. El plugin registra las funciones al cargarse.
		- Orden correcto: source → bindkeys.
	- ### zsh-syntax-highlighting siempre al final de los plugins
		- Este plugin intercepta el ZLE (Zsh Line Editor). Si se carga antes de otros plugins que también lo modifican, puede romperlos.
		- Orden recomendado por la documentación oficial: siempre source highlighting de ÚLTIMO entre los plugins.
	- ### starship init debe ser la ÚLTIMA línea
		- Starship instala sus propios hooks en el PROMPT de Zsh. Si algo se carga después, puede pisar esos hooks y romper el prompt.
	- ### ZLE Bugs superados
		- Anteriormente documentamos que el menú se cerraba (`KEYMAP == menuselect`). Ya no hace falta ni siquiera capturarlo. Todo esto lo descartamos redibujando con secuencias ANSI sobre de la interfaz, eludiendo por completo la interferencia con ZLE.
	- ### El estilo "Burbujas / Pastillas independientes" en el margen derecho
		- En la configuración original, al aplicar un powerline continuo derecho ``, teníamos fugas de color de fondo (el bloque morado de `cmd_duration` dejaba un feo hueco pegado a `hostname` cuando no había comandos largos).
		- **Fix Visual**: Transición de modelo contiguo a "Burbuja": cada elemento derecho es independiente `[](fg)[ CONTENIDO ][ ](fg).` Al tener espacios vacíos transparentes al final de cada componente en Starship, solucionamos todo choque potencial de fondos y conseguimos unos bordes circulares elegantísimos que combinan perfecto con el concepto de terminal moderna.
- ## Resultado final
	- Logramos un prompt asíncrono con iconos expresivos Nerd Fonts (, , 󰐖), esquema TokyoNight perfecto para contrastar el Wezterm azul de fondo. Cada burbuja flota hermosamente. Entendemos cada línea de lo que sucede bajando todo a la matemática de secuencias de escape ANSI.
- ## Guía de instalación paso a paso
	- ### 0. Prerrequisitos — qué necesitás antes de empezar
		- **Zsh** — la shell que vamos a configurar
			- En Arch/Manjaro: `sudo pacman -S zsh`
			- Verificar: `zsh --version`
		- **Starship** — el prompt engine escrito en Rust
			- Instalación oficial (cross-distro): `curl -sS https://starship.rs/install.sh | sh`
			- En Arch/Manjaro también: `sudo pacman -S starship`
			- Verificar: `starship --version`
		- **Una Nerd Font** — necesaria para los íconos (, , etc.)
			- Recomendada: JetBrains Mono Nerd Font o cualquier variante de Nerd Fonts
			- Descargar desde: https://www.nerdfonts.com/font-downloads
			- Configurar en WezTerm: `font = wezterm.font("JetBrainsMono Nerd Font")`
			- Sin esta fuente, los íconos del prompt aparecen como `?` o cuadraditos vacíos
		- **Plugins de Zsh** — en Arch/Manjaro se instalan con pacman (ya están en `/usr/share/zsh/plugins/`)
			- `sudo pacman -S zsh-autosuggestions zsh-syntax-highlighting zsh-history-substring-search`
			- En otras distros (Ubuntu/Debian): `apt install zsh-autosuggestions zsh-syntax-highlighting`
			- En otras distros el path puede ser diferente → ajustar las rutas de `source` en el `.zshrc`
	- ### 1. Clonar el repositorio
		- ```bash
		  git clone https://github.com/kevinmerida/Wezterm-Starship.git ~/Experiments/Wezterm/Wezterm-Starship
		  cd ~/Experiments/Wezterm/Wezterm-Starship
		  ```
		- El path de clonado puede ser cualquiera — el `install.sh` detecta su propia ubicación automáticamente con `BASH_SOURCE[0]`
	- ### 2. Ejecutar el instalador
		- ```bash
		  chmod +x install.sh
		  ./install.sh
		  ```
		- El script hace **automáticamente** en este orden:
			- **Verifica dependencias**: starship, zsh, cada plugin. Falla con mensaje claro si falta algo crítico.
			- **Backup de archivos existentes**: si ya tenés un `~/.zshrc`, lo renombra a `~/.zshrc.bak.20260405_123456` antes de sobreescribir. Nunca borra nada.
			- **Crea symlinks**: conecta el repo con las rutas del sistema. Lo que editás en el repo se refleja inmediatamente en el sistema.
			- **Valida el TOML**: ejecuta `starship print-config` para confirmar que `starship.toml` no tiene errores de sintaxis.
		- Si el directorio `~/Documents/brain/pages/` no existe, el step de Logseq se saltea con un warning (no es crítico)
	- ### 3. Hacer Zsh tu shell por defecto
		- Si Zsh no es tu shell por defecto todavía:
		- ```bash
		  chsh -s $(which zsh)
		  ```
		- Luego cerrar sesión y volver a entrar, o simplemente: `exec zsh`
	- ### 4. Activar la configuración
		- ```bash
		  exec zsh
		  ```
		- Esto reemplaza el proceso de shell actual con uno nuevo que carga el `.zshrc` fresco
		- Alternativa (si querés mantener el proceso actual): `source ~/.zshrc`
	- ### 5. Verificar que todo funciona
		- **El prompt aparece** con los íconos, el usuario, el directorio y la rama git (si estás en un repo)
		- **El reloj en tiempo real** se actualiza en el margen superior derecho cada segundo
		- **Autosuggestions funciona**: escribí `git` y fijate si aparece una sugerencia en gris
		- **Syntax highlighting funciona**: escribí un comando válido (`ls`) → verde. Uno inventado (`aaaa`) → rojo
		- **History substring search funciona**: escribí `git`, apretá ↑ → deberías ver solo comandos que empezaron con `git`
		- Para inspeccionar qué módulos de Starship están activos en el directorio actual:
			- ```bash
			  starship explain
			  ```
	- ### 6. Rollback (si algo sale mal)
		- El backup automático hace esto seguro:
		- ```bash
		  # Restaurar zshrc original
		  cp ~/.zshrc.bak.* ~/.zshrc
		  
		  # Eliminar el starship.toml del repo
		  rm ~/.config/starship.toml
		  
		  # Volver al shell anterior
		  exec zsh
		  ```
- ## Anatomía detallada de los archivos
	- ### `config/zshrc` — El corazón de la configuración de Zsh
		- Está organizado en 11 secciones claramente delimitadas. El orden importa.
		- #### § 1. OPTIONS
			- Configura el comportamiento global de Zsh con `setopt`
			- `autocd` → si escribís el nombre de un directorio sin `cd`, Zsh hace el `cd` solo. Menos tipeo.
			- `correct` → si escribís `gti` en vez de `git`, Zsh te pregunta si quisiste decir `git`
			- `extendedglob` → habilita patrones avanzados de glob: `^*.txt` (todo menos .txt), `**/*.go` (recursivo)
			- `histignorealldups` + `histignorespace` → el historial no guarda duplicados ni comandos que empiezan con espacio (útil para passwords temporales: ` mi-password-secreto`)
			- `inc_append_history` → cada comando se guarda al historial INMEDIATAMENTE, no al cerrar la sesión. Si el terminal crashea, no perdés historia.
		- #### § 2. HISTORY
			- `HISTFILE=~/.zhistory` → dónde se persiste el historial entre sesiones
			- `HISTSIZE=10000` / `SAVEHIST=10000` → 10k entradas en memoria y en disco
			- `WORDCHARS` → lista de caracteres que Zsh NO considera separadores de palabra. Removemos `/`, `&`, `.`, `;` para que `Ctrl+W` borre palabras de forma más intuitiva en paths (`/home/user/docs` → borra `docs`, no todo el path)
		- #### § 3. COMPLETIONS
			- `autoload -U compinit colors zcalc` → carga los módulos de completions, colores y calculadora matemática en Zsh
			- `zmodload zsh/complist` → **crítico**: carga el módulo que habilita el keymap `menuselect`. Sin esto, el menú Tab funciona pero el reloj asíncrono (TRAPALRM) lo cierra cada segundo porque redibuja la pantalla. Con `complist`, Tab entra a un keymap separado que TRAPALRM no interfiere.
			- `compinit -d` → inicializa el sistema de completions con cache (el `-d` evita regenerar si ya existe)
			- Los `zstyle` configuran el comportamiento del menú de completions:
				- `matcher-list` → completions case-insensitive en ambas direcciones
				- `list-colors` → usa los mismos colores de `ls` (via `LS_COLORS`) para colorear el menú
				- `menu select` → habilita el menú navegable con flechas (sin esto, Tab solo lista, no navega)
				- `use-cache` → cachea completions lentas (git, npm, etc.) en `~/.zsh/cache`
		- #### § 4. COLORS
			- `eval "$(dircolors -b)"` → genera `LS_COLORS` basado en la configuración del sistema. Colorea `ls` automáticamente.
			- Las variables `LESS_TERMCAP_*` → colorean las `man pages` dentro de `less`. Normalmente las man pages son blanco sobre negro, esto las hace legibles con verde (negritas) y cyan (subrayados).
			- `export LESS=-R` → hace que `less` interprete los escape codes de color en lugar de mostrarlos como texto raw (`ESC[01;32m`)
		- #### § 5. KEYBINDINGS
			- `bindkey -e` → activa el **modo Emacs** para la línea de comandos. Esto no significa usar Emacs — significa que los shortcuts son los de Emacs: `Ctrl+A` (inicio de línea), `Ctrl+E` (fin), `Ctrl+R` (búsqueda histórica), `Ctrl+W` (borrar palabra), etc.
			- El resto de los `bindkey` mapean teclas físicas a acciones:
				- `'^[[7~'` y `'^[[H'` → ambos son la tecla `Home` pero con diferentes escape codes según el terminal (rxvt vs xterm). Se mapean los dos para compatibilidad.
				- `'^[[3~'` → tecla `Delete` (borrar carácter bajo el cursor, no el anterior)
				- `'^[[5~'` / `'^[[6~'` → `Page Up` / `Page Down` → búsqueda en historial por prefijo. Diferente al history-substring-search de la § 8.
				- `'^[[1;5C'` / `'^[[1;5D'` → `Ctrl+→` / `Ctrl+←` → navegar por palabras (más rápido que carácter a carácter)
		- #### § 6. ALIASES
			- Shortcuts que reemplazan comandos con versiones más útiles:
				- `cp='cp -i'` → pide confirmación antes de sobreescribir. Evita el clásico accidente `cp archivo.txt /directorio/` cuando `directorio/archivo.txt` ya existe.
				- `df='df -h'` → muestra el uso de disco en formato humano (`10G`, `500M`) en vez de bloques de 512 bytes
				- `ll='ls -lah'` → listado completo: permisos, owner, tamaño humano, fecha, incluyendo ocultos
		- #### § 7. PLUGINS (source directo)
			- **Filosofía**: los tres plugins se cargan con `source` directo al path de sistema. Sin gestor (zinit, antigen, Oh-My-Zsh).
			- Cada `source` está envuelto en `[[ -f /ruta ]] && source /ruta` → si el plugin no está instalado, no falla, simplemente lo ignora.
			- **Orden obligatorio**:
				- Primero: `zsh-autosuggestions` (no depende de nadie)
				- Segundo: `zsh-syntax-highlighting` (debe ir DESPUÉS de autosuggestions, y ANTES de cargar la § 8)
				- Tercero: `zsh-history-substring-search` (se carga, pero sus bindkeys van en la § 8)
			- Por qué `zsh-syntax-highlighting` debe ser el último plugin: intercepta el ZLE (Zsh Line Editor) y lo envuelve. Si otro plugin también modifica ZLE después, puede romper el highlighting.
		- #### § 8. BINDKEYS POST-PLUGIN
			- Las teclas ↑↓ se asignan a `history-substring-search-{up,down}` DESPUÉS de cargar el plugin.
			- **Por qué aquí y no en § 5**: el plugin registra las funciones `history-substring-search-up/down` al ejecutarse (`source`). Si intentás hacer `bindkey` antes del `source`, las funciones no existen todavía → bindkey silenciosamente no hace nada.
			- Se usan dos formatos de escape code (`'^[[A'` y `$terminfo[kcuu1]`) para cubrir WezTerm, Kitty, y terminales más antiguos.
		- #### § 9. RELOJ EN TIEMPO REAL (TRAPALRM)
			- `TMOUT=1` → le dice a Zsh que dispare `TRAPALRM` cada 1 segundo cuando la shell está idle
			- `TRAPALRM()` es el handler. Se ejecuta cada segundo. Hace:
				- `date +'%H:%M:%S'` → obtiene la hora actual como string
				- `local col=$(( COLUMNS - ${#t} ))` → calcula la columna donde debe empezar el reloj. `COLUMNS` es el ancho del terminal en caracteres. `${#t}` es el largo del string del reloj. La diferencia es la columna de inicio para que quede pegado a la derecha.
				- El `printf` con escape sequences ANSI:
					- `\e7` → **DEC Save Cursor**: guarda la posición X/Y del cursor antes de mover nada
					- `\e[A` → sube 1 línea (el reloj va en la línea del prompt, el cursor está en la línea 2 vacía)
					- `\e[{N}G` → mueve el cursor a la columna N (calculada arriba)
					- `\e[38;2;R;G;Bm` → color de texto en formato RGB de 24 bits (True Color)
					- `\e[48;2;R;G;Bm` → color de fondo en formato RGB de 24 bits
					- `\e8` → **DEC Restore Cursor**: regresa el cursor exactamente donde estaba antes del `\e7`
			- **Por qué este approach y no `zle reset-prompt`**: `zle reset-prompt` redibuja todo el prompt, incluyendo el menú de autocompletado — lo que cerraba el menú cada segundo. Con escape sequences directas, solo tocamos los píxeles del reloj y nada más. ZLE no se entera.
		- #### § 10. ENVIRONMENT / TOOLS
			- Linuxbrew (Homebrew para Linux): si está instalado en `/home/linuxbrew/`, se configura su PATH y variables de entorno. Envuelto en `[[ -f ... ]]` → no falla si no está.
			- OSC 7 (mzc_termsupport_cwd): secuencia de escape estándar que notifica al terminal emulador del directorio actual. WezTerm la usa para:
				- Abrir nuevas tabs en el mismo directorio (`Ctrl+Shift+T`)
				- Abrir splits en el mismo directorio
			- Se registra vía `add-zsh-hook precmd` → se ejecuta antes de cada prompt (precmd hook)
		- #### § 11. STARSHIP — siempre al final
			- `eval "$(starship init zsh)"` → Starship genera código Zsh que instala sus propios hooks en `PROMPT` y `RPROMPT`
			- **Por qué al final**: si algo se carga DESPUÉS de Starship, puede pisar sus hooks. El orden correcto es: todos los plugins y hooks primero, Starship último.
	- ### `config/starship.toml` — El diseño visual del prompt
		- #### Sistema de paleta nombrada
			- En vez de escribir `#7aa2f7` en 20 lugares, se define `color_blue = '#7aa2f7'` en `[palettes.tokyonight]` y se usa `fg:color_blue` en todos los módulos.
			- Cambiar un color del tema = cambiar **una sola línea** en la paleta.
			- `palette = 'tokyonight'` en la sección global activa la paleta.
		- #### `format` — El layout de la línea 1 izquierda
			- Es un string multilínea que describe exactamente el orden visual de los segmentos:
			- ```
			  [](fg:color_green)   ← triángulo de apertura (color de fondo = color_green)
			  $os                  ← ícono del OS (fondo color_green)
			  $username            ← usuario (fondo color_green)
			  [](fg:color_green bg:color_blue)  ← separador powerline: cierra green, abre blue
			  $directory           ← path (fondo color_blue)
			  [](fg:color_blue bg:color_orange) ← separador: cierra blue, abre orange
			  $git_branch $git_status          ← git (fondo color_orange)
			  [](fg:color_orange bg:color_bg1) ← separador: cierra orange, abre bg1
			  [módulos de lenguaje]            ← lenguajes detectados (fondo color_bg1)
			  [ ](fg:color_bg1)               ← triángulo de cierre + espacio transparente
			  $fill                            ← espacio dinámico hasta la derecha
			  $line_break                      ← salto a línea 2
			  $character                       ← ❯ en línea 2
			  ```
			- La magia de los separadores ``: su `fg` es el color del segmento que cierra, su `bg` es el color del segmento que abre. Así se crea la ilusión de triángulos sin bordes.
		- #### `right_format` — La línea 1 derecha
			- `right_format = """$cmd_duration$hostname$time"""`
			- Módulos en orden: duración del último comando (si tardó >2s), hostname, y reloj estático de Starship
			- Cada módulo en el right_format usa el estilo "burbuja independiente": `[](fg:color) [ contenido ]($style) [ ](fg:color)`. El espacio transparente al final evita que los fondos colindantes se fundan.
		- #### Módulos de lenguaje (C, Rust, Go, Node, Python...)
			- Todos siguen el mismo patrón: `'[[ $symbol($version) ](fg:color_purple bg:color_bg1)]($style)'`
			- Starship los detecta automáticamente: si el directorio tiene un `package.json` → muestra Node.js. Si tiene `Cargo.toml` → muestra Rust. Sin archivos relevantes → no aparecen (no ocupan espacio).
			- Están todos deshabilitados los que no usás (`[aws] disabled = true`, etc.) para mantener el prompt limpio y rápido.
		- #### `[character]` — El ❯ de la línea 2
			- Cambia de color según el resultado del último comando:
				- Verde (`color_green`) → comando exitoso (exit code 0)
				- Rojo (`color_red`) → comando falló (exit code != 0)
				- Azul (`color_blue`) → modo normal de Vim (vimcmd_symbol `❮`)
				- Púrpura (`color_purple`) → modo reemplazar de Vim
				- Naranja (`color_orange`) → modo visual de Vim
	- ### `install.sh` — El instalador inteligente
		- #### Función `backup_and_link(src, dest)`
			- Recibe la ruta fuente (en el repo) y el destino (en el sistema)
			- **Paso 1**: crea el directorio padre si no existe (`mkdir -p`)
			- **Paso 2**: si el destino existe Y no es ya un symlink → lo renombra a `destino.bak.TIMESTAMP`. Si ya es un symlink (reinstalación) → lo sobreescribe directamente sin backup redundante.
			- **Paso 3**: `ln -sf src dest` crea el symlink (`-f` fuerza sobreescribir si existe, `-s` hace symlink en vez de hardlink)
		- #### Verificación de dependencias
			- Usa `command -v starship &>/dev/null` → verifica que el binario existe en PATH sin ejecutarlo
			- Starship es **obligatorio** (falla con `exit 1` si no está). Zsh también.
			- Los plugins son **warnings** (continúa la instalación pero avisa el comando para instalarlos)
		- #### El symlink de Logseq
			- Solo se crea si `~/Documents/brain/pages/` existe. Si no, muestra un warning pero no falla.
			- Este symlink conecta la nota de Logseq directamente al repo → editar la nota en Logseq = editar el archivo en el repo = `git commit` documenta la nota.
		- #### Validación de starship.toml
			- `starship print-config &>/dev/null` → Starship parsea el TOML y si hay un error de sintaxis sale con código != 0. El script lo captura y avisa antes de que el usuario lo descubra en el próximo `exec zsh`.
- ## Flujo completo del sistema
	- Así interactúan todos los componentes al abrir un terminal:
	- ```
	  WezTerm abre → ejecuta Zsh
	      ↓
	  Zsh carga ~/.zshrc (symlink → repo/config/zshrc)
	      ↓
	  § 1-6: Opciones, historia, completions, colores, keybindings, aliases
	      ↓
	  § 7: Source de los 3 plugins desde /usr/share/zsh/plugins/
	      ↓
	  § 8: Bindkeys de history-substring-search (DESPUÉS del source)
	      ↓
	  § 9: TMOUT=1 activa TRAPALRM (reloj asíncrono cada segundo)
	      ↓
	  § 10: OSC 7 hook → WezTerm sabe el directorio actual
	      ↓
	  § 11: eval "$(starship init zsh)" → Starship toma control del PROMPT
	      ↓
	  Starship lee ~/.config/starship.toml (symlink → repo/config/starship.toml)
	      ↓
	  Prompt izquierdo: [OS][user][dir][git][langs] ──fill── (Starship)
	  Prompt derecho:   [dur][host][time] (Starship right_format)
	  Reloj dinámico:   actualizado por TRAPALRM cada segundo (ANSI directo)
	  ```
	- La clave del diseño: **Starship dibuja el prompt estático** y **TRAPALRM dibuja el reloj dinamico por encima**, sin que ninguno interfiera con el otro porque operan en capas diferentes (hooks de Zsh vs escape sequences directas al terminal).