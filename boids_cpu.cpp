#include "boids_cpu.h"
#include <cmath>
#include <cstring>
#include <vector>

// sekwencyjna wersja CPU O(N^2) — te same reguły co GPU
// ryby grupują się TYLKO z własnym rodzajem
void cpu_step(FishSoA* f, const SimParams* params)
{
    int n = g_num_fish;
    std::vector<float> nx(n), ny(n), nvx(n), nvy(n);

    for (int i = 0; i < n; i++) {
        float px = f->x[i], py = f->y[i];
        float pvx = f->vx[i], pvy = f->vy[i];
        int   ti  = f->type[i];
        const SimParams& p = params[ti];

        float sep_fx = 0, sep_fy = 0;
        float ali_vx = 0, ali_vy = 0;
        float coh_cx = 0, coh_cy = 0;
        int   sep_n = 0,  ali_n = 0,  coh_n = 0;

        for (int j = 0; j < n; j++) {
            if (j == i) continue;
            // pomijamy ryby innego rodzaju
            if (f->type[j] != ti) continue;

            float dx = f->x[j] - px;
            float dy = f->y[j] - py;
            float d2 = dx * dx + dy * dy;

            if (d2 < p.separationRadius * p.separationRadius && d2 > 0.0f) {
                float d = sqrtf(d2);
                sep_fx -= dx / d; sep_fy -= dy / d; sep_n++;
            }
            if (d2 < p.alignmentRadius * p.alignmentRadius) {
                ali_vx += f->vx[j]; ali_vy += f->vy[j]; ali_n++;
            }
            if (d2 < p.cohesionRadius * p.cohesionRadius) {
                coh_cx += f->x[j]; coh_cy += f->y[j]; coh_n++;
            }
        }

        if (sep_n > 0) { sep_fx /= sep_n; sep_fy /= sep_n; }
        if (ali_n > 0) { ali_vx /= ali_n; ali_vy /= ali_n; }
        if (coh_n > 0) { coh_cx = coh_cx / coh_n - px; coh_cy = coh_cy / coh_n - py; }

        float ax = sep_fx * p.separationWeight
                 + ali_vx * p.alignmentWeight
                 + coh_cx * p.cohesionWeight;
        float ay = sep_fy * p.separationWeight
                 + ali_vy * p.alignmentWeight
                 + coh_cy * p.cohesionWeight;

        float a_len = sqrtf(ax * ax + ay * ay);
        if (a_len > p.maxForce && a_len > 0.0f) {
            ax = ax / a_len * p.maxForce;
            ay = ay / a_len * p.maxForce;
        }

        pvx += ax; pvy += ay;
        float spd = sqrtf(pvx * pvx + pvy * pvy);
        if (spd > p.maxSpeed && spd > 0.0f) {
            pvx = pvx / spd * p.maxSpeed;
            pvy = pvy / spd * p.maxSpeed;
        }

        nx[i]  = fmodf(px + pvx + WORLD_W, WORLD_W);
        ny[i]  = fmodf(py + pvy + WORLD_H, WORLD_H);
        nvx[i] = pvx;
        nvy[i] = pvy;
    }

    memcpy(f->x,  nx.data(),  n * sizeof(float));
    memcpy(f->y,  ny.data(),  n * sizeof(float));
    memcpy(f->vx, nvx.data(), n * sizeof(float));
    memcpy(f->vy, nvy.data(), n * sizeof(float));
}
