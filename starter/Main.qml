import QtQuick
import LjosPlay

// Your world starts here: a pond, a lily pad and one frog.
// Change the numbers and colours, then copy a Thing or an Actor.
World {
    id: pond

    name: "Pond"
    width: 640
    height: 480
    columns: 12 // how many tiles of 16 art pixels
    rows: 9
    backdrop: "#234b63"

    // The ground is under everything.
    Art {
        z: -1
        draw: [[0, 0, width, height, "#3f7f9f"]]
    }

    // Things are on tiles. A solid one is walked round.
    Thing {
        tx: 2
        ty: 1
        solid: true

        Art {
            draw: [[4, 2, 2, 12, "#2f5d3a"], [9, 5, 2, 9, "#2f5d3a"], [4, 0, 2, 5, "#8a5a3a"]]
        }
    }

    Thing {
        tx: 7
        ty: 4
        columns: 2

        Art {
            draw: [[2, 4, 28, 10, "#6fb35a"], [15, 4, 2, 5, "#3f7f9f"]]
        }
        // Spots are where things are done.
        Spot {
            kind: "pad"
        }
    }

    // An Actor does the first of its activities whose `when` is true.
    Actor {
        id: frog

        property bool tired: false

        tx: 2
        ty: 6
        speed: 80
        walkFrames: [0, 1]
        activities: [
            Activity {
                name: "rest"
                when: frog.tired
                spot: "pad"
                stay: 3000
                onEnded: frog.tired = false
            },
            Activity {
                name: "swim"
                wander: true
                stay: [500, 1500]
                onEnded: frog.tired = pond.rng() < 0.4
            }
        ]
        // Overhead is in screen pixels, so text stays readable.
        overhead: Text {
            x: -width / 2
            y: -height
            visible: frog.tired && frog.arrived
            text: "ribbit"
            color: "white"
        }

        // A Sheet is painted once: [x, y, width, height, colour] for each frame.
        Sheet {
            columns: 2
            frame: frog.frame
            draw: frame => [[3, 6, 10, 7, "#9bd66a"], [4, 4, 2, 3, "#e8f7c8"], [10, 4, 2, 3, "#e8f7c8"],
                [5, 5, 1, 1, "#1d2b1d"], [10, 5, 1, 1, "#1d2b1d"], [2 - frame, 12, 4, 2, "#6fa84a"], [10 + frame, 12, 4, 2, "#6fa84a"]]
        }
    }
}
