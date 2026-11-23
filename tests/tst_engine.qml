import QtQuick
import QtTest
import LjosPlay

Item {
    id: root

    width: 400
    height: 300

    Component {
        id: touchables

        Touchable {
            property bool focusIt: false

            focus: focusIt
            name: "bound"
        }
    }

    Component {
        id: yards

        World {
            id: yard

            property alias wall: wall
            property alias crowd: crowd
            property alias art: art
            property alias button: button
            property int wakes: 0

            width: 400
            height: 300
            active: false
            columns: 12
            rows: 8
            seed: 5
            poses: [
                Pose { name: "dig"; frames: [2, 3]; every: 100 },
                Pose { name: "nod"; frames: [4, 5]; every: [300, 100] }
            ]

            Art {
                id: art
                z: -1
                draw: [[0, 0, width, height, "#335533"]]
            }
            Thing {
                id: wall
                tx: 4
                rows: 6
                solid: true
                Spot { kind: "bench"; tx: 1; ty: 2; face: "left"; pose: "dig"; extra: ({ worth: 7 }) }
            }
            Thing {
                tx: 11
                ty: 7
                Touchable {
                    id: button
                    name: "Corner"
                    onActivated: yard.wakes++
                }
            }
            Spot { kind: "chair"; tx: 8; ty: 6; seat: true }
            Crowd {
                id: crowd
                Actor {
                    id: one
                    property bool keen: false
                    walkFrames: [0, 1]
                    sitFrame: 6
                    talkFrame: 7
                    reply: talk => "heard " + talk.text
                    activities: Activity {
                        name: "dig"
                        when: one.keen
                        spot: "bench"
                        stay: 1000
                        onEnded: one.keen = false
                    }
                    Sheet {
                        columns: 2
                        frame: one.frame
                        draw: () => [[2, 2, 8, 8, "#ffcc00"]]
                    }
                }
            }
        }
    }

    Component {
        id: rests

        Activity {
            property int rested: 0
            name: "rest"
            stay: 200
            mustSit: true
            goal: actor => ({ x: 2, y: 2, face: 0, offY: 0, pose: "", kind: "wait" })
            onEnded: rested++
        }
    }

    Component {
        id: walls

        Thing { solid: true }
    }

    Component {
        id: activities

        Activity {}
    }

    TestCase {
        name: "Engine"
        when: windowShown

        SignalSpy {
            id: paints
            signalName: "painted"
        }

        function yard() {
            return createTemporaryObject(yards, root);
        }

        function people(world, ...keys) {
            world.crowd.sync(keys);
            return keys.map(key => world.actors[key]);
        }

        function test_tiles_come_from_things_and_spots() {
            const w = yard();
            verify(!w.walkable(4, 0) && !w.walkable(4, 5) && w.walkable(4, 6));
            verify(!w.walkable(8, 6), "a seat is not floor");
            verify(!w.walkable(-1, 0) && !w.walkable(12, 0));
            const bench = w.plan().spots.find(s => s.kind === "bench");
            compare([bench.x, bench.y, bench.face, bench.pose, bench.worth].join(), "5,2,1,dig,7");
        }

        function test_a_moved_thing_moves_the_tiles_and_the_walks() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            a.walkTo(7, 1);
            w.advance(1);
            w.wall.tx = 6;
            w.advance(1);
            verify(w.walkable(4, 1) && !w.walkable(6, 1));
            verify(a.path.every(i => w.tiles.grid[i] === 0), "the walk was planned again");
        }

        function test_paths_go_round_what_is_solid() {
            const w = yard();
            const path = w.path(2, 2, 7, 2);
            verify(path.every(i => w.tiles.grid[i] === 0));
            compare(path.length, 13);
            compare(w.path(2, 2, 2, 2).length, 0);
            compare(w.path(7, 6, 8, 6).length, 1);
            verify(w.path(7, 6, 9, 6).every(i => i !== 6 * 12 + 8), "round a seat");
        }

        function test_one_spot_one_actor() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            a.place(1, 1);
            b.place(1, 3);
            a.keen = true;
            b.keen = true;
            w.advance(1);
            compare(a.plan, "dig");
            verify(a.goal && !b.goal, "the second has none");
            w.leave(a);
            w.advance(8);
            verify(b.goal, "it is free once the first left");
        }

        function test_an_activity_is_walked_to_posed_and_ended() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 2);
            a.keen = true;
            w.advance(1);
            verify(a.next >= 0, "walks");
            verify(a.frame <= 1, "a walking frame");
            for (let i = 0; i < 400 && !a.arrived; i++)
                w.advance(1);
            verify(a.arrived);
            compare(a.dir, 1, "faces as the spot says");
            verify(a.frame === 2 || a.frame === 3, "posed");
            w.advance(40);
            verify(!a.keen, "ended after its stay");
        }

        function test_a_stay_can_wait_for_a_seat() {
            const w = yard();
            const [a] = people(w, "a");
            const rest = createTemporaryObject(rests, root);
            a.place(2, 2);
            a.begin(rest);
            w.advance(20);
            compare(rest.rested, 0, "standing where it waits is not resting");
            compare(a.until, Infinity, "and draws no stay");
            a.place(8, 6);
            a.goal = { x: 8, y: 6, face: 0, offY: 0, pose: "", kind: "chair", seat: true };
            w.advance(10);
            verify(rest.rested > 0, "sitting is");
        }

        function test_a_path_to_or_from_off_the_tiles_is_none() {
            const w = yard();
            compare(w.path(0, 0, 12, 0), null, "not wrapped onto the next row");
            compare(w.path(0, 0, 0, 8), null, "not past the last row");
            compare(w.path(-1, 0, 2, 2), null, "nor from off the tiles");
            compare(w.path(7, 6, 8, 6).length, 1, "a seat is still the goal");
        }

        function test_a_tile_to_go_to_is_floor() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            const into = createTemporaryObject(activities, root, { name: "into", at: [4, 1] });
            a.begin(into);
            compare(a.goal, null, "not into the wall");
            const off = createTemporaryObject(activities, root, { name: "off", at: [0, 8] });
            a.begin(off);
            compare(a.goal, null, "nor off the tiles");
        }

        function test_a_seat_that_was_not_reached_is_no_rest() {
            const w = yard();
            const [a] = people(w, "a");
            const rest = createTemporaryObject(activities, root, { name: "rest", stay: 200, mustSit: true, mustArrive: false, goal: actor => ({ x: 8, y: 6, face: 0, offY: 0, pose: "", kind: "chair", seat: true }) });
            a.place(2, 2);
            createTemporaryObject(walls, w.wall.parent, { tx: 7, ty: 5, columns: 3, rows: 3 });
            a.begin(rest);
            w.advance(10);
            verify(a.stopped && (a.tx !== 8 || a.ty !== 6), "it never got there");
            compare(a.until, Infinity, "and draws no stay");
        }

        function test_a_crowd_takes_any_key() {
            const w = yard();
            const [a, b] = people(w, "constructor", "toString");
            verify(a && a.isActor && b && b.isActor);
            compare([w.crowd.count, w.actorCount], [2, 2]);
            w.crowd.sync(["toString"]);
            compare([Object.keys(w.crowd.members), w.crowd.count, w.actorCount], [["toString"], 1, 1]);
        }

        function test_a_wall_read_between_ticks_still_replans_the_walk() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            a.walkTo(7, 1);
            w.advance(1);
            const on = a.path[a.path.length - 2];
            const [x, y] = [on % 12, Math.floor(on / 12)];
            createTemporaryObject(walls, w.wall.parent, { tx: x, ty: y });
            verify(!w.walkable(x, y), "read before the tick");
            w.advance(1);
            verify(a.path.every(i => w.tiles.grid[i] === 0), "the walk was planned again");
        }

        function test_a_walk_planned_before_the_first_tick_still_replans() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            a.walkTo(7, 1);
            verify(a.path.length > 1, "planned before any tick");
            const on = a.path[a.path.length - 2];
            const [x, y] = [on % 12, Math.floor(on / 12)];
            createTemporaryObject(walls, w.wall.parent, { tx: x, ty: y });
            w.advance(1);
            verify(a.path.every(i => w.tiles.grid[i] === 0), "the walk was planned again");
        }

        function test_a_walk_with_no_way_through_goes_once_the_way_opens() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            w.advance(1);
            const gap = createTemporaryObject(walls, w.wall.parent, { tx: 4, ty: 6, rows: 2 });
            verify(a.walkTo(7, 1));
            compare(a.path.length, 0, "no way through");
            gap.solid = false;
            w.advance(1);
            verify(a.path.length > 0 || a.next >= 0, "it walks once the way opens");
        }

        function test_a_listener_let_go_faces_its_own_way() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            a.place(6, 7);
            b.place(7, 7);
            a.tell("b", "wait");
            for (let i = 0; i < 20 && b.face < 0; i++)
                w.advance(1);
            compare(b.face, 1, "it turned to the speaker");
            w.crowd.sync(["b"]);
            compare(b.face, -1);
        }

        function test_nowhere_to_go_stops_the_old_walk() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            const sit = createTemporaryObject(activities, root, { name: "sit", spot: "chair" });
            b.place(9, 6);
            b.begin(sit);
            a.place(1, 2);
            a.keen = true;
            w.advance(1);
            verify(a.next >= 0 && a.path.length > 0, "walks to the bench");
            a.begin(sit);
            compare(a.goal, null, "the chair is taken");
            compare(a.path.length, 0, "the old walk is dropped");
            compare(w.claims[2 * 12 + 5], undefined, "and the bench let go");
            const stepping = a.next;
            verify(stepping >= 0, "the step under way goes on");
            compare(w.claims[stepping], a.key, "and keeps the tile it ends on");
            a.keen = false;
            w.advance(10);
            compare(a.ty * 12 + a.tx, stepping, "and ends where it was going");
            const [c] = people(w, "a", "b", "c").slice(2);
            verify(c.walkTo(stepping % 12, Math.floor(stepping / 12)));
            verify(c.goal.y * 12 + c.goal.x !== stepping, "nobody else stops on it");
        }

        function test_standing_with_nowhere_to_go_keeps_its_tile() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            const sit = createTemporaryObject(activities, root, { name: "sit", spot: "chair" });
            b.place(9, 6);
            b.begin(sit);
            a.place(1, 2);
            a.walkTo(1, 2);
            a.begin(sit);
            compare(a.goal, null, "the chair is taken");
            compare(w.claims[2 * 12 + 1], a.key, "it keeps the tile it stands on");
        }

        function test_poses_by_frame_length() {
            const w = yard();
            compare([0, 299, 300, 399, 400].map(t => w.poses[1].frameAt(t)).join(), "4,4,5,5,4");
        }

        function test_a_talk_is_said_and_answered() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            a.place(1, 6);
            b.place(7, 7);
            a.tell(b, "rain");
            let said = false, answered = false;
            for (let i = 0; i < 500 && !answered; i++) {
                w.advance(1);
                said = said || a.bubble === "rain" && Math.abs(a.tx - b.tx) + Math.abs(a.ty - b.ty) === 1;
                answered = b.bubble === "heard rain";
            }
            verify(said && answered);
            w.advance(80);
            verify(!a.talk && b.heldBy === "" && b.bubble === "");
        }

        function test_a_line_takes_new_words() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            a.place(1, 6);
            b.place(7, 7);
            const line = a.tell(b, "…");
            a.reword(line, "rain");
            compare(a.queue[0].text, "rain", "while it waits");
            w.advance(1);
            a.reword(line, "rain at six");
            compare(a.talk.text, "rain at six", "as it walks over");
            for (let i = 0; i < 400 && !a.bubble; i++)
                w.advance(1);
            compare(a.bubble, "rain at six");
            a.reword(line, "rain\n at seven");
            compare(a.bubble, "rain at seven", "as it says it");
            a.reword("another", "no");
            compare(a.talk.text, "rain at seven");
        }

        function test_a_new_spot_on_floor_replans_no_walk() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(1, 1);
            a.walkTo(1, 6);
            w.advance(2);
            a.path = [2 * 12 + 2, 3 * 12 + 2];
            w.changed();
            w.advance(1);
            compare(a.path.join(), [2 * 12 + 2, 3 * 12 + 2].join(), "the tiles are as they were");
        }

        function test_a_speaker_who_leaves_lets_the_listener_go() {
            const w = yard();
            const [a, b] = people(w, "a", "b");
            a.place(6, 7);
            b.place(7, 7);
            a.tell("b", "wait");
            w.advance(1);
            compare(b.heldBy, "a");
            w.crowd.sync(["b"]);
            compare(b.heldBy, "");
            compare(b.hold, -1);
        }

        function test_a_crowd_releases_who_is_gone() {
            const w = yard();
            const [a] = people(w, "a", "b", "c");
            a.place(1, 1);
            a.walkTo(2, 2);
            compare(w.actorCount, 3);
            w.crowd.sync(["c"]);
            compare(w.actorCount, 1);
            compare(Object.values(w.claims).indexOf("a"), -1);
            tryCompare(w, "sheetsPending", 0);
        }

        function test_a_crowd_drops_the_queued_sheets_of_who_is_gone_at_once() {
            const w = yard();
            people(w, "a", "b");
            verify(w.sheetsPending > 0);
            w.crowd.sync([]);
            compare(w.sheetsPending, 0);
        }

        function test_a_crowd_can_be_synced_again_as_it_lets_go() {
            const w = yard();
            people(w, "a", "b", "c");
            const again = () => {
                w.actorCountChanged.disconnect(again);
                w.crowd.sync(["c"]);
            };
            w.actorCountChanged.connect(again);
            w.crowd.sync([]);
            compare([Object.keys(w.crowd.members), w.crowd.count, w.actorCount], [["c"], 1, 1]);
            verify(!w.actors.c.gone);
        }

        function test_a_shade_is_darker_below_zero_and_lighter_above() {
            const w = yard();
            compare([w.shade("#808080", -0.5), w.shade("#808080", 0.5), w.shade("#010203", 0)], ["#404040", "#c0c0c0", "#010203"]);
        }

        function test_the_same_seed_is_the_same_world() {
            const walked = () => {
                const w = yard();
                const trace = [];
                const [a] = people(w, "a");
                a.place(0, 0);
                for (let i = 0; i < 5; i++) {
                    a.walkTo(Math.floor(w.rng() * 12), Math.floor(w.rng() * 8));
                    w.advance(60);
                    trace.push(a.px, a.py, a.frame);
                }
                return trace.join();
            };
            compare(walked(), walked());
        }

        function test_nothing_repaints_as_it_moves() {
            const w = yard();
            const [a] = people(w, "a");
            a.place(0, 0);
            tryCompare(w, "sheetsPending", 0);
            wait(100);
            paints.clear();
            paints.target = w.art;
            a.walkTo(10, 7);
            w.advance(300);
            wait(100);
            compare(paints.count, 0);
            compare(w.sheetsPending, 0);
            compare(w.walking, false, "and the clock slows when it stops");
        }

        function test_zoom_in_and_out() {
            const w = yard();
            const ratio = w.devicePixelRatio;
            compare(w.pixelScale, Math.floor(Math.min(392 / 192, 292 / 128) * ratio) / ratio);
            const fit = w.pixelScale;
            w.zoomBy(2);
            verify(w.pixelScale > fit);
            w.zoomBy(0.5);
            fuzzyCompare(w.pixelScale, fit, 0.6);
        }

        function test_every_art_pixel_is_whole_device_pixels() {
            const w = yard();
            const ratio = w.devicePixelRatio;
            for (const [width, height] of [[400, 300], [517, 333], [1000, 641], [250, 900]]) {
                w.width = width;
                w.height = height;
                w.zoom = 1;
                const device = w.pixelScale * ratio;
                fuzzyCompare(device, Math.round(device), 1e-9, width + "x" + height);
                verify(w.pixelWidth * w.pixelScale <= width && w.pixelHeight * w.pixelScale <= height, "and it fits");
                verify(!w.resampled);
                w.zoomBy(1.25);
                fuzzyCompare(w.pixelScale * ratio, Math.round(w.pixelScale * ratio), 1e-9, "a zoom too");
            }
            // Fits of about a half and nine tenths of a device pixel, at any ratio.
            w.width = 100;
            w.height = w.margin + 64 / ratio;
            w.zoom = 1;
            verify(w.pixelScale * ratio < 1 && w.resampled, "smaller than a device pixel, it is shrunk smoothly");
            w.width = 1000;
            w.height = w.margin + 115 / ratio;
            w.zoom = 1;
            const fit = w.pixelScale;
            verify(fit * ratio > 0.8 && fit * ratio < 1);
            w.zoomBy(1.25);
            fuzzyCompare(w.pixelScale * ratio, 1, 1e-9, "zooming in from under a device pixel stops at one");
            w.zoomBy(1.25);
            fuzzyCompare(w.pixelScale * ratio, 2, 1e-9);
            w.zoomBy(0.8);
            fuzzyCompare(w.pixelScale * ratio, 1, 1e-9, "and out takes the same steps");
            w.zoomBy(0.8);
            fuzzyCompare(w.pixelScale, fit, 1e-9);
        }

        function test_a_top_scale_under_a_device_pixel_still_shows() {
            const w = yard();
            w.maxScale = 0.5 / w.devicePixelRatio;
            verify(w.topScale > 0 && w.pixelScale > 0, "never a zero scale");
            verify(isFinite(w.drawScale) && w.drawScale > 0);
            verify(w.pixelScale <= w.maxScale, "and never over the top scale");
            w.zoomBy(1.25);
            verify(w.pixelScale <= w.maxScale);
        }

        function test_the_stage_stays_on_device_pixels_while_scrolled() {
            const w = yard();
            w.stageName = "stage";
            w.zoom = 3;
            wait(50);
            const stage = findChild(w, "stage");
            const ratio = w.devicePixelRatio;
            for (const at of [0, 10.3, 17.77, 0.4]) {
                w.contentX = at;
                w.contentY = at / 2;
                const p = stage.mapToItem(w, 0, 0);
                fuzzyCompare(p.x * ratio, Math.round(p.x * ratio), 1e-6, "x at " + at);
                fuzzyCompare(p.y * ratio, Math.round(p.y * ratio), 1e-6, "y at " + at);
            }
        }

        function test_keys_reach_and_reveal_a_touchable() {
            const w = yard();
            w.zoom = 3;
            wait(50);
            w.button.forceActiveFocus();
            verify(w.contentX > 0 && w.contentY > 0, "scrolled to it");
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Space);
            compare(w.wakes, 2);
        }

        // A MouseArea's own `enabled` stops only the mouse; a Touchable's
        // stops Tab, keys and screen readers too.
        function test_a_disabled_touchable_is_out_of_reach() {
            const w = yard();
            w.button.forceActiveFocus();
            w.button.enabled = false;
            verify(!w.button.activeFocus, "it lets go of the focus it had");
            w.forceActiveFocus();
            for (let i = 0; i < 3; i++)
                keyClick(Qt.Key_Tab);
            verify(!w.button.activeFocus, "Tab passes it by");
            w.button.forceActiveFocus();
            keyClick(Qt.Key_Return);
            keyClick(Qt.Key_Space);
            w.button.Accessible.pressAction();
            compare(w.wakes, 0);
            w.button.enabled = true;
            w.forceActiveFocus();
            keyClick(Qt.Key_Tab);
            verify(w.button.activeFocus, "enabled again, Tab reaches it");
        }

        function test_disabling_a_touchable_keeps_its_focus_binding() {
            const w = yard();
            const t = createTemporaryObject(touchables, w.button.parent);
            t.focusIt = true;
            verify(t.activeFocus, "the binding gave it focus");
            t.enabled = false;
            verify(!t.activeFocus, "disabled, it lets go");
            t.enabled = true;
            t.focusIt = false;
            t.focusIt = true;
            verify(t.activeFocus, "the binding still gives it focus");
        }
    }
}
