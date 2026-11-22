import QtQuick
import LjosPlay

// Dewlight: you are a moth who keeps a cave of glowcaps lit. Fill up at the
// drip pool and carry dew to caps that fade. Tap, use the arrows, or Tab.
World {
    id: cave

    property int dew: 0
    property int lit: 0

    name: "Dewlight"
    width: 720
    height: 520
    columns: 16
    rows: 11
    seed: 9
    backdrop: "#15121f"
    focus: true
    poses: Pose { name: "sip"; frames: [0, 1] }

    onTapped: (tx, ty) => {
        forceActiveFocus();
        if (walkable(tx, ty))
            keeper.walkTo(tx, ty);
    }
    Keys.onPressed: event => {
        const by = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key];
        if (!by)
            return;
        event.accepted = true;
        const x = keeper.next >= 0 ? keeper.next % columns : keeper.tx;
        const y = keeper.next >= 0 ? Math.floor(keeper.next / columns) : keeper.ty;
        if (walkable(x + by[0], y + by[1]))
            keeper.walkTo(x + by[0], y + by[1]);
    }
    onTicked: count()

    function count() {
        let n = 0;
        for (let i = 0; i < caps.count; i++) {
            if (caps.itemAt(i)?.glowing)
                n++;
        }
        lit = n;
    }

    Art {
        z: -1
        draw: (ctx, w, h) => {
            ctx.fillStyle = "#2a2438";
            ctx.fillRect(0, 0, w, h);
            const draw = cave.random(3);
            for (let i = 0; i < 160; i++) {
                ctx.fillStyle = cave.pick(draw, ["#30293f", "#251f31", "#352d45"]);
                ctx.fillRect(Math.floor(draw() * w), Math.floor(draw() * h), 5, 2);
            }
        }
    }

    Thing {
        columns: cave.columns
        solid: true
        Art {
            draw: (ctx, w, h) => {
                ctx.fillStyle = "#1c1727";
                ctx.fillRect(0, 0, w, h - 5);
                for (let x = 0; x < w; x += 9)
                    ctx.fillRect(x, h - 6, 5, 2 + (x * 7) % 5);
            }
        }
    }

    Thing {
        id: pool

        tx: 7
        ty: 4
        columns: 2
        solid: true

        Art {
            draw: [[1, 2, 30, 13, "#141021"], [3, 4, 26, 9, "#3d7fa6"], [7, 6, 9, 1, "#9fe0ee"], [19, 9, 6, 1, "#6fb6d0"]]
        }
        Spot { kind: "pool"; ty: 1; face: "up"; pose: "sip" }
        Touchable {
            name: "Drip pool: fill up with dew"
            onActivated: keeper.walkTo(pool.tx, pool.ty + 1)
        }
    }

    Repeater {
        id: caps

        model: [[2, 2], [12, 2], [4, 7], [13, 6], [8, 8], [1, 5]]

        Thing {
            id: cap

            required property var modelData
            required property int index
            property real until: 9000 + index * 4000
            readonly property bool glowing: cave.now < until

            tx: modelData[0]
            ty: modelData[1]
            solid: true

            function water() {
                until = cave.now + 24000;
                cave.count();
            }

            Art {
                draw: cap.glowing
                    ? [[6, 8, 4, 7, "#d9f2c4"], [2, 3, 12, 7, "#141021"], [3, 4, 10, 5, "#7ef0b0"], [5, 5, 2, 2, "#eaffef"], [10, 7, 1, 1, "#eaffef"]]
                    : [[6, 10, 4, 5, "#5a5366"], [2, 7, 12, 5, "#141021"], [3, 8, 10, 3, "#655d74"]]
            }
            Touchable {
                name: "Glowcap " + (cap.index + 1) + (cap.glowing ? ", glowing" : ", wilted")
                onActivated: keeper.walkTo(cap.tx, cap.ty + 1)
            }
        }
    }

    Actor {
        id: keeper

        tx: 7
        ty: 7
        speed: 100
        walkFrames: [0, 1]
        onReached: goal => {
            if (goal.y === pool.ty + 1 && (goal.x === pool.tx || goal.x === pool.tx + 1)) {
                cave.dew = 3;
                say("Full!", 1200);
                return;
            }
            for (let i = 0; i < caps.count; i++) {
                const cap = caps.itemAt(i);
                if (cave.dew > 0 && !cap.glowing && Math.abs(cap.tx - goal.x) + Math.abs(cap.ty - goal.y) === 1) {
                    cap.water();
                    cave.dew--;
                }
            }
        }

        Sheet {
            columns: 2
            rows: 3
            frame: keeper.frame
            facing: keeper.dir
            outline: "#141021"
            draw: (frame, row) => {
                const wing = "#b9a4d8", body = "#efe3c2", up = frame ? 2 : 0;
                if (row === 1)
                    return [[], [[4, 7, 7, 4, body], [7, 3 + up, 5, 5, wing]], [[4, 8, 1, 1, "#141021"], [3, 5, 1, 2, body]]];
                return [[], [[6, 6, 4, 8, body], [2, 5 + up, 4, 5, wing], [10, 5 + up, 4, 5, wing]],
                    row === 0 ? [[6, 8, 1, 1, "#141021"], [9, 8, 1, 1, "#141021"]] : [[7, 9, 2, 4, "#d6c79f"]]];
            }
        }
    }

    overlay: Text {
        objectName: "hud"
        x: 10
        y: 8
        text: "dew " + cave.dew + " / 3    glowing " + cave.lit + " / " + caps.count
        color: "#eaffef"
        font.pixelSize: 15
        Accessible.role: Accessible.StaticText
        Accessible.name: text
    }
}
