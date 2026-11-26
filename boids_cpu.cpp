#include "boids_cpu.h"
#include <cmath>
#include <cstring>

void cpu_step(FishSoA* f, const SimParams& p)
{
    // tymczasowe tablice - nie mutujemy in-place
    static float nx[NUM_FISH], ny[NUM_FISH], nvx[NUM_FISH], nvy[NUM_FISH];

    for (int i = 0; i < NUM_FISH; i++) {
        float px = f->x[i], py = f->y[i];
        float pvx = f->vx[i], pvy = f->vy[i];

        // TODO: pętla po sąsiadach - separacja, wyrównanie, kohezja
        // TODO: ograniczenie przyspieszenia i prędkości
        // TODO: zawijanie pozycji

        nx[i] = px; ny[i] = py;
        nvx[i] = pvx; nvy[i] = pvy;
    }

    memcpy(f->x,  nx,  NUM_FISH*sizeof(float));
    memcpy(f->y,  ny,  NUM_FISH*sizeof(float));
    memcpy(f->vx, nvx, NUM_FISH*sizeof(float));
    memcpy(f->vy, nvy, NUM_FISH*sizeof(float));
}
