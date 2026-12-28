// The ring a vital sends out past its threshold (components/vital.luau):
// it leaves the vital's own ring, expands and fades, once a period.
//
// The numbers:
//   0      the radius it leaves from, to the middle of the stroke
//   1      how far it goes
//   2      the stroke's thickness
//   3      the period, seconds
//   4      how long it takes to fade, seconds
//   5      its opacity as it leaves
//   8…11   its colour, straight alpha

fn eased(t: f32) -> f32 {
    let left = 1.0 - clamp(t, 0.0, 1.0);
    return 1.0 - left * left;
}

fn shade(p: vec2<f32>) -> vec4<f32> {
    let period = max(value(3), 0.001);
    let t = shader.time - floor(shader.time / period) * period;
    let alpha = value(11) * value(5) * (1.0 - eased(t / max(value(4), 0.001)));
    let radius = value(0) + value(1) * eased(t / period);
    let aa = 0.5 / shader.scale;
    let d = abs(length(p - shader.size * 0.5) - radius) - value(2) * 0.5;
    let a = alpha * (1.0 - smoothstep(-aa, aa, d));
    return vec4<f32>(value(8), value(9), value(10), 1.0) * a;
}
