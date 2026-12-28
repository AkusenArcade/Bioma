// One leaf of the wallpaper's (components/leaves.luau), in a box of its own
// with the leaf's middle at the box's.
//
// The numbers:
//   0        its angle: where its point looks, radians
//   1        its turn about its own length, radians: flat to the eye at 0,
//            edge on at a quarter, its back at a half
//   2        its length, logical units
//   3        how soft its edge is, logical units: near leaves are out of focus
//   4…7      the colour of its face
//   8…11     the colour of its back
//   12       how far its length is bowed, a fraction of it
//   13, 14   its blur: the way it makes while the eye holds it, logical units

// What is seen of it `d` from its middle, its colour already times its cover.
fn leaf(d: vec2<f32>, soft: f32) -> vec4<f32> {
    let long = value(2);
    let c = cos(value(0));
    let s = sin(value(0));
    let along = dot(d, vec2<f32>(c, s));
    // From the foot of the blade (0) to its point (1); the stem is before it.
    let u = along / long + 0.44;
    // The midrib is bowed, more to the eye the more the leaf is edge on.
    let bow = value(12) * long * (4.0 * u * (1.0 - u) - 0.5) * (0.45 + 0.55 * abs(sin(value(1))));
    let across = dot(d, vec2<f32>(-s, c)) - bow;

    let turn = cos(value(1));
    // Never thinner than a sheet seen by its edge.
    let open = max(abs(turn), 0.1);
    let v = clamp(u, 0.0, 1.0);
    // Widest a third of the way, drawn to a point.
    let half_ = 0.74 * long * pow(v, 0.62) * (1.0 - v) * open;
    let inside = step(0.0, u) * step(u, 1.0);
    let blade = clamp((half_ - abs(across)) / soft + 0.5, 0.0, 1.0) * min(1.0, 2.0 * half_ / soft) * inside;

    // The stem, thinner than the rib it goes on as.
    let stem_half = 0.014 * long;
    let stem = clamp((stem_half - abs(across)) / soft + 0.5, 0.0, 1.0)
        * smoothstep(-0.2, -0.17, u) * (1.0 - step(0.03, u)) * min(1.0, 2.0 * stem_half / soft);

    let back = turn < 0.0;
    let face = vec4<f32>(value(4), value(5), value(6), value(7));
    let under = vec4<f32>(value(8), value(9), value(10), value(11));
    var tint = select(face, under, back);

    // The two halves meet the light differently, and more so as it turns.
    let side = select(-1.0, 1.0, across > 0.0);
    let lit = 0.86 + 0.14 * side * sin(value(1) + 0.9);
    // The rib and its veins, let through a little.
    let rib = 1.0 - smoothstep(0.008 * long, 0.008 * long + soft, abs(across));
    let run = u * 9.0 - abs(across) / max(open, 0.2) / long * 11.0;
    let near = abs(fract(run) - 0.5) * long / 9.0;
    let vein = (1.0 - smoothstep(0.0, 0.012 * long + soft, near)) * smoothstep(20.0, 34.0, long) * open;
    let a = max(blade * (1.0 - 0.38 * rib - 0.16 * vein), stem * 0.8) * tint.a;
    let rgb = min(tint.rgb * lit, vec3<f32>(1.0));
    return vec4<f32>(rgb * a, a);
}

fn shade(p: vec2<f32>) -> vec4<f32> {
    if (value(2) < 0.5) { return vec4<f32>(0.0); }
    let px = max(fwidth(p.x), 1e-4);
    let soft = max(value(3), px);
    let d = p - shader.size * 0.5;
    let way = vec2<f32>(value(13), value(14));
    // The mean of it at places along its way, no further apart than its edge
    // hides; lying still, the one it is at.
    let n = i32(clamp(ceil(length(way) / (1.5 * soft)), 1.0, 16.0));
    var seen = vec4<f32>(0.0);
    for (var i = 0; i < n; i++) {
        seen += leaf(d - way * ((f32(i) + 0.5) / f32(n) - 0.5), soft);
    }
    return seen / f32(n);
}
