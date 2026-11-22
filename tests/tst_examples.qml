import QtQuick
import QtTest

Item {
    id: root

    width: 800
    height: 560

    TestCase {
        name: "Examples"
        when: windowShown

        function load(name) {
            const c = Qt.createComponent(Qt.resolvedUrl("../examples/" + name + "/Main.qml"));
            compare(c.status, Component.Ready, c.errorString());
            const world = createTemporaryObject(c, root);
            world.active = false;
            return world;
        }

        function test_snail_post_delivers_naps_and_gossips() {
            const post = load("snail-post");
            compare(post.actorCount, 8);
            let delivered = false, napped = false, talked = false;
            for (let i = 0; i < 12000 && !(delivered && napped && talked); i++) {
                post.advance(1);
                for (const snail of Object.values(post.actors)) {
                    delivered = delivered || snail.plan === "deliver" && snail.arrived;
                    napped = napped || snail.plan === "nap" && snail.arrived;
                    talked = talked || snail.talk?.phase === "say";
                }
            }
            verify(delivered, "a letter is delivered");
            verify(napped, "a snail naps");
            verify(talked, "a snail gossips");
        }

        function test_nobody_stands_on_anyone() {
            const post = load("snail-post");
            post.advance(1500);
            const stood = {};
            for (const snail of Object.values(post.actors)) {
                if (!snail.arrived)
                    continue;
                const at = snail.ty * post.columns + snail.tx;
                verify(!stood[at], "one to a tile");
                stood[at] = true;
            }
        }

        function test_dewlight_is_played() {
            const cave = load("dewlight");
            let keeper = Object.values(cave.actors)[0];
            cave.now = 10000;
            cave.advance(1);
            compare(cave.lit, 5, "one cap wilted");
            keeper.walkTo(7, 5);
            cave.advance(120);
            compare(cave.dew, 3, "filled at the pool");
            keeper.walkTo(2, 3);
            cave.advance(120);
            compare(cave.dew, 2, "gave dew to the wilted cap");
            compare(cave.lit, 6 - [13000, 17000, 21000, 25000, 29000].filter(t => t <= cave.now).length);
        }
    }
}
