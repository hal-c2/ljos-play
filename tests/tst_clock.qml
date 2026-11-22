import QtQuick
import QtTest
import LjosPlay

Item {
    id: root

    width: 320
    height: 240

    Component {
        id: ponds
        World {
            width: 320
            height: 240
            active: false
        }
    }

    TestCase {
        name: "Clock"
        when: windowShown

        SignalSpy {
            id: resumes
            signalName: "resumed"
        }

        function watched() {
            const world = createTemporaryObject(ponds, root);
            resumes.clear();
            resumes.target = world;
            return world;
        }

        function test_activated_again_it_reconciles_before_the_first_tick() {
            const world = watched();
            world.tickedAt = Date.now() - 600000;
            world.active = true;
            compare(resumes.count, 1);
            compare(world.ticks, 0);
            tryVerify(() => world.ticks > 0);
            compare(resumes.count, 1, "the first tick does not do it again");
        }

        function test_unhidden_it_reconciles_before_the_first_tick() {
            const world = watched();
            world.visible = false;
            world.active = true;
            compare(resumes.count, 0, "not while hidden");
            world.tickedAt = Date.now() - 600000;
            world.visible = true;
            compare(resumes.count, 1);
            compare(world.ticks, 0);
        }

        function test_it_reconciles_with_nothing_moving() {
            const world = watched();
            world.busy = false;
            world.tickedAt = Date.now() - 600000;
            world.active = true;
            compare(resumes.count, 1);
        }

        function test_a_glance_away_does_not() {
            const world = watched();
            world.tickedAt = Date.now() - 1000;
            world.active = true;
            compare(resumes.count, 0);
        }

        function test_out_of_sight_it_does_not_tick() {
            const world = watched();
            wait(450);
            compare(world.ticks, 0);
        }
    }
}
