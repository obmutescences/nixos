#language slang 2026
// 背景水滴涟漪效果（水滴落入平静水面，多道同心色散波纹平滑扩散并自然干涉）。
//
// 设计要点：
//   - 全解析波包法线（无 fwidth/dFdx/dFdy 导数调用，无离屏纹理开销）
//   - 使用 d.wrapped_time(3600u) 且各水滴周期均整除 3600s，长运行零精度漂移、零回绕跳变
//   - 波前采用指数阻尼扩散（初快后慢）+ 轻微色散 + 落水瞬间微光，手感更丝滑
//   - 按背景颜色自动遮罩，只作用于背景，不模糊文字/图标/光标，并随当前主题自动配色

import kitty_custom_shader_types;

static const float PI = 3.14159265359;
static const float TAU = 6.28318530718;

// 整体强度（0.0 = 关闭，1.0 = 默认柔和质感）
static const float INTENSITY = 1.0;
// 动画时间倍率（设为 1.0 时保持 3600s 无缝回绕）
static const float SPEED = 5.0;
// 水波空间频率（每屏幕高度的波峰数，越小波纹越宽越柔滑）
static const float WAVE_FREQ = 20.0;
// 单滴水波最大扩散半径（按屏幕高度归一）
static const float MAX_RADIUS = 0.10;
// 表面法线斜率倍率
static const float NORMAL_SCALE = 0.0044;
// 镜面高光锐度（Blinn-Phong 指数）
static const float SHININESS = 48.0;
// 高光强度（波峰迎光面的水光）
static const float SPECULAR_STRENGTH = 0.14;
// 漫反射提亮强度（波脊柔和立体感）
static const float DIFFUSE_STRENGTH = 0.048;
// 波谷暗部阴影强度（压暗背光面，形成真实水面凹陷感）
static const float SHADOW_STRENGTH = 2.05;
// 水滴刚落水时的微小中心水花光点强度
static const float IMPACT_STRENGTH = 0.1;

// 8 路独立水滴通道：周期全部整除 3600s，确保 1 小时回绕无缝衔接
static const int DROP_COUNT = 8;
static const float PERIODS[DROP_COUNT] = { 3.6, 4.0, 4.5, 4.8, 5.0, 6.0, 4.0, 5.0 };
static const float PHASES[DROP_COUNT]  = { 0.13, 1.47, 2.81, 0.79, 3.62, 4.95, 2.18, 1.04 };

static float
hash12(float2 p) {
    float3 p3 = frac(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return frac((p3.x + p3.y) * p3.z);
}

static float2
hash22(float2 p) {
    float3 p3 = frac(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return frac((p3.xx + p3.yz) * p3.zy);
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    // 随聚焦淡入淡出（由 pipeline 的 animation_duration / animation_reverse 驱动）
    float anim_fade = saturate(t.animation_progress) * INTENSITY;
    if (anim_fade <= 1e-4) return color;

    // 背景遮罩：精确匹配主背景与活动窗口背景，CursorLine 等深色底平滑过渡，文字/图标保持清晰锐利
    float3 active_bg = dot(d.active_window_background.rgb, float3(1.0)) > 1e-5
                           ? d.active_window_background.rgb
                           : d.background.rgb;
    float bg_dist = min(length(color.rgb - active_bg), length(color.rgb - d.background.rgb));
    float bg_mask = 1.0 - smoothstep(0.02, 0.14, bg_dist);
    if (bg_mask <= 1e-4) return color;

    float2 vp = max(float2(d.viewport_size_pixels) * t.viewport.zw, float2(1.0));
    float aspect = vp.x / vp.y;
    float2 p = float2(t.pos.x * aspect, t.pos.y);

    float now = d.wrapped_time(3600u) * SPEED;

    float2 total_grad = float2(0.0);
    float total_impact = 0.0;

    for (int i = 0; i < DROP_COUNT; i++) {
        float fi = float(i);
        float period = PERIODS[i];
        float shifted = now + PHASES[i];
        float cycle = floor(shifted / period);
        float u = frac(shifted / period);

        // 每轮末尾留 10% 自然停顿，雨滴节奏更像真实细雨而非节拍器
        float active_frac = 0.90;
        if (u >= active_frac) continue;
        float age = u / active_frac; // 0 -> 1

        // 8 路水滴在全屏随机分布，并略微避开最边缘
        float2 rnd = hash22(float2(fi * 19.37 + 1.7, cycle * 31.13 + fi * 7.1));
        float2 center = float2((0.06 + 0.88 * rnd.x) * aspect, 0.06 + 0.88 * rnd.y);

        float size_rnd = hash12(float2(fi * 11.7 + 3.1, cycle * 23.7));
        float drop_scale = lerp(0.74, 1.24, size_rnd);

        // 指数阻尼扩散：落水瞬间轻快推开，随后平滑减速滑行
        float prog = (1.0 - exp(-2.1 * age)) / (1.0 - exp(-2.1));
        float max_r = MAX_RADIUS * drop_scale;
        float front = max_r * prog;

        // 高斯波包宽度随传播自然展宽（色散）
        float sigma = lerp(0.018, 0.062, prog) * drop_scale;
        float center_r = front - sigma * 0.85;

        float2 delta = p - center;
        float dist2 = dot(delta, delta);
        float max_reach = center_r + sigma * 3.8;
        if (dist2 > max_reach * max_reach && dist2 > 0.001) continue;

        float dist = sqrt(dist2);

        // 落水瞬间（前 14% 寿命）的中心微小水花/张力回弹微光
        if (age < 0.14 && dist < 0.028) {
            float imp_t = age / 0.14;
            float imp_r = lerp(0.0038, 0.0072, imp_t) * drop_scale;
            float imp_env = sin(PI * imp_t) * exp(-dist2 / (2.0 * imp_r * imp_r));
            total_impact += imp_env * (0.75 + 0.35 * drop_scale);
        }

        float u_rel = dist - center_r;
        float inv_sigma = 1.0 / sigma;
        float norm_u = u_rel * inv_sigma;
        if (abs(norm_u) > 3.8) continue;

        float env = exp(-0.5 * norm_u * norm_u);

        // 柔和淡入淡出：起波无突兀闪现，尾波丝滑消隐
        float birth = smoothstep(0.0, 0.07, age);
        float death = pow(1.0 - age, 1.55);
        float amp = birth * death * (0.85 + 0.30 * drop_scale);

        // 波数随扩散略微拉长，相速度略高于群速度，呈现真实水波内部波峰流动感
        float k = WAVE_FREQ * TAU / (1.0 + 0.38 * prog);
        float phase = k * (dist - front * 1.12);

        // 波高 h(r) = amp * sin(phase) * env 对 r 的精确解析导数
        float s = sin(phase);
        float c = cos(phase);
        float dh_dr = (k * c - (u_rel * inv_sigma * inv_sigma) * s) * env * amp;

        // 中心平滑去奇异：r -> 0 时径向梯度自然归零，杜绝圆心亮斑
        float2 dir = delta / sqrt(dist2 + 1e-4);
        total_grad += dh_dr * dir;
    }

    // 仅在有波纹能量处做 3D 光照计算；平静水面严格 0 偏移
    if (dot(total_grad, total_grad) <= 1e-10 && total_impact <= 1e-5) return color;

    float3 N = normalize(float3(-total_grad * NORMAL_SCALE, 1.0));

    // 主光（右上）+ 柔光补光（左下），让整圈涟漪兼具立体明暗与丝滑水光
    float3 L1 = normalize(float3(0.42, 0.62, 1.0));
    float3 L2 = normalize(float3(-0.58, -0.35, 1.0));
    float3 V  = float3(0.0, 0.0, 1.0);
    float3 H1 = normalize(L1 + V);
    float3 H2 = normalize(L2 + V);

    // 相对平面法线 (0, 0, 1) 的差值，确保无波纹处绝对不改变背景原色
    float sdiff1 = dot(N, L1) - L1.z;
    float sdiff2 = dot(N, L2) - L2.z;
    float sdiff  = sdiff1 + sdiff2 * 0.30;

    float spec1 = max(pow(max(dot(N, H1), 0.0), SHININESS) - pow(H1.z, SHININESS), 0.0);
    float spec2 = max(pow(max(dot(N, H2), 0.0), SHININESS * 0.75) - pow(H2.z, SHININESS * 0.75), 0.0);
    float spec  = spec1 + spec2 * 0.28;

    // 随主题自适应的清透水光色（融合主题前景色与冷白高光）
    float3 water_tint = lerp(d.foreground.rgb, float3(0.75, 0.92, 1.0), 0.45);

    float w = bg_mask * anim_fade;
    float shadow_mult = 1.0 + min(sdiff, 0.0) * SHADOW_STRENGTH * w;
    float lit_add = (max(sdiff, 0.0) * DIFFUSE_STRENGTH + spec * SPECULAR_STRENGTH + total_impact * IMPACT_STRENGTH) * w;

    float3 rgb = max(color.rgb * shadow_mult, float3(0.0)) + water_tint * lit_add;
    return float4(rgb, color.a);
}
