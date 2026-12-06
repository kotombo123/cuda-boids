#include <cstdio>
#include <cstdlib>
#include <chrono>
#include <GL/glut.h>

#include "params.h"
#include "boids_gpu.cuh"
#include "boids_cpu.h"
#include "render.h"

using Clock = std::chrono::steady_clock;
using Ms    = std::chrono::duration<double, std::milli>;

// bufory hosta (SoA)
static float h_x[NUM_FISH], h_y[NUM_FISH], h_vx[NUM_FISH], h_vy[NUM_FISH];
static FishSoA h_fish { h_x, h_y, h_vx, h_vy };

// wskaźniki GPU
static FishSoA  d_fish;
static GridData d_grid;

// parametry symulacji - modyfikowane przez klawiaturę
static SimParams params;

// losowe rozmieszczenie ryb
static void init_fish()
{
    srand(42);
    for (int i = 0; i < NUM_FISH; i++) {
        h_x[i]  = (float)rand() / RAND_MAX * WORLD_W;
        h_y[i]  = (float)rand() / RAND_MAX * WORLD_H;
        h_vx[i] = ((float)rand() / RAND_MAX - 0.5f) * params.maxSpeed;
        h_vy[i] = ((float)rand() / RAND_MAX - 0.5f) * params.maxSpeed;
    }
}

// callback GLUT wywoływany co klatkę
static void idle()
{
    if (!params.paused) {
        auto t0 = Clock::now();
        gpu_step(&d_fish, &d_grid, params);
        double ms = Ms(Clock::now() - t0).count();

        gpu_download(&d_fish, &h_fish);

        static int frame = 0;
        if (++frame % 100 == 0)
            printf("[GPU] krok (siatka): %.2f ms\n", ms);
    }
    glutPostRedisplay();
}

static void display() { render_frame(&h_fish); }

int main(int argc, char** argv)
{
    // 1. pomiar generowania danych
    auto t0 = Clock::now();
    init_fish();
    printf("[CZAS] generowanie danych:  %.2f ms\n", Ms(Clock::now() - t0).count());

    // 2. alokacja GPU i pomiar kopiowania CPU -> GPU
    gpu_alloc(&d_fish, &d_grid);
    t0 = Clock::now();
    gpu_upload(&h_fish, &d_fish);
    printf("[CZAS] kopiowanie CPU->GPU: %.2f ms\n", Ms(Clock::now() - t0).count());

    // 3. pomiar jednego kroku CPU (wersja referencyjna O(N^2))
    t0 = Clock::now();
    cpu_step(&h_fish, params);
    printf("[CZAS] krok CPU (%d ryb):  %.2f ms\n", NUM_FISH, Ms(Clock::now() - t0).count());

    // przywrócenie danych po cpu_step
    init_fish();
    gpu_upload(&h_fish, &d_fish);

    // 4. rendering i pętla główna
    render_init(argc, argv, 900, 900);
    render_set_key_callback(&params);
    glutIdleFunc(idle);
    glutDisplayFunc(display);

    printf("\nSterowanie:\n");
    printf("  SPACJA    pauza/wznowienie\n");
    printf("  s/S       separationWeight -/+\n");
    printf("  a/A       alignmentWeight  -/+\n");
    printf("  c/C       cohesionWeight   -/+\n");
    printf("  q         wyjscie\n\n");

    glutMainLoop();

    gpu_free(&d_fish, &d_grid);
    return 0;
}
