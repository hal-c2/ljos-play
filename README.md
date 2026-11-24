# Ljós Play

Small living pixel-art worlds in QML. You describe a world, what is in it and
what everyone does, as nested objects with bindings. The engine does the
clock, the walking, who stands where, the drawing and the cleanup.

It is plain QML: it runs on Qt 6 and on [Ljós](https://github.com/hal-c2/ljos-ui),
with nothing to build.

## A whole world

A beetle wanders a clearing and naps on its leaf ([examples/first](examples/first/Main.qml)):

```qml
import QtQuick
import LjosPlay

// A beetle that wanders a clearing and naps on its leaf.
World {
    id: clearing

    width: 640
    height: 480
    columns: 12
    rows: 9

    Art {
        z: -1
        draw: [[0, 0, width, height, "#587a46"]]
    }

    Thing {
        tx: 8
        ty: 3
        columns: 2
        solid: true

        Art {
            draw: [[2, 4, 28, 9, "#8fbe5a"], [6, 8, 22, 1, "#587a46"]]
        }
        Spot {
            kind: "leaf"
            ty: 1
            face: "up"
        }
    }

    Actor {
        id: beetle

        property bool tired: false

        tx: 2
        ty: 6
        activities: [
            Activity {
                name: "nap"
                when: beetle.tired
                spot: "leaf"
                stay: [3000, 6000]
                onEnded: beetle.tired = false
            },
            Activity {
                name: "wander"
                wander: true
                stay: 800
                onEnded: beetle.tired = clearing.rng() < 0.3
            }
        ]
        overhead: Text {
            x: -width / 2
            y: -height
            visible: beetle.tired && beetle.arrived
            text: "z"
            color: "white"
        }

        Art {
            draw: [[4, 4, 8, 9, "#2b2133"], [5, 5, 3, 6, "#c94f6d"], [9, 5, 2, 6, "#c94f6d"]]
        }
    }
}
```

- **World** is the tiles. It scales them to fit and runs the clock.
- **Thing** is something on tiles, and **Spot** is a tile to do something on.
- **Actor** does the first of its **Activities** whose `when` is true. It walks
  there, stays, and `onEnded` changes what is true next.
- **Art** is drawn in art pixels: 16 to a tile.

Coordinates named `tx` and `ty` are tiles. Everything else inside a World is
in art pixels.

## Start your own

From the directory this repository is in:

```sh
cp -r ljos-play/starter my-world
cp -r ljos-play/qml my-world/
cd my-world
qml6 -I qml Main.qml
```

On Ljós the last line is `ljos run --project . Main.qml`. With
[the tasks](#on-ljós), `(cd ljos-play && mise run new ../my-world)` does the
copying, and prints the command that opens it. Edit `Main.qml`. If you paste the
world above into it instead, it runs the same way.

## Run an example

From this repository:

```sh
qml6 -I qml examples/snail-post/Main.qml
```

or `mise run run snail-post` on [Ljós](#on-ljós).

- [snail-post](examples/snail-post/Main.qml) lives by itself: snails carry
  letters, nap and gossip. It shows Crowds, sprite sheets, poses and talks.
- [dewlight](examples/dewlight/Main.qml) is played: keep the glowcaps lit with
  taps, the arrow keys, or Tab and Enter.

## On Ljós

[Ljós](https://github.com/hal-c2/ljos-ui) runs the same QML without Qt, and
its `ljos` tool opens, draws, checks and tests it. The [mise](https://mise.jdx.dev)
tasks here run it:

| Task | What it does |
| --- | --- |
| `mise run run [world]` | Opens a world in a window: `first`, `snail-post` (the default), `dewlight`, `starter`, or a `.qml` file here. `--watch` applies every save to the running world. |
| `mise run render [world]` | Draws it to `out/<world>.png` without a window; with no world, every example and the starter. `--settle <ms>` lets more of its time pass first. |
| `mise run test` | Runs the tests on Ljós's virtual clock. `mise run test -- --filter First` runs one case. |
| `mise run check` | Compiles everything and runs Ljós's lints. |
| `mise run new <dir>` | Starts your own world in a new directory: the starter, with the engine beside it. |

The tasks use the `ljos` that `LJOS` names, else the one on `PATH`, else the
newer build in a ljos-ui checkout beside this one (`../ljos-ui/target/debug`
or `release`). To get one, in a clone of ljos-ui:

```sh
mise run install   # puts ljos on PATH
```

or `cargo build -p ljos_cli` there and leave the checkout beside this one.

An agent can watch and drive a world while it runs:
`mise run run dewlight --headless --mcp inspect,input` serves it to MCP clients
on this machine, and prints where. `inspect` reads, `input` taps and presses
keys; see `ljos run --help` for the rest.

## How to

### Draw

`Art` takes rectangles, `[x, y, width, height, colour]`, or a function:

```qml
Art { draw: (ctx, width, height) => { ctx.fillStyle = "#335533"; ctx.fillRect(0, 0, width, height); } }
```

It paints again when `draw` changes. A function that reads changing values
needs them in `key`.

For someone who walks, use a `Sheet`: one column for each frame, and with
`rows: 3` a row each for facing down, sideways (draw it facing left) and up.

```qml
Sheet {
    columns: 2
    rows: 3
    frame: walker.frame
    facing: walker.dir
    draw: (frame, row) => [[], [[4, 4, 8, 9, "#c94f6d"]], [[5 + frame, 6, 1, 1, "#ffffff"]]]
}
```

The three lists are under, outlined, and over. One plain list works too.

### Make someone for each entry of some data

```qml
Crowd {
    model: ["Pim", "Moss"] // or objects with an `id`, or a number

    Actor {
        id: one
        Component.onCompleted: place(2, 2)
        Art { draw: [[4, 4, 8, 8, one.key === "Pim" ? "#c94f6d" : "#4f8fb0"]] }
    }
}
```

Each has its `key` and `entry`. One that leaves the model is released with
its claims, talks and sprites.

### Talk

```js
ant.tell(beetle, "Rain at seven.")  // walks up, says it, and is answered
ant.say("Hm.", 1500)                // a bubble where it stands

const line = ant.tell(beetle, "…")  // the words can come later,
ant.reword(line, "Rain at seven.")  // while it waits, walks or says them
```

Set `reply` on an Actor to choose what it answers.

### Let people act

```qml
World {
    id: meadow
    focus: true
    onTapped: (tx, ty) => hero.walkTo(tx, ty)

    Actor { id: hero; tx: 2; ty: 2 }

    Thing {
        id: gate
        tx: 8
        ty: 4
        Touchable { name: "Gate"; onActivated: hero.walkTo(gate.tx, gate.ty + 1) }
    }
}
```

A `Touchable` is reached with Tab, scrolls into view and is named for screen
readers. Give whatever only a tap can do a key as well, as Dewlight does.

### Put something over the world

`World.overlay` and `Actor.overhead` take items in screen pixels, so text
stays sharp. An Actor's overhead has its origin at the top middle of its head.

### Test it

Time is the world's own, and randomness comes from `seed`, so a test is exact:

```js
world.active = false // the test runs the clock
world.advance(50)    // 50 ticks of 40 ms
compare(hero.plan, "nap")
```

Use `world.rng()` instead of `Math.random()` and `world.now` instead of
`Date.now()`.

## What to expect of it

- Nothing ticks or repaints while the world is hidden or the application is
  inactive. When it is shown again after five seconds or more, `resumed`
  comes before anything else, to catch up in.
- On Qt, the clock also holds still while its window draws no frames: on
  Wayland and macOS, a window that is covered or on another workspace. A
  still world asks for one frame every other second to tell.
- The clock ticks every 40 ms while someone moves and every 200 ms when not.
- Sheets are painted a few a frame and then only moved.
- `tx` and `ty` on an Actor are where it starts. Move it afterwards with
  `walkTo` or `place`; the engine sets them from then on.
- On Ljós, scaled Canvases are soft until
  [ljos-ui#742](https://github.com/hal-c2/ljos-ui/issues/742) is fixed.

## Types

### World

A Flickable of `columns` × `rows` tiles.

| Property | |
|---|---|
| `columns`, `rows`, `tile` | the size; a tile is 16 art pixels |
| `seed`, `rng()` | the world's randomness |
| `name`, `backdrop` | for screen readers; the colour round the world |
| `active`, `busy` | whether the clock may run, and whether it needs to |
| `frames`, `drawn` | the window whose frames the clock follows; whether they are drawn |
| `now`, `ticks`, `bob` | its time in ms; its ticks; 0 or 1, to animate by |
| `poses` | the `Pose`s by which Actors stand |
| `zoom`, `margin`, `maxScale` | the camera; 1 fits. `pixelScale` is what is shown |
| `ready`, `sheetsPending` | bind `ready: sheetsPending === 0` to appear only once painted |
| `entrance` | where to go when the world is full |
| `fontScale` | of the bubbles' text |
| `overlay` | items over it, in screen pixels |
| `actors`, `actorCount` | who is in it, by key |

| Method | |
|---|---|
| `walkable(x, y)`, `nearestFree(x, y, key)` | about tiles |
| `path(x, y, toX, toY)` | the tiles to step on, or null |
| `spotFor(actor, kind)`, `claim(actor, spot)`, `release(actor)` | who has which tile |
| `zoomBy(factor)`, `reveal(item)` | the camera |
| `advance(n)`, `tick(ms)`, `stir()` | the clock; `stir` says a `ticked` handler moved something |
| `hash(text)`, `random(seed)`, `pick(rng, list)`, `between(rng, low, high)`, `shade(color, by)` | helpers |

Signals: `tapped(tx, ty)`, `ticked(dt)`, `resumed()`, `freed(index)`, `sheetPainted()`.

### Thing

`tx`, `ty`, `columns`, `rows`, `solid`. Its children are drawn from its top
left. One higher in pixels than its tiles stands up from them.

### Spot

`kind`, `tx`, `ty` (from the Thing it is in), `face` ("down", "left", "right",
"up"), `pose`, `offY` (pixels down, to sit), `seat` (only whoever goes there
steps on it), and `area` and `extra` for what you want carried on the goal.

### Actor

| Property | |
|---|---|
| `tx`, `ty`, `speed` | where it starts; art pixels a second |
| `activities` | what it can do, the most urgent first |
| `key`, `entry` | who it is; what a Crowd made it from |
| `walkFrames`, `standFrame`, `sitFrame`, `talkFrame` | which Sheet frames are which |
| `frameFor` | `(goal, time) =>` a frame, or null for the goal's Pose |
| `frame`, `dir` | bind a Sheet to these |
| `plan`, `goal`, `arrived` | what it is doing |
| `reply` | `(talk) =>` what it answers |
| `overhead`, `headX`, `headY`, `headZ` | items over its head, where that is, and how high among the others' |
| `manual` | you move it, with `step(ms)` and `show()` |

Methods: `walkTo(x, y)`, `place(x, y)`, `tell(actor, text)`, `reword(line, text)`,
`say(text, ms)`, `begin(activity)`, `decide(force)`. Signal: `reached(goal)`.

### Activity

| Property | |
|---|---|
| `name`, `when` | the plan's name; whether to do it |
| `spot`, `at`, `wander`, `goal` | one of: a Spot kind, `[x, y]`, anywhere, or `(actor) =>` a goal |
| `pose` | a Pose there, instead of the Spot's |
| `stay` | ms, or `[least, most]`; forever when not set |
| `mustArrive` | whether the stay waits for getting there |
| `mustSit` | whether the stay counts only at a seat |
| `keep` | plans it leaves running |

Signals: `chosen(actor)`, `ended(actor)`.

### Pose

`name`, `frames`, and `every`: ms a frame, or one number for each.

### Crowd

`model`, `role` (the id's name), `members`, and `sync(list)`, `keep(list)`,
`fill(list)` to do it yourself. Its child is the Actor to make.

### Art

`draw`, `key`. It fills what it is in unless given a size.

### Sheet

`columns`, `rows`, `cellWidth`, `cellHeight`, `gap`, `frame`, `facing`, `row`,
`mirrored`, `draw(frame, row)`, `key`, `outline`.

### Touchable

A MouseArea with `name`, `ring`, `pointedAt` and `activated()`.

## Tests

```sh
QT_QPA_PLATFORM=offscreen "$(qmake6 -query QT_INSTALL_BINS)/qmltestrunner" -import qml -input tests
```

It asks Qt 6 where its runner is: a plain `qmltestrunner` is Qt 5's on many
systems, and fails without saying why. On Ljós it is `mise run test`.
