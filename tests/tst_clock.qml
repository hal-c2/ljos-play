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

    // A window whose frames a test draws, or that draws one when asked.
    Component {
        id: window
        QtObject {
            property bool answers: false
            property int asked: 0
            signal frameSwapped
            function update() {
                asked++;
                if (answers)
                    Qt.callLater(frameSwapped);
            }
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

        function test_with_no_frame_drawn_it_holds_still_until_one_is() {
            const world = watched();
            const frames = createTemporaryObject(window, root);
            world.frames = frames;
            world.active = true;
            verify(world.running);
            tryVerify(() => !world.running, 5000, "the frame asked for did not come");
            verify(frames.asked > 0);
            const ticks = world.ticks;
            wait(450);
            compare(world.ticks, ticks, "the clock holds still");
            resumes.clear();
            world.tickedAt = Date.now() - 600000;
            frames.frameSwapped();
            verify(world.running);
            compare(resumes.count, 1, "it catches up");
            tryVerify(() => world.ticks > ticks);
        }

        function test_a_still_world_on_screen_goes_on_with_few_frames() {
            const world = watched();
            const frames = createTemporaryObject(window, root, {
                answers: true
            });
            world.frames = frames;
            world.active = true;
            wait(3500);
            verify(world.running);
            verify(frames.asked > 0 && frames.asked <= 2, "a frame every other second, not " + frames.asked);
        }

        function test_in_a_window_that_draws_it_goes_on() {
            const world = watched();
            compare(world.frames, root.Window.window);
            world.active = true;
            wait(3500);
            verify(world.running, "a still world asks for a frame and it is drawn");
        }

        function test_with_no_frames_to_watch_it_follows_active() {
            const world = watched();
            world.frames = null;
            world.active = true;
            wait(2500);
            verify(world.running);
        }

        function test_out_of_sight_it_does_not_tick() {
            const world = watched();
            wait(450);
            compare(world.ticks, 0);
        }
    }
}
