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
