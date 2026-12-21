// Colour cycling on the wallpaper (components/cycling.luau), as Mark
// Ferrari's pictures cycle: the picture holds still and its colours move.
// A pass over the wallpaper: each pixel of the picture under it is taken
// into Oklab, found between its two nearest colours of the picture's own
// palette (a soft index: a hard one rings where one colour meets the next),
// and given the difference between what those colours have cycled to and
// what they are, times `amount`. The photograph keeps its detail; only its
// colours move.
//
// The palette's colours are laid in short ranges of near lightness and one
// hue, each a circle (up one way, down the other, so its wrap is as smooth
// as each step); every range turns at its own rate and way, blended between
// whole steps so a slow cycle is smooth. The clock's rate is the idle
// time, read by the layer, as `amount` is.
//
// The numbers:
//   0     how many colours (K)
//   1     amount: 0 the picture as it is, 1 the colours wholly cycled (the
//         layer keeps it 1 and lays the pass over the picture at an
//         opacity instead: its other numbers are indices, never eased)
//   4 + 8i, for each colour i: its Oklab L, a, b; where its range starts in
//         the order below; its range's length (1: it does not cycle); its
//         place in its range; its range's rate, places a second at clock
//         rate 1, signed
//   4 + 8K + j: the order, the ranges one after another, by colour index

const ORDER_AT: i32 = 4;

fn colours() -> i32 {
    return i32(value(0));
}

fn colour(i: i32) -> vec3<f32> {
    let at = ORDER_AT + i * 8;
    return vec3<f32>(value(at), value(at + 1), value(at + 2));
}

fn ordered(j: i32) -> i32 {
    return i32(value(ORDER_AT + colours() * 8 + j));
}

// What colour i has cycled to now.
fn cycled(i: i32) -> vec3<f32> {
    let at = ORDER_AT + i * 8;
    let n = value(at + 4);
    if (n < 2.5) {
        return colour(i);
    }
    let first = i32(value(at + 3));
    let s = shader.time * value(at + 6);
    let whole = floor(s);
    let f = s - whole;
    // In whole numbers: a GPU's float division is not exact, and
    // `place - n * floor(place / n)` came out as n about one time in five,
    // which read the next range's colour, of another hue, for a moment at
    // the turn of the cycle (Akusen, 2026-12-22: "uno scatto").
    let count = i32(round(n));
    let place = i32(round(value(at + 5))) + i32(whole);
    let j0 = ((place % count) + count) % count;
    let j1 = (j0 + 1) % count;
    return mix(colour(ordered(first + j0)), colour(ordered(first + j1)), f);
}

fn decoded(c: vec3<f32>) -> vec3<f32> {
    let low = c / 12.92;
    let high = pow((c + 0.055) / 1.055, vec3<f32>(2.4));
    return select(high, low, c <= vec3<f32>(0.04045));
}

fn encoded(c: vec3<f32>) -> vec3<f32> {
    let k = clamp(c, vec3<f32>(0.0), vec3<f32>(1.0));
    let low = k * 12.92;
    let high = 1.055 * pow(k, vec3<f32>(1.0 / 2.4)) - 0.055;
    return select(high, low, k <= vec3<f32>(0.0031308));
}

fn to_oklab(c: vec3<f32>) -> vec3<f32> {
    let lms = vec3<f32>(
        0.4122214708 * c.r + 0.5363325363 * c.g + 0.0514459929 * c.b,
        0.2119034982 * c.r + 0.6806995451 * c.g + 0.1073969566 * c.b,
        0.0883024619 * c.r + 0.2817188376 * c.g + 0.6299787005 * c.b,
    );
    let r = sign(lms) * pow(abs(lms), vec3<f32>(1.0 / 3.0));
    return vec3<f32>(
        0.2104542553 * r.x + 0.7936177850 * r.y - 0.0040720468 * r.z,
        1.9779984951 * r.x - 2.4285922050 * r.y + 0.4505937099 * r.z,
        0.0259040371 * r.x + 0.7827717662 * r.y - 0.8086757660 * r.z,
    );
}

fn from_oklab(c: vec3<f32>) -> vec3<f32> {
    let l = c.x + 0.3963377774 * c.y + 0.2158037573 * c.z;
    let m = c.x - 0.1055613458 * c.y - 0.0638541728 * c.z;
    let s = c.x - 0.0894841775 * c.y - 1.2914855480 * c.z;
    let lms = vec3<f32>(l * l * l, m * m * m, s * s * s);
    return vec3<f32>(
        4.0767416621 * lms.x - 3.3077115913 * lms.y + 0.2309699292 * lms.z,
        -1.2684380046 * lms.x + 2.6097574011 * lms.y - 0.3413193965 * lms.z,
        -0.0041960863 * lms.x - 0.7034186147 * lms.y + 1.7076147010 * lms.z,
    );
}

fn shade(p: vec2<f32>) -> vec4<f32> {
    let under = g_backdrop(p);
    let k = colours();
    let amount = value(1);
    if (under.a <= 0.0 || k < 2 || amount <= 0.0) {
        return under;
    }
    let lab = to_oklab(decoded(under.rgb / under.a));
    // Its two nearest colours.
    var first = 0;
    var second = 1;
    var d1 = 1e9;
    var d2 = 1e9;
    for (var i = 0; i < k; i = i + 1) {
        let e = lab - colour(i);
        let d = dot(e, e);
        if (d < d1) {
            d2 = d1;
            second = first;
            d1 = d;
            first = i;
        } else if (d < d2) {
            d2 = d;
            second = i;
        }
    }
    let a = sqrt(d1);
    let b = sqrt(d2);
    let w = b / max(a + b, 1e-6);
    let moved = (cycled(first) - colour(first)) * w + (cycled(second) - colour(second)) * (1.0 - w);
    let rgb = encoded(from_oklab(lab + moved * amount));
    return vec4<f32>(rgb * under.a, under.a);
}
