// The cilia organism's grass and leaves, as organisms/cilia.luau places them.
//
// The numbers:
//   0        unit    a logical unit at the organism's density
//   4…7      blade   the colour of the grass
//   8…11     tip     what a blade is lit with at its end
//   12…15    leaf    the leaves' colour
//   16…      58 blades, from the back: foot x, how far its tip is pushed,
//            how tall it stands, 100 × its row + its width at the foot
//   248…     20 leaves: where it hangs from (x, y), its angle, its length

const BLADES: i32 = 58;
const LEAVES: i32 = 20;

fn colour_at(at: i32) -> vec4<f32> {
    return vec4<f32>(value(at), value(at + 1), value(at + 2), value(at + 3));
}

fn over(top: vec4<f32>, under: vec4<f32>) -> vec4<f32> {
    return top + under * (1.0 - top.a);
}

fn shade(p: vec2<f32>) -> vec4<f32> {
    let unit = value(0);
    // A pixel, in the units everything is measured in.
    let px = max(fwidth(p.x), 1e-4);
    let up = shader.size.y - p.y;
    let grass = colour_at(4).rgb;
    let tip = colour_at(8).rgb;
    var out_ = vec4<f32>(0.0);

    for (var i = 0; i < BLADES; i++) {
        let b = colour_at(16 + i * 4);
        let row = floor(b.w / 100.0);
        let wide = b.w - row * 100.0;
        // How far up the blade this pixel is; its middle there is a parabola.
        let t = up / max(b.z, 1.0);
        if (t > 1.02) { continue; }
        let u = clamp(t, 0.0, 1.0);
        let slope = 2.0 * b.y * u / max(b.z, 1.0);
        let off = abs(p.x - b.x - b.y * u * u) / sqrt(1.0 + slope * slope);
        let half_ = 0.5 * wide * pow(1.0 - u, 0.6);
        if (off > half_ + px) { continue; }
        // Thinner than a pixel at its tip, it fades rather than breaks.
        let cover = clamp((half_ - off) / px + 0.5, 0.0, 1.0) * min(1.0, 2.0 * half_ / px);
        let strength = array<f32, 3>(0.3, 0.55, 0.92)[i32(row)];
        // Out of the dark at its foot, lit towards its end.
        let a = cover * strength * mix(0.3, 1.0, smoothstep(0.0, 0.75, u));
        out_ = over(vec4<f32>(mix(grass, tip, u * u) * a, a), out_);
    }

    let leaf = colour_at(12).rgb;
    for (var i = 0; i < LEAVES; i++) {
        let l = colour_at(16 + (BLADES + i) * 4);
        if (l.w < 0.5) { continue; }
        let d = p - l.xy;
        if (dot(d, d) > (l.w + px) * (l.w + px)) { continue; }
        let along = dot(d, vec2<f32>(cos(l.z), sin(l.z)));
        let across = dot(d, vec2<f32>(-sin(l.z), cos(l.z)));
        let u = along / l.w;
        if (u < 0.0 || u > 1.0) { continue; }
        // Widest a third of the way, drawn to a point.
        let half_ = 0.62 * l.w * pow(u, 0.6) * (1.0 - u);
        let cover = clamp((half_ - abs(across)) / px + 0.5, 0.0, 1.0);
        let vein = smoothstep(0.35 * unit, 0.35 * unit + px, abs(across));
        let a = cover * mix(0.55, 0.92, vein);
        out_ = over(vec4<f32>(leaf * a, a), out_);
    }
    return out_;
}
