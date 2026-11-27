# CostBar

> 🤖 **Este addon ha sido íntegramente _vibe-coded_** con [Claude Code](https://claude.com/claude-code). Tenlo en cuenta.
>
> 🤖 **This addon was entirely _vibe-coded_** with [Claude Code](https://claude.com/claude-code). Keep that in mind.

**[Español](#español) · [English](#english)**

---

## Español

Marca en la **barra de poder de EllesmereUI** lo que vas a gastar al pulsar una habilidad, sea maná, ira o energía. Al guerrero, además, le pone la **barra de ira con el color de la actitud**. Hecho para **WoW: Forever**. Antes se llamaba **StancePower**.

### Qué hace

**Recuadro de coste** (todas las clases)

Al pulsar una habilidad, un recuadro translúcido con el borde difuminado marca en la barra lo que cuesta.

| Caso | Qué marca |
|---|---|
| Habilidad instantánea y te llega | **Blanco** al final de lo que tienes: lo que vas a gastar. Se mantiene un momento y se desvanece, sin moverse al gastarlo |
| No te llega | **Blanco** sobre lo que tienes y **rojo** hasta el coste: lo que te falta |
| Hechizo con **tiempo de lanzamiento** | Queda **reservado** mientras lo lanzas (sigue a la regeneración) y se quita al terminar |
| **Golpe heroico** / **Rajar** en cola | Reservado hasta que sale el golpe o se cancela |
| **Ejecutar** | Blanco sobre toda tu ira (la gasta toda) |
| Canalizados | Destello normal: pagan al empezar |

Sale al pulsar el botón aunque la habilidad falle (sin objetivo, lejos, sin recurso), también desde macros.

**Color de la ira** (guerrero)

| Actitud | Color | Armas que tocan |
|---|---|---|
| Batalla | Amarillo | Dos manos o dos armas |
| Defensiva | Azul | Una mano + escudo |
| Rabiosa | Rojo | Dos manos o dos armas |

Si las armas no son las de la actitud, el color sale **bajado de tono**. Sin actitud, la barra se queda con el color de EllesmereUI.

### Requisitos

- **[EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI)** (obligatorio), con su barra de recursos o su marco de jugador.

### Instalación

1. Descarga el addon desde CurseForge o desde las *releases* de GitHub.
2. Copia la carpeta `CostBar` en la carpeta `Interface/AddOns/` de tu instalación de WoW: Forever.
3. Si tenías **StancePower**, borra su carpeta: CostBar se trae sus ajustes la primera vez.
4. Reinicia el juego.

### Opciones

En el panel de EllesmereUI, sección **CostBar**, o con **`/costbar`**:

- **Coste:** activar, recuadro de coste, su color y el de lo que falta, duración (0,8 s), borde difuminado (4 px), opacidad del interior (25 %) y qué barras se usan (barra de recursos y marco de jugador).
- **Actitud:** color de la ira por actitud, los tres colores, bajar el tono si las armas no tocan y cuánto (40 %).

### Comandos

- `/costbar` — abre la sección en el panel de EllesmereUI.
- `/costbar on` / `/costbar off` — activa o desactiva el addon.
- `/costbar debug` — al pulsar una habilidad escribe en el chat el hechizo, su coste, el recurso y lo que tienes (o «secreto» si el juego no deja leerlo).

### Cómo funciona y limitaciones

- Solo cambia **tu** barra: no toca los colores de poder de EllesmereUI, que afectarían también a otros jugadores y se guardarían en tu perfil.
- Si en esa barra tienes el **degradado** o el **color por umbral** de EllesmereUI, el color por actitud los sustituye.
- El coste y el recurso pueden ser valores **secretos** en WoW: Forever. El recuadro funciona sin leerlos, y los costes que se leen fuera de combate se guardan para usarlos en combate.
- EllesmereUI tiene su propia predicción de coste de maná para hechizos con lanzamiento. Si la tienes activada, desactívala para no ver dos marcas.
- En las macros que cambian de actitud, la pulsación que cambia de actitud no marca nada.

---

## English

Marks on **EllesmereUI's power bar** what you're about to spend when you press an ability, be it mana, rage or energy. For warriors it also colors the **rage bar by stance**. Made for **WoW: Forever**. Formerly **StancePower**.

### What it does

**Cost box** (every class)

When you press an ability, a translucent soft-edged box marks its cost on the bar.

| Case | What it marks |
|---|---|
| Instant ability you can afford | **White** at the end of what you have: what you'll spend. Holds for a moment and fades out, without moving when it's spent |
| Not enough | **White** over what you have and **red** up to the cost: what you're missing |
| **Cast-time** spell | Stays **reserved** while you cast it (follows regeneration) and goes away when the cast finishes |
| **Heroic Strike** / **Cleave** queued | Reserved until the swing lands or it's cancelled |
| **Execute** | White over all your rage (it spends it all) |
| Channeled spells | Regular flash: they pay up front |

It shows when you press the button even if the ability fails (no target, out of range, not enough resource), from macros too.

**Rage color** (warrior)

| Stance | Color | Matching weapons |
|---|---|---|
| Battle | Yellow | Two-hander or dual wield |
| Defensive | Blue | One-hand + shield |
| Berserker | Red | Two-hander or dual wield |

If your weapons don't match the stance, the color is **dimmed**. Outside any stance the bar keeps EllesmereUI's color.

### Requirements

- **[EllesmereUI](https://github.com/EllesmereGaming/EllesmereUI)** (required), with its resource bar or its player unit frame.

### Installation

1. Download from CurseForge or from the GitHub releases.
2. Copy the `CostBar` folder into the `Interface/AddOns/` folder of your WoW: Forever install.
3. If you had **StancePower**, delete its folder: CostBar imports its settings the first time.
4. Restart the game.

### Options

In the EllesmereUI panel, **CostBar** section, or with **`/costbar`**:

- **Coste (cost):** enable, cost box, its color and the missing part's, duration (0.8 s), soft edge (4 px), inner opacity (25%) and which bars are used (resource bar and player unit frame).
- **Actitud (stance):** rage color by stance, the three colors, dim when the weapons don't match and by how much (40%).

The settings page is in Spanish.

### Commands

- `/costbar` — opens the section in the EllesmereUI panel.
- `/costbar on` / `/costbar off` — enables or disables the addon.
- `/costbar debug` — when you press an ability, prints the spell, its cost, the resource and what you have (or "secret" if the game hides it).

### How it works & limitations

- Only **your** bar changes: EllesmereUI's power colors aren't touched, since that would also change other players' bars and be saved in your profile.
- If that bar uses EllesmereUI's **gradient** or **threshold color**, the stance color replaces them.
- Cost and resource can be **secret** values on WoW: Forever. The box works without reading them, and costs read out of combat are remembered for combat.
- EllesmereUI has its own mana cost prediction for cast-time spells. If you have it on, turn it off to avoid two marks.
- With macros that switch stance, the press that switches stance doesn't mark anything.
