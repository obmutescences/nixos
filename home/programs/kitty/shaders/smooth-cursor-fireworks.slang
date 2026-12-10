#language slang 2026
// 闪电 + 电火花光标拖尾。
//
// 直接使用 kitty 0.51+ 原生提供的 8 槽光标移动历史 (cursor_trail_history_*)，
// 由 kitty 在 C 侧用 64 位高精度时间戳计算每次移动的 age：
//   - 无需 persist 纹理和手动时间量化编码，避免 16-bit 量化导致的重复覆盖/丢帧
//   - 不受 kitty 长时间运行后 float32 timestamp 精度退化影响
//   - 快速打字时最近 8 次移动的电火花可同时自然飞完并淡出

import kitty_custom_shader_types;

// 闪电寿命（秒）
static const float BOLT_DURATION = 0.20;
// 电火花最长寿命（秒），pipeline 的 animation_stop 必须大于 SPARK_MAX_LIFE + 0.05
static const float SPARK_MAX_LIFE = 0.85;
// 单次大跳跃的最大电火花数量
static const int SPARK_COUNT = 64;
// 闪电主干段数
static const int BOLT_SEGMENTS = 8;
// 主干横向抖动幅度，相对闪电长度
static const float JAGGEDNESS = 0.10;
// 主干核心宽度（像素）
static const float CORE_WIDTH = 1.25;
// 辉光半径（像素）
static const float GLOW_WIDTH = 6.0;
// 最小绘制闪电的距离（像素）：低于单字符宽（~10px），普通打字/单行移动也能触发精细小电弧
static const float MIN_BOLT_LEN = 6.0;
// 最多回溯的移动历史槽数（kitty 提供 8 个）
static const int MAX_HISTORY = 8;

static const float3 CORE_COLOR = float3(1.0, 1.0, 1.0);
static const float3 GLOW_COLOR = float3(0.55, 0.52, 1.0);
static const float3 SPARK_WHITE = float3(1.0, 1.0, 1.0);
static const float3 SPARK_COLD = float3(0.82, 0.90, 1.0);

static float
hash11(float p) {
    p = frac(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return frac(p);
}

static float
seg_dist(float2 p, float2 a, float2 b) {
    float2 ab = b - a;
    float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-7), 0.0, 1.0);
    return length(p - (a + ab * t));
}

// 折线上的一点：端点固定，中间节点沿垂直方向随机偏移
static float2
bolt_point(float2 a, float2 b, float t, float seed) {
    float2 delta = b - a;
    float len = length(delta);
    float2 perp = float2(-delta.y, delta.x) / max(len, 1e-5);
    float node = floor(t * float(BOLT_SEGMENTS) + 0.5);
    float rnd = hash11(node * 17.17 + seed) * 2.0 - 1.0;
    float fade = sin(3.14159265 * t);
    // 短距离时按像素保底并限制最大比例，避免小电弧折成一团或变成直线
    float amp = min(max(len * JAGGEDNESS, 2.0), len * 0.28);
    return lerp(a, b, t) + perp * rnd * amp * fade;
}

// 到主干折线的最小距离
static float
main_bolt_dist(float2 p, float2 a, float2 b, float seed) {
    float min_d = 1e5;
    float2 prev = a;
    for (int i = 1; i <= BOLT_SEGMENTS; i++) {
        float t = float(i) / float(BOLT_SEGMENTS);
        float2 cur = bolt_point(a, b, t, seed);
        min_d = min(min_d, seg_dist(p, prev, cur));
        prev = cur;
    }
    return min_d;
}

// 主闪电上分叉出去的三根小枝
static float
fork_dist(float2 p, float2 a, float2 b, float seed) {
    float min_d = 1e5;
    float2 delta = b - a;
    float len = length(delta);
    if (len < 20.0) return min_d;
    float2 perp = float2(-delta.y, delta.x) / max(len, 1e-5);
    float2 dir = delta / len;
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float t = 0.30 + fi * 0.20;
        float2 root = bolt_point(a, b, t, seed);
        float side = lerp(-1.0, 1.0, step(0.5, hash11(seed + fi * 41.0)));
        float reach = max(len * (0.055 + 0.04 * hash11(seed + fi * 53.0)), 5.0);
        float2 along = dir * reach * (hash11(seed + fi * 67.0) - 0.35);
        float2 tip = root + perp * side * reach + along;
        float2 elbow = lerp(root, tip, 0.55) - perp * side * reach * 0.15;
        min_d = min(min_d, seg_dist(p, root, elbow));
        min_d = min(min_d, seg_dist(p, elbow, tip));
    }
    return min_d;
}

static float
history_age(KittyCustomShaderData d, int i) {
    return d.cursor_trail_history_age[i / 4][i % 4];
}

// 画一次移动对应的闪电和火花，叠加到 rgb 上
static float3
draw_burst(float2 p, float2 vp, float4 prev_edge, float4 cur_edge, float age, float3 rgb) {
    // 光标矩形（UV，原点在左下），转成像素空间方便算距离
    float2 prev_c = float2((prev_edge.x + prev_edge.y) * 0.5, (prev_edge.z + prev_edge.w) * 0.5) * vp;
    float2 cur_c = float2((cur_edge.x + cur_edge.y) * 0.5, (cur_edge.z + cur_edge.w) * 0.5) * vp;
    if (dot(prev_edge, prev_edge) < 1e-6) prev_c = cur_c;

    float len = length(cur_c - prev_c);
    // 远离闪电和火花的像素直接跳过，省掉整个循环
    if (seg_dist(p, prev_c, cur_c) > 150.0 + len * 0.12) return rgb;

    // 用起终点像素坐标生成稳定种子：同一移动在生命周期内完全不变，且不受 uptime 精度退化影响
    float seed = frac(dot(floor(prev_c), float2(0.0131, 0.0171)) + dot(floor(cur_c), float2(0.0237, 0.0293))) * 1000.0;
    float size_k = smoothstep(4.0, 50.0, len);

    // ---- 1. 闪电本体 ----
    if (len >= MIN_BOLT_LEN && age < BOLT_DURATION) {
        float k = age / BOLT_DURATION;
        float flash = pow(1.0 - k, 0.8);
        float flicker = 0.90 + 0.10 * sin(age * 95.0 + seed * 7.0);

        float main_d = main_bolt_dist(p, prev_c, cur_c, seed);
        float fork_d = fork_dist(p, prev_c, cur_c, seed);
        // p 已经是设备像素坐标，欧氏距离梯度恒为 1.0。
        // 绝不能在上面的像素级早退分支后调用 fwidth(main_d)，否则 GPU 2x2 quad 跨裁剪边界时
        // 导数会爆炸成 ~150..300 px，把整圈裁剪边界染成白色虚线环。
        float aa = 1.0;
        float wide = smoothstep(18.0, 120.0, len);
        float short_k = smoothstep(MIN_BOLT_LEN, 28.0, len);
        float cw = lerp(0.95, CORE_WIDTH, short_k);
        float gw = lerp(2.0, GLOW_WIDTH, wide);
        float intensity = lerp(0.72, 1.0, short_k);

        float core = 1.0 - smoothstep(cw, cw + aa, main_d);
        float fork_core = 1.0 - smoothstep(cw * 0.72, cw * 0.72 + aa, fork_d);
        float glow = exp(-main_d * main_d / (gw * gw));
        float fork_glow = exp(-fork_d * fork_d / (gw * gw * 0.55));
        float halo = exp(-main_d / 26.0) * 0.08 * wide;

        float glow_amt = max(glow, fork_glow * 0.5) * flash * flicker * 0.50 * intensity;
        float core_amt = max(core, fork_core * 0.7) * flash * flicker * intensity;

        rgb = lerp(rgb, GLOW_COLOR, clamp(glow_amt, 0.0, 1.0));
        rgb = lerp(rgb, CORE_COLOR, clamp(core_amt, 0.0, 1.0));
        rgb += GLOW_COLOR * (halo * flash * flicker);
    }

    // ---- 2. 电火花 ----
    float3 sparks = float3(0.0);
    float2 delta = cur_c - prev_c;
    float2 tangent = delta / max(len, 1e-4);
    float2 normal = float2(-tangent.y, tangent.x);

    int spark_count = max(1, int(lerp(24.0, float(SPARK_COUNT), size_k)));
    for (int i = 0; i < spark_count; i++) {
        // 用 1-based fi，避免 i==0 时所有 fi * c + seed 退化成同一个哈希值
        float fi = float(i + 1);
        float life = 0.35 + 0.50 * hash11(fi * 1.7 + seed);

        // 每颗火花有自己的时间偏移，连发时不会同时处在同一半径上
        float aa = age + (hash11(fi * 2.9 + seed) - 0.5) * 0.10;
        if (aa <= 0.0 || aa >= life) continue;
        float k = aa / life;
        float h = hash11(fi * 3.1 + seed * 1.7);
        float2 origin;
        float2 dir;
        if (hash11(fi * 4.7 + seed) < 0.30) {
            // 从光标前端沿运动方向扇形喷出，消除圆形对称性
            origin = cur_c;
            float2 base = len > 2.0 ? tangent : float2(0.0, 1.0);
            float2 perp2 = float2(-base.y, base.x);
            float spread = (hash11(fi * 5.9 + seed) - 0.5) * 2.0;   // ±1，横向散角
            float fwd    = 0.4 + 0.6 * hash11(fi * 6.3 + seed);      // 0.4..1.0，前向偏置
            dir = normalize(perp2 * spread * 1.5 + base * fwd + float2(0.0, 0.2));
        } else {
            // 其余沿闪电路径喷出
            origin = bolt_point(prev_c, cur_c, h, seed);
            float side = hash11(fi * 7.3 + seed) * 2.0 - 1.0;
            float along = (hash11(fi * 9.1 + seed) - 0.5) * 1.8;
            dir = normalize(normal * side * 1.3 + tangent * along + float2(0.0, 0.5));
        }

        // 初速高、迅速减速：按下后的头一两帧就能看到粒子散开，而不是挤在光标上
        float speed = 220.0 + 260.0 * hash11(fi * 6.1 + seed);
        float decay = 5.0 + 2.0 * hash11(fi * 6.9 + seed);
        float travel = (1.0 - exp(-decay * aa)) / decay;
        float2 pos = origin + dir * speed * travel + float2(0.0, -55.0 * aa * aa);
        // 小而清晰的白色/冷蓝光点，经 CRT 扫描线后仍清晰可见
        float r = 1.0 + 0.75 * hash11(fi * 8.3 + seed);
        float dist = length(p - pos);
        float spot = 1.0 - smoothstep(r * 0.45, r, dist);
        float fade = pow(1.0 - k, 1.2);
        float twinkle = 0.85 + 0.15 * sin(aa * 80.0 + fi * 7.0);
        float3 c = lerp(SPARK_COLD, SPARK_WHITE, step(0.7, hash11(fi * 11.3 + seed)));
        sparks += c * spot * 2.4 * fade * twinkle;
    }
    return rgb + sparks;
}

public float4
fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    float2 vp = float2(d.viewport_size_pixels) * t.viewport.zw;
    float2 p = t.pos * vp;
    float3 rgb = color.rgb;

    // 历史按由新到旧排列；倒序或正序叠加均可，这里先找有效范围再从旧到新画，最新闪电叠在最上层
    int count = 0;
    for (int i = 0; i < MAX_HISTORY; i++) {
        float age = history_age(d, i);
        if (age < 0.0 || age > SPARK_MAX_LIFE + 0.05) break;
        count = i + 1;
    }
    for (int i = count - 1; i >= 0; i--) {
        float age = history_age(d, i);
        rgb = draw_burst(p, vp, d.cursor_trail_history_from[i], d.cursor_trail_history_to[i], age, rgb);
    }
    return float4(rgb, color.a);
}
