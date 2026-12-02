// Newb Lite: the surface look of Newb Shader v1.1.1 (c) 2021 Devendran S S ("VeteranDev"), MIT License,
// re-written for Horizon's material stage. See LICENSE.txt. The sky, the fog and the lighting stay
// vanilla's, with the sun's shadows and the water mirror added.
override quality: u32 = 1u;
override reflections: bool = true;
override shadow_strength: f32 = 0.4;
override water_clarity: f32 = 0.6;

// Newb's constants: water_bump, fresh and sea water colours.
const WATER_BUMP: f32 = 0.12;
const FRESH_WATER: vec3<f32> = vec3<f32>(0.12, 0.5, 0.22);
const SEA_WATER: vec3<f32> = vec3<f32>(0.15, 0.6, 0.6);

// Smooth ripples: a few slow sine waves in different directions. Newb's own ripple is a random value
// per block, which looks like a chequerboard on Java's water texture, so the waves are Newb's
// speed and size but smooth. Returns the height and its slope.
fn hash12(p: vec2<f32>) -> f32 {
    let a = cos(dot(p, vec2<f32>(4.2683, 1.367)));
    let b = dot(p, vec2<f32>(1.367, 4.683));
    return fract(a + b);
}

// Value noise, so the wet patches have soft edges.
fn soft_noise(p: vec2<f32>) -> f32 {
    let i = floor(p);
    let f = fract(p);
    let u = f * f * (3.0 - 2.0 * f);
    let a = hash12(i);
    let b = hash12(i + vec2<f32>(1.0, 0.0));
    let c = hash12(i + vec2<f32>(0.0, 1.0));
    let d = hash12(i + vec2<f32>(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Irregular ripples from two layers of smooth noise that drift in different directions, so the
// pattern does not repeat in rows. Returns the height and its slope.
fn wave_height(p: vec2<f32>, t: f32) -> f32 {
    let a = soft_noise(p * 1.1 + vec2<f32>(t * 0.35, t * 0.2));
    let b = soft_noise(p * 2.3 + vec2<f32>(t * -0.5, t * 0.3));
    return a * 0.6 + b * 0.4;
}

fn ripple(p: vec2<f32>, t: f32) -> vec3<f32> {
    let h = wave_height(p, t);
    let dx = (wave_height(p + vec2<f32>(0.15, 0.0), t) - h) / 0.15;
    let dz = (wave_height(p + vec2<f32>(0.0, 0.15), t) - h) / 0.15;
    return vec3<f32>(h - 0.5, dx, dz);
}

// 1 where the sun lights the point, 0 where a block or an entity stands between (the shadow map).
fn sun_light(position: vec3<f32>, normal: vec3<f32>) -> f32 {
    if frame.has_shadow == 0u {
        return 1.0;
    }
    let p = shadow_position(position + normal * 0.08);
    if p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0 || p.z > 1.0 {
        return 1.0;
    }
    return textureSampleCompareLevel(shadow_map, shadow_sampler, p.xy, p.z - 0.0015);
}

fn material(input: MaterialInput) -> Surface {
    // Vanilla's own lighting, which every block keeps.
    var lit = input.albedo * input.tint * vec4<f32>(input.lightmap, 1.0);

    // Newb's warm glow close to a torch.
    var glow = input.light.x * input.light.x;
    glow = glow * glow * glow * glow * glow;
    lit = vec4<f32>(lit.rgb * (glow * vec3<f32>(0.45, 0.23, 0.037) * 1.5 + vec3<f32>(1.0)), lit.a);

    let world = input.position + frame.camera_position;
    let t = frame.time;

    // The sun's shadows: only by day, and less where the light is block light or sky is covered.
    if quality >= 1u && input.fluid == 0u && !input.translucent {
        let day = clamp(frame.light_direction.y * 4.0, 0.0, 1.0) * (1.0 - frame.rain * 0.7);
        let s = sun_light(input.position, input.normal);
        lit = vec4<f32>(lit.rgb * (1.0 - shadow_strength * day * input.light.y * (1.0 - s)), lit.a);
    }

    if input.fluid == 1u {
        // Water keeps vanilla's texture and light; Newb's colour is blended over it, and the sky is
        // mirrored in it at a shallow angle.
        let tint = clamp(input.tint.b * 1.5 - 0.2, 0.0, 1.0);
        let newb = mix(FRESH_WATER, SEA_WATER, tint);
        // Only the texture's brightness is kept, softly: vanilla's chequered water sprite is flattened.
        let lum = dot(input.albedo.rgb, vec3<f32>(0.333));
        let base = newb * newb * input.lightmap * 1.5 * (0.85 + 0.3 * lum);
        var normal = vec3<f32>(0.0, 1.0, 0.0);
        if quality >= 1u && input.face == 1u {
            let r = ripple(world.xz, t);
            normal = normalize(vec3<f32>(-r.y * WATER_BUMP, 1.0, -r.z * WATER_BUMP));
        }
        let view = normalize(input.position);
        let fresnel = pow(1.0 - clamp(dot(normal, -view), 0.0, 1.0), 3.0);
        let sky = mix(frame.fog_color, frame.sky_color * 1.4, clamp(normal.y * 0.5 + 0.35, 0.0, 1.0));
        var shine = fresnel * 0.7;
        if quality >= 2u {
            shine += ripple(world.xz * 0.5, t).x * 0.06;
        }
        var water = mix(base, sky, clamp(shine, 0.0, 0.75));
        // The world, mirrored: the water's top reflects it more at a shallow angle.
        if reflections && input.face == 1u && frame.has_reflection == 1u {
            let bend = normal.xz * 0.05;
            let mirrored = textureSampleLevel(reflection, reflection_sampler, clamp(input.screen + bend, vec2<f32>(0.0), vec2<f32>(1.0)), 0.0);
            water = mix(water, mirrored.rgb, 0.25 + fresnel * 0.45);
        }
        return Surface(vec4<f32>(water, clamp(lit.a * (water_clarity + 0.3) + fresnel * 0.2, 0.0, 1.0)));
    }

    // Rain: the ground and the grass shine in patches, as in Newb.
    if quality >= 1u && frame.wetness > 0.01 && input.face == 0u && input.normal.y > 0.9 {
        let patch_noise = soft_noise(world.xz * 0.35);
        let patch_mask = smoothstep(0.4, 0.7, patch_noise) * frame.wetness;
        let sky = frame.fog_color * 1.2;
        let view = normalize(input.position);
        let fresnel = pow(1.0 - clamp(dot(input.normal, -view), 0.0, 1.0), 3.0);
        var amount = patch_mask * (0.15 + fresnel * 0.5);
        if quality >= 2u {
            amount = amount * (0.8 + 0.4 * ripple(world.xz * 2.0, t).x);
        }
        lit = vec4<f32>(mix(lit.rgb * (1.0 - 0.15 * patch_mask), sky, clamp(amount, 0.0, 0.6)), lit.a);
    }
    return Surface(lit);
}
