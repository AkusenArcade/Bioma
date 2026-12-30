--!strict
-- The single named timing set (core/Timing.qml). No duration is written
-- anywhere else: a transition names an entry, and an entry's duration comes
-- from `timing.*` in the configuration, multiplied by `timing.speed`.
--
-- Opening is slower than closing on purpose. Reach the opening figure by
-- tightening the cascade, never by shortening an individual growth.
local g = require("@genoma")
local config = require("core/config")
local performance = require("core/performance")

local M = {}

-- In the form Genoma takes: the two control points of a cubic Bézier.
-- Small capsules may overshoot; large panels may not; closing never does.
M.curves = {
    -- The loader's own, and nothing else's: symmetric, it reads as breathing.
    sweep = { 0.45, 0, 0.55, 1 },
    open = { 0.2, 0.9, 0.3, 1.15 },
    open_flat = { 0.2, 0.9, 0.3, 1.0 },
    close = { 0.5, 0.0, 0.9, 0.5 },
    -- Qt's Easing.InOutQuad, for the theme and the wallpaper's crossfade.
    in_out_quad = { 0.455, 0.03, 0.515, 0.955 },
    -- Qt's Easing.OutQuad.
    out_quad = { 0.25, 0.46, 0.45, 0.94 },
    -- 1 - (1 - t)^3: the greeter's welcome easing out.
    out_cubic = { 0.33, 1, 0.68, 1 },
    -- A line drawing itself: slow to leave, slow to arrive (Genoma's
    -- showcase draws its mark on the same).
    draw = { 0.65, 0, 0.35, 1 },
}

-- The most frames a second asked for by what moves of itself (an orbit, a
-- beat, a wave, an organism, the sound): the same to the eye as the screen's
-- own rate, at a third of the cost on a fast one. What the hand moves, and
-- every transition, has the screen's whole rate (Akusen, 2026-12-16).
M.ambient_fps = 60
-- The slow ones among them, small and always on screen: the contracted
-- vitals' wave and orbit.
M.calm_fps = 30

-- The ring a vital sends out past its threshold: how often, and how long
-- one takes to fade, in seconds. Never scaled, never instant.
M.alarm = { period = 0.9, fade = 0.405 }

-- Seconds, after the speed setting: what timers and the cascade read.
-- Updated, with the set, whenever the configuration moves.
M.seconds = {} :: { [string]: number }

-- A shape's movements (scaled, and instant in performance mode, which comes
-- with the services), and the dwells (scaled), and the waits that are not
-- animations (never scaled: the disk does not answer slower because the
-- shell was asked to move slower).
local moved = {
    open = 250, close = 150, grow = 100, transition = 180, reflow = 220, theme = 250,
    content_fade = 120, wallpaper = 600, welcome_open = 450, welcome_stagger = 100, welcome_fade = 1000,
    -- Between one cluster of the organic launcher leaving the field and the
    -- next, the most relevant first.
    cluster_stagger = 70,
    -- The shell arriving (structure/arrival.luau): one cell after the next.
    arrival_stagger = 70,
    -- Focus mode (core/focus_mode.luau): the membranes folding over their
    -- edge and the organisms receding, and how long that takes before the
    -- cells on the folded membranes go quiet.
    fold = 420,
    -- The game session's ring kinking at a stutter (cells/game.luau): out,
    -- then back, each this long.
    jolt = 120,
}
local scaled = { stagger = 16, debounce = 180, auto_hide = 500, notification = 5000, loader = 1200, welcome = 900 }
local fixed = {
    locate = 120, pair = 2000, search = 150, pulse = 120, settle = 3000, overview_settle = 800,
    blur_settle = 400, osd = 1500, hush = 1000, fling = 80,
    -- The wallpaper's mycelium (components/mycelium.luau): the idle level
    -- is stepped every two seconds and each step eased over the next, so it
    -- quickens smoothly; at the first input it falls to the least.
    mycelium_ramp = 2000, mycelium_wake = 600,
    -- A particle's travel along a thread: its rate is the value, this only
    -- how long one takes to cross.
    flow = 600,
    -- How long the pointer rests on a button with no words before its name
    -- comes (components/hint.luau): long enough not to flicker past.
    hint = 600,
    -- How long a code made up for a keyboard stays shown when nothing says
    -- its pairing ended (services/bluetooth.luau): a device that asked on
    -- its own is not one Bioma watches.
    pairing_code = 60000,
    -- How long a press is held still before it is a long one (Genoma reads
    -- the timing of this name): a finger's way to what the other buttons do.
    long_press = 500,
    -- How long after its wallpaper is drawn the arriving shell begins: a
    -- moment, or on Stroma until the wallpaper has faded in from black and
    -- the shell's surfaces are mostly let through (its crate::arrival:
    -- 1.4 s, the rest from 70% of it over 0.6 s). And how long it waits for
    -- a wallpaper that does not come (Stroma's own wait).
    arrival_wait = 300, arrival_wait_stroma = 1400, arrival_give_up = 3000,
    -- How long a transfer to or from a device nearby stays in its cell once
    -- it ended (cells/nearby.luau), closed: long enough to read DONE.
    nearby_dwell = 8000,
    -- The screens' colour on its way to the night light's or back
    -- (services/night_light.luau): slow enough to be a change of light.
    night = 1500,
}

-- When the greeter's welcome begins to darken, from the moment the
-- password was taken: the name under the mark has opened and been read.
local function welcome_dark_at(s: { [string]: number }): number
    return s.open + s.welcome_stagger * 3 + s.welcome + s.welcome_open * 2
end
function M.welcome_dark_at(): number return welcome_dark_at(M.seconds) end

g.effect(function()
    local speed = config.get("timing.speed", 1.0)
    -- Performance mode's transitions lever: what moves is over in a
    -- millisecond, and nothing is staggered (Timing.qml).
    local instant = performance.instant()
    for name, ms in moved do
        M.seconds[name] = if instant then 0.001 else config.get("timing." .. name, ms) * speed / 1000
    end
    for name, ms in scaled do M.seconds[name] = config.get("timing." .. name, ms) * speed / 1000 end
    if instant then M.seconds.stagger = 0 end
    for name, ms in fixed do M.seconds[name] = config.get("timing." .. name, ms) / 1000 end
    local s, c = M.seconds, M.curves
    g.timing {
        open = { duration = s.open, curve = c.open },
        open_flat = { duration = s.open, curve = c.open_flat },
        close = { duration = s.close, curve = c.close },
        -- A shared transition (Genoma's `morph`): a chip opening into the
        -- form it stands for, over the opening time; back again, the same.
        morph = { duration = s.open, curve = c.open_flat },
        -- Stroma's windows, told over stroma-scene-v1 (Genoma sends these
        -- three names): a window grows from the pointer as a cell opens,
        -- flat since a large form does not overshoot, and goes back into it
        -- as a cell closes. Windows making room and the view going along
        -- the columns move on a critically damped spring (Umbriel's,
        -- stiffness 800): no jolt as they start, and a second key press
        -- carries the motion on instead of starting it again (Akusen,
        -- 2026-12-01: the curve was "un pelo troppo nervosa").
        window_open = { duration = s.open, curve = c.open_flat },
        window_close = { duration = s.close, curve = c.close },
        -- The speed setting stretches its time as it does a duration's.
        window_move = if instant then { duration = 0.001 } else (function()
            local k = config.get("timing.window_move_stiffness", 800)
            return { spring = { stiffness = k / (speed * speed), damping = 2 * math.sqrt(k) / speed } }
        end)(),
        long_press = { duration = s.long_press },
        -- Springs, for what is tied to something by a thread and is seen to
        -- pull on it: the organic launcher's clusters arrive on `tether`
        -- and overshoot, and their threads' middles follow on `sway`, looser
        -- and later, so a thread whips and settles behind what it holds.
        -- Springs have no duration; performance mode makes them instant.
        tether = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.tether_stiffness", 210), damping = config.get("timing.tether_damping", 15) } },
        sway = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.sway_stiffness", 90), damping = config.get("timing.sway_damping", 7) } },
        -- The organic motion's other springs (M.motion): `hop` for a small
        -- pill or knob answering a gesture, quick and a little past;
        -- `land` for a capsule arriving where it belongs; `settle` for a
        -- cell making room in its tissue, barely past at all.
        hop = if instant then { duration = 0.001 } else { spring = { stiffness = 420, damping = 22 } },
        land = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 } },
        settle = if instant then { duration = 0.001 } else { spring = { stiffness = 320, damping = 30 } },
        -- Focus mode (core/focus_mode.luau). Going, a membrane folds over
        -- its own edge and the organisms recede into the screen, closing's
        -- curve, never past; coming back, the membranes unfold on a spring
        -- that carries them a little past flat before they settle (Genoma's
        -- unfold, M4), and the organisms come forward on a gentler one.
        fold = { duration = s.fold, curve = c.close },
        unfold = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.unfold_stiffness", 170), damping = config.get("timing.unfold_damping", 16) } },
        emerge = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.emerge_stiffness", 150), damping = config.get("timing.emerge_damping", 24) } },
        -- Stroma's windows going out of focus behind an open cell and back
        -- (structure/soften.luau; Genoma tells it this name): the organisms'
        -- blur's spring, so both come and go together.
        soften = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.emerge_stiffness", 150), damping = config.get("timing.emerge_damping", 24) } },
        -- The organisms stepping back behind an open cell and forward again
        -- (structure/organisms.luau): softer than unfold, slowing as it
        -- arrives and carried a little past before it settles.
        recede = if instant then { duration = 0.001 } else { spring = {
            stiffness = config.get("timing.recede_stiffness", 220), damping = config.get("timing.recede_damping", 18) } },
        -- An auto-hiding membrane sliding out of the edge or back into it,
        -- and its halo fading with it (Membrane.qml, Timing.open InOutQuad).
        reveal = { duration = s.open, curve = c.in_out_quad },
        -- A cell summoned into the middle of the screen leaving, once its
        -- content has gone: it shrinks about its centre over the opening
        -- time, and fades only in the second half, ending with the shrink,
        -- so the shrink is seen. The opening curve run backwards put nearly
        -- all of the shrink where the fade had already hidden it (Akusen,
        -- 2026-11-02: "only a fade").
        depart = { duration = s.open, delay = s.content_fade / 2, curve = c.in_out_quad },
        -- The setup's welcome: each line a stagger after the one before, let
        -- in from just above at the welcome's own pace (SetupWelcome.qml).
        welcome_1 = { duration = s.welcome_open, curve = c.out_cubic },
        welcome_2 = { duration = s.welcome_open, delay = s.welcome_stagger, curve = c.out_cubic },
        welcome_3 = { duration = s.welcome_open, delay = s.welcome_stagger * 2, curve = c.out_cubic },
        welcome_4 = { duration = s.welcome_open, delay = s.welcome_stagger * 3, curve = c.out_cubic },
        welcome_5 = { duration = s.welcome_open, delay = s.welcome_stagger * 4, curve = c.out_cubic },
        -- The threshold (components/gate.luau, from Gate.qml): the picture
        -- blurs and veils over the wallpaper's own crossfade; the
        -- composition follows once it has begun, an element every three
        -- staggers, each easing out over the opening time.
        gate_dissolve = { duration = s.wallpaper, curve = c.in_out_quad },
        gate_1 = { duration = s.open, delay = s.open, curve = c.out_cubic },
        gate_2 = { duration = s.open, delay = s.open + s.stagger * 3, curve = c.out_cubic },
        gate_3 = { duration = s.open, delay = s.open + s.stagger * 6, curve = c.out_cubic },
        gate_4 = { duration = s.open, delay = s.open + s.stagger * 9, curve = c.out_cubic },
        gate_5 = { duration = s.open, delay = s.open + s.stagger * 12, curve = c.out_cubic },
        -- What is inside the field, once its shape is nearly at size.
        gate_inside = { duration = s.open * 0.3, delay = s.open + s.stagger * 12 + s.open * 0.7 },
        -- The lock's leaving: the composition goes quickly, then the picture
        -- clears back to the desktop.
        gate_close = { duration = s.close },
        gate_clear = { duration = s.open, delay = s.close, curve = c.in_out_quad },
        -- The greeter's: what is not the person steps back and the person
        -- rises; in the middle of the screen Bioma's mark draws itself, the
        -- capsule, then the thread out to its nodes, and the name opens
        -- under it a line at a time; it stays to be read, and the screen
        -- darkens, slower than the picture came.
        gate_leave = { duration = s.open },
        greet_lift = { duration = s.welcome_open * 2, delay = s.open * 0.6, curve = c.out_cubic },
        greet_1 = { duration = s.welcome_open, delay = s.open + s.welcome_stagger, curve = c.out_cubic },
        greet_draw = { duration = s.welcome, delay = s.open + s.welcome_stagger * 2, curve = c.draw },
        greet_thread = { duration = s.welcome_open, delay = s.open + s.welcome_stagger * 2 + s.welcome * 0.55, curve = c.draw },
        greet_node = { duration = s.welcome_stagger * 2,
            delay = s.open + s.welcome_stagger * 2 + s.welcome * 0.55 + s.welcome_open * 0.8, curve = c.open },
        greet_3 = { duration = s.welcome_open, delay = s.open + s.welcome_stagger * 2 + s.welcome, curve = c.out_cubic },
        greet_4 = { duration = s.welcome_open, delay = s.open + s.welcome_stagger * 3 + s.welcome, curve = c.out_cubic },
        gate_dark = { duration = s.welcome_fade, delay = welcome_dark_at(s), curve = c.in_out_quad },
        depart_fade = { duration = s.open / 2, delay = s.content_fade / 2 + s.open / 2, curve = c.in_out_quad },
        grow = { duration = s.grow, curve = c.open_flat },
        transition = { duration = s.transition, curve = c.open_flat },
        reflow = { duration = s.reflow, curve = c.open_flat },
        theme = { duration = s.theme, curve = c.in_out_quad },
        -- The theme cell's chips, replacing each other a stagger apart.
        chip_1 = { duration = s.theme, curve = c.in_out_quad },
        chip_2 = { duration = s.theme, delay = s.stagger, curve = c.in_out_quad },
        chip_3 = { duration = s.theme, delay = s.stagger * 2, curve = c.in_out_quad },
        chip_4 = { duration = s.theme, delay = s.stagger * 3, curve = c.in_out_quad },
        chip_5 = { duration = s.theme, delay = s.stagger * 4, curve = c.in_out_quad },
        chip_6 = { duration = s.theme, delay = s.stagger * 5, curve = c.in_out_quad },
        chip_7 = { duration = s.theme, delay = s.stagger * 6, curve = c.in_out_quad },
        -- A cell's appearing and leaving (Cell.qml's opacity Behavior), and a
        -- colour lifting under the pointer (its ColorAnimations, linear).
        fade = { duration = s.reflow, curve = c.in_out_quad },
        colour = { duration = s.transition },
        -- The organisms following the pointer over the desktop (Appearance
        -- → DEPTH): retargeted at every move, so it trails the hand a
        -- little and stops when it stops.
        parallax = { duration = s.reflow, curve = c.out_quad },
        mycelium_ramp = { duration = s.mycelium_ramp },
        mycelium_wake = { duration = s.mycelium_wake, curve = c.out_quad },
        content_fade = { duration = s.content_fade },
        -- The audio band's bars following the sound (Band.qml's Behavior).
        band = { duration = s.content_fade, curve = c.out_quad },
        -- A panel budding out of its cell takes what Cell.qml's thread and
        -- panel took together, the thread's two staggers and the growth; its
        -- content enters once the shape is at size, and leaves first.
        bud = { duration = s.grow + s.stagger * 2, curve = c.open_flat },
        content_enter = { duration = s.content_fade, delay = s.grow + s.stagger * 2 },
        -- The quick actions' icons, once their capsules have reached the
        -- circle (ActionsCell: in when the spread is done).
        ring_content = { duration = s.content_fade, delay = s.open },
        -- An organism's content, once its panel has grown in place.
        organism_content = { duration = s.content_fade, delay = s.open },
        -- What follows a simulation's thirty steps a second
        -- (components/stepper.luau): one step, linear.
        step = { duration = 1 / 30 },
        -- The alarms (Vital.qml), the one thing that repeats at a fixed rate:
        -- an alarm has no value to encode beyond the fact that it is one.
        -- Never scaled, never instant (the ring's own are M.alarm).
        full_pulse = { duration = 0.45, curve = c.in_out_quad },
        jolt = { duration = s.jolt, curve = c.out_quad },
        -- A mark stepping once (WorkspaceBars), small, so it may overshoot.
        shift = { duration = s.transition, curve = c.open },
        -- Shapes budding out of a panel once it has grown, a stagger apart
        -- (the vitals' pods, VitalsExpansion's cascade).
        pod_1 = { duration = s.grow, delay = s.grow + s.stagger * 2, curve = c.open_flat },
        pod_2 = { duration = s.grow, delay = s.grow + s.stagger * 3, curve = c.open_flat },
        pod_3 = { duration = s.grow, delay = s.grow + s.stagger * 4, curve = c.open_flat },
        pod_4 = { duration = s.grow, delay = s.grow + s.stagger * 5, curve = c.open_flat },
        -- The pods' travel out of the panel on the organic motion: `land`,
        -- at each pod's own turn (M.motion).
        pod_land_1 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 2 },
        pod_land_2 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 3 },
        pod_land_3 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 4 },
        pod_land_4 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 5 },
        -- The thread that stays once a bud has parted: drawn out as the neck
        -- thins, and taken back first, before the shape it ties.
        thread = { duration = s.grow, delay = s.grow, curve = c.open_flat },
        -- Closing, the content goes first and the shape only once it has
        -- gone (STYLE_GUIDE §6; Akusen, 2026-10-29, as a rule for every
        -- shape that holds something): the content leaves in half its
        -- entering time, so the whole still closes quickly.
        content_leave = { duration = s.content_fade / 2 },
        -- A cell's content back at rest once its header has left.
        content_return = { duration = s.content_fade, delay = s.content_fade / 2 },
        retract = { duration = s.close, delay = s.content_fade / 2, curve = c.close },
        thread_close = { duration = s.stagger * 2, delay = s.content_fade / 2, curve = c.close },
        -- And the shapes go in the order opposite to the one they came in
        -- (Akusen, 2026-10-29): the last pod's thread, then that pod, a
        -- stagger before the one that came before it, and the panel that
        -- came first goes last, with the cell's thread.
        pod_thread_close_4 = { duration = s.stagger * 2, delay = s.content_fade / 2, curve = c.close },
        pod_thread_close_3 = { duration = s.stagger * 2, delay = s.content_fade / 2 + s.stagger, curve = c.close },
        pod_thread_close_2 = { duration = s.stagger * 2, delay = s.content_fade / 2 + s.stagger * 2, curve = c.close },
        pod_thread_close_1 = { duration = s.stagger * 2, delay = s.content_fade / 2 + s.stagger * 3, curve = c.close },
        pod_retract_4 = { duration = s.grow, delay = s.content_fade / 2 + s.stagger * 2, curve = c.close },
        pod_retract_3 = { duration = s.grow, delay = s.content_fade / 2 + s.stagger * 3, curve = c.close },
        pod_retract_2 = { duration = s.grow, delay = s.content_fade / 2 + s.stagger * 4, curve = c.close },
        pod_retract_1 = { duration = s.grow, delay = s.content_fade / 2 + s.stagger * 5, curve = c.close },
        retract_last = { duration = s.close, delay = s.content_fade / 2 + s.stagger * 6, curve = c.close },
        thread_close_last = { duration = s.stagger * 2, delay = s.content_fade / 2 + s.stagger * 6, curve = c.close },
        pod_thread_1 = { duration = s.grow, delay = s.grow * 2 + s.stagger * 2, curve = c.open_flat },
        pod_thread_2 = { duration = s.grow, delay = s.grow * 2 + s.stagger * 3, curve = c.open_flat },
        pod_thread_3 = { duration = s.grow, delay = s.grow * 2 + s.stagger * 4, curve = c.open_flat },
        pod_thread_4 = { duration = s.grow, delay = s.grow * 2 + s.stagger * 5, curve = c.open_flat },
        -- And each pod's content once that pod is at size.
        pod_content_1 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 2 },
        pod_content_2 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 3 },
        pod_content_3 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 4 },
        pod_content_4 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 5 },
        -- A column of capsules beside a panel, a stagger apart (settings'
        -- categories, SettingsExpansion's cascade): in after the panel has
        -- budded, and back first, the last one first.
        cascade_1 = { duration = s.grow, delay = s.grow + s.stagger * 2, curve = c.open_flat },
        cascade_2 = { duration = s.grow, delay = s.grow + s.stagger * 3, curve = c.open_flat },
        cascade_3 = { duration = s.grow, delay = s.grow + s.stagger * 4, curve = c.open_flat },
        cascade_4 = { duration = s.grow, delay = s.grow + s.stagger * 5, curve = c.open_flat },
        cascade_5 = { duration = s.grow, delay = s.grow + s.stagger * 6, curve = c.open_flat },
        cascade_6 = { duration = s.grow, delay = s.grow + s.stagger * 7, curve = c.open_flat },
        cascade_7 = { duration = s.grow, delay = s.grow + s.stagger * 8, curve = c.open_flat },
        cascade_8 = { duration = s.grow, delay = s.grow + s.stagger * 9, curve = c.open_flat },
        cascade_9 = { duration = s.grow, delay = s.grow + s.stagger * 10, curve = c.open_flat },
        cascade_10 = { duration = s.grow, delay = s.grow + s.stagger * 11, curve = c.open_flat },
        cascade_11 = { duration = s.grow, delay = s.grow + s.stagger * 12, curve = c.open_flat },
        cascade_12 = { duration = s.grow, delay = s.grow + s.stagger * 13, curve = c.open_flat },
        -- The categories' travel out of the panel on the organic motion:
        -- `land`, at each capsule's own turn (M.motion).
        cascade_land_1 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 2 },
        cascade_land_2 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 3 },
        cascade_land_3 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 4 },
        cascade_land_4 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 5 },
        cascade_land_5 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 6 },
        cascade_land_6 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 7 },
        cascade_land_7 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 8 },
        cascade_land_8 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 9 },
        cascade_land_9 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 10 },
        cascade_land_10 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 11 },
        cascade_land_11 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 12 },
        cascade_land_12 = if instant then { duration = 0.001 } else { spring = { stiffness = 260, damping = 17 }, delay = s.grow + s.stagger * 13 },
        cascade_close = { duration = s.close, delay = s.content_fade / 2, curve = c.close },
        -- And each category's glyph and words once that capsule is at size
        -- (SettingsExpansion's contentReady), never in the air before it.
        cascade_content_1 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 2 },
        cascade_content_2 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 3 },
        cascade_content_3 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 4 },
        cascade_content_4 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 5 },
        cascade_content_5 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 6 },
        cascade_content_6 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 7 },
        cascade_content_7 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 8 },
        cascade_content_8 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 9 },
        cascade_content_9 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 10 },
        cascade_content_10 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 11 },
        cascade_content_11 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 12 },
        cascade_content_12 = { duration = s.content_fade, delay = s.grow * 2 + s.stagger * 13 },
        -- An open cell's header, two staggers after the content has gone.
        header = { duration = s.content_fade, delay = s.stagger * 2 },
        wallpaper = { duration = s.wallpaper, curve = c.in_out_quad },
        loader = { duration = s.loader, curve = c.sweep },
        welcome_open = { duration = s.welcome_open, curve = c.open_flat },
        welcome_fade = { duration = s.welcome_fade, curve = c.in_out_quad },
        instant = { duration = 0 },
    }
end)

-- How long a shape with content takes to be gone once it starts closing;
-- `last` for a panel that waits for the shapes that budded out of it.
-- The organic motion (Settings → Appearance → MOTION; organic unless set
-- to classic): what travels arrives on a spring and goes a little past,
-- threads sway behind what they hold. Only movements, never a closing,
-- never a panel's size, never an indicator whose motion is a value
-- (STYLE_GUIDE §6). `motion(spring, classic)` names the timing a
-- transition takes: the spring, or what that movement took before.
-- Reduced motion (performance mode) makes every spring instant anyway.
function M.organic(): boolean
    return config.get("appearance.motion", "organic") ~= "classic"
end
function M.motion(spring: string, classic: string): string
    return if M.organic() then spring else classic
end

function M.retracted(last: boolean?): number
    local s = M.seconds
    return s.content_fade / 2 + (if last then s.stagger * 6 else 0) + s.close
end

-- When a cell told to close is as it is at rest: the panel in, the pill
-- back to its width, its neighbours beside it. Before, a picture of the
-- screen has it still wide and empty (measured 2026-12-26: 0.4 s to 0.5 s).
function M.closed(): number
    return M.retracted() + M.seconds.open + M.seconds.content_fade / 2
end

-- When the thread of the i-th shape budding out of a panel is drawn whole:
-- its pod_thread_i entry's delay and duration. What travels along a thread
-- starts then, on a connection that is there.
function M.thread_done(i: number): number
    local s = M.seconds
    return s.grow * 2 + s.stagger * (1 + math.clamp(i, 1, 4)) + s.grow
end

-- A staggered entrance as a fraction per shape: `cascade` runs 0 to 1 over
-- the whole opening, each shape starts one stagger after the one before,
-- and each grows over `grow`. The span holds every phase, so it depends on
-- how many shapes there are.
function M.stage(cascade: number, index: number, count: number): number
    local grow, stagger = M.seconds.grow, M.seconds.stagger
    local span = grow + stagger * math.max(0, count - 1)
    local started = cascade * span - index * stagger
    return math.clamp(started / math.max(grow, 1e-6), 0, 1)
end

-- A shadow's opacity for a shape at `growth`: it leaves before the shape and
-- arrives after it (Akusen, 2026-09-27).
function M.shadow_for(growth: number): number
    return math.clamp((growth - 0.5) * 2, 0, 1)
end

return M
