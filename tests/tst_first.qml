import QtQuick
import QtTest
import LjosPlay

Item {
    id: root

    width: 640
    height: 480

    property int bugs: 1

    Component {
        id: slots
        World {
            id: slotted
            active: false
            width: 320
            height: 240
            overlay: Repeater {
                model: root.bugs
                Item { objectName: "hud" }
            }
            Actor {
                tx: 1
                ty: 1
                overhead: Repeater {
                    model: root.bugs
                    Item { objectName: "hat" }
                }
            }
        }
    }

    TestCase {
        name: "First"
        when: windowShown

        function named(item, name) {
            let n = 0;
            for (let i = 0; i < item.children.length; i++)
                n += (item.children[i].objectName === name ? 1 : 0) + named(item.children[i], name);
            return n;
        }

        // A single child or Repeater given to a slot, as the README writes it.
        function test_slots() {
            root.bugs = 1;
            const w = createTemporaryObject(slots, root);
            compare(named(w.overlayItem, "hud"), 1);
            compare(named(w.overlayItem, "hat"), 1);
            root.bugs = 3;
            compare(named(w.overlayItem, "hud"), 3);
            compare(named(w.overlayItem, "hat"), 3);
        }

        function test_example() {
            const c = Qt.createComponent(Qt.resolvedUrl("../examples/first/Main.qml"));
            compare(c.status, Component.Ready, c.errorString());
            const w = createTemporaryObject(c, root);
            w.active = false;
            compare(w.actorCount, 1);
            compare(w.compile().spots.length, 1);
            verify(!w.walkable(8, 3) && !w.walkable(9, 3) && w.walkable(8, 4));
            const beetle = Object.values(w.actors)[0];
            let walked = false, napped = false;
            for (let i = 0; i < 3000 && !napped; i++) {
                w.advance(1);
                walked = walked || beetle.next >= 0;
                napped = beetle.plan === "nap" && beetle.arrived;
            }
            verify(walked, "it walks");
            verify(napped, "it gets to the leaf");
            compare([beetle.tx, beetle.ty].join(), "8,4");
        }
    }
}
