#include "boids_cpu.h"
#include <cmath>
#include <cstring>

void cpu_step(FishSoA* f, const SimParams& p)
{
    // tymczasowe tablice - nie mutujemy in-place (inaczej wyniki różniłyby się od GPU)
    static float nx[NUM_FISH], ny[NUM_FISH], nvx[NUM_FISH], nvy[NUM_FISH];

    for (int i = 0; i < NUM_FISH; i++) {
        float px = f->x[i], py = f->y[i];
        float pvx = f->vx[i], pvy = f->vy[i];

        float sep_fx = 0, sep_fy = 0;
        float ali_vx = 0, ali_vy = 0;
        float coh_cx = 0, coh_cy = 0;
        int   sep_n = 0,  ali_n = 0,  coh_n = 0;

        for (int j = 0; j < NUM_FISH; j++) {
            if (j == i) continue;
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

    memcpy(f->x,  nx,  NUM_FISH * sizeof(float));
    memcpy(f->y,  ny,  NUM_FISH * sizeof(float));
    memcpy(f->vx, nvx, NUM_FISH * sizeof(float));
    memcpy(f->vy, nvy, NUM_FISH * sizeof(float));
}
