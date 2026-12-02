// Newb Lite sky: a deeper blue overhead by day, fading to vanilla's own colour at the horizon, so the
// sunrise, sunset, rain and night colours still come from the game. Newb Shader (c) 2021 VeteranDev, MIT.
fn sky(input: SkyInput) -> vec4<f32> {
    let up = clamp(input.direction.y, 0.0, 1.0);
    let day = clamp(frame.sun_direction.y * 2.5 + 0.2, 0.0, 1.0) * (1.0 - 0.85 * frame.rain);
    let zenith = vec3<f32>(0.10, 0.30, 0.80);
    let amount = pow(up, 0.55) * day * 0.75;
    return vec4<f32>(mix(input.color.rgb, zenith, amount), input.color.a);
}
