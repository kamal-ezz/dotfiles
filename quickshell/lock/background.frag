#version 440
// hyprlock's background blur (one pass, size 1), its contrast, vibrancy, noise and brightness.
// Rebuild after editing: /usr/lib/qt6/bin/qsb --qt6 -o background.frag.qsb background.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float brightness;
    vec2 view;
    vec2 image;
};
layout(binding = 1) uniform sampler2D source;

const float contrast = 0.8917;
const float vibrancy = 0.1686;
const float light = 0.95;
const float noise = 0.0117;

float gain(float x) {
    float a = 0.5 * pow(2.0 * (x < 0.5 ? x : 1.0 - x), contrast);
    return x < 0.5 ? a : 1.0 - a;
}

vec3 wallpaper(vec2 p) {
    vec2 size = image * max(view.x / image.x, view.y / image.y);
    vec3 c = texture(source, (clamp(p, vec2(0.5), view - 0.5) + (size - view) / 2.0) / size).rgb;
    return vec3(gain(c.r), gain(c.g), gain(c.b));
}

float sigmoid(float x, float a) {
    return x <= a ? a - sqrt(a * a - x * x) : a + sqrt(pow(1.0 - a, 2.0) - pow(x - 1.0, 2.0));
}

vec3 vibrant(vec3 c) {
    float high = max(c.r, max(c.g, c.b)), low = min(c.r, min(c.g, c.b));
    float lum = (high + low) / 2.0;
    if (high <= low) return c;
    float range = 2.0 * min(lum, 1.0 - lum);
    float sat = (high - low) / range;
    float perceived = sigmoid(sqrt(dot(c * c, vec3(0.299, 0.587, 0.114))), 0.8 * light);
    float middle = 0.11 * light;
    float boost = smoothstep(middle - 0.33, middle + 0.33,
        1.0 - pow(1.0 - sat * cos(0.93), 2.0) - pow(1.0 - perceived * sin(0.93), 2.0));
    return lum + (c - lum) * clamp(sat + boost * vibrancy, 0.0, 1.0) / sat;
}

vec3 down(vec2 p) {
    return vibrant((wallpaper(p) * 4.0 + wallpaper(p + vec2(1, 1)) + wallpaper(p + vec2(-1, -1))
        + wallpaper(p + vec2(1, -1)) + wallpaper(p + vec2(-1, 1))) / 8.0);
}

void main() {
    vec2 p = qt_TexCoord0 * view;
    vec3 c = down(p + vec2(2, 0)) + down(p - vec2(2, 0)) + down(p + vec2(0, 2)) + down(p - vec2(0, 2))
        + 2.0 * (down(p + vec2(1, 1)) + down(p - vec2(1, 1)) + down(p + vec2(1, -1)) + down(p + vec2(-1, 1)));
    c /= 12.0;
    c += (fract(sin(dot(qt_TexCoord0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * noise;
    fragColor = vec4(c * brightness, 1.0) * qt_Opacity;
}
