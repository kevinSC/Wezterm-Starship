- # Starship Setup
  tags:: [[terminal]], [[zsh]], [[linux]], [[dotfiles]], [[manjaro]]
  date:: [[2026-04-04]]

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
  - El prompt tiene 2 líneas:
    - **Línea 1 izquierda**: `[OS]  usuario@hostname  directorio  git_branch git_status`
    - **Línea 1 derecha**: `duración_cmd  Día DD HH:MM:SS`
    - **Línea 2**: `❯` (el carácter de entrada)
  - Los separadores Powerline (``, ``) son caracteres Unicode de la familia Nerd Fonts (U+E0B0, U+E0B2). Cada uno "une" visualmente los segmentos coloreados.
  - Sequence de colores de izquierda a derecha:
    ```
    [#30363D] → [#7EE787 bg: user/host] → [#58A6FF bg: dir] → [#FFA657 bg: git] → transparente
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
