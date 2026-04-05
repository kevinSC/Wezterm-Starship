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

- ## La paleta de colores — GitHub Dark
  - La paleta no fue aleatoria. Usé exactamente los colores del tema GitHub Dark:
    - `#161B22` — fondo de todos los segmentos (el "oxford gray" de GitHub)
    - `#F0F6FC` — texto principal
    - `#58A6FF` — azul brillante para el directorio (mismo azul de los links en GitHub)
    - `#FFA657` — naranja atardecer para git (mismo naranja de las tags/variables)
    - `#7EE787` — verde menta para usuario/host (mismo verde de las adiciones en diffs)
    - `#D2A8FF` — púrpura suave para el tiempo (mismo púrpura de keywords en GitHub)
    - `#30363D` — gris medio para separadores (el borde de los cards en GitHub)
  - ¿Por qué esta paleta? Coherencia. Paso 12+ horas mirando GitHub. Esta paleta ya está en mi memoria visual.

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

- ## El truco del reloj en tiempo real
  - Starship re-renderiza el prompt SOLO cuando ejecutás un comando. Entonces, ¿cómo hacer que el reloj corra sin ejecutar nada?
  - La respuesta está en Zsh: `TRAPALRM` y `TMOUT`.
  - ```zsh
    TMOUT=1
    TRAPALRM() {
      zle reset-prompt
    }
    ```
  - `TMOUT=1` → Zsh llama a `TRAPALRM` cada 1 segundo cuando el shell está idle.
  - `zle reset-prompt` → el Zsh Line Editor redibuja el prompt sin mover el cursor ni perder lo que ya escribiste.
  - Starship se re-ejecuta con cada redibujado → el módulo `[time]` muestra la hora actualizada.
  - **Resultado**: reloj que corre en tiempo real, 0 dependencias externas, Zsh puro.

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
  - ### TRAPALRM rompe los menús de completion (Tab)
    - **El bug**: al escribir `cd ` y presionar Tab, el menú de directorios aparece y desaparece al instante.
    - **La causa**: `TRAPALRM` se dispara cada 1 segundo. Al llamar `zle reset-prompt`, Zsh redibuja el prompt completo — incluyendo cerrar cualquier menú visible.
    - **El diagnóstico**: cuando Tab abre el menú de selección, Zsh cambia el keymap activo a `menuselect`. Esta variable (`$KEYMAP`) era la clave.
    - **El fix**:
      ```zsh
      TRAPALRM() {
        [[ $KEYMAP == menuselect ]] && return   # ← esta línea salva todo
        zle reset-prompt
      }
      ```
    - **Por qué funciona**: antes de redibujar, verificamos si estamos en el keymap `menuselect`. Si es así, salimos sin hacer nada. El reloj se "pausa" mientras estás navegando el menú y retoma cuando cerrás.
    - **Aprendizaje**: `TMOUT` + `TRAPALRM` es una herramienta poderosa pero hay que ser consciente de que interrumpe cualquier cosa que esté usando el ZLE en ese momento.

- ## Resultado final
  - ```
     kevin@eva-23  ~/Experiments/Wezterm-Starship   main !     Sab 04 19:44:00
    ❯ 
    ```
  - El reloj corre en tiempo real. Los colores son exactamente los de la paleta GitHub Dark. Cada plugin funciona. Y lo más importante: entiendo exactamente qué hace cada línea.
