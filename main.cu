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

// wskaźniki na pamięć GPU
static FishSoA d_fish;

// parametry symulacji
static SimParams params {
    .separationRadius = 25.0f,
    .alignmentRadius  = 50.0f,
    .cohesionRadius   = 75.0f,
    .separationWeight = 1.5f,
    .alignmentWeight  = 1.0f,
    .cohesionWeight   = 1.0f,
    .maxSpeed         = 4.0f,
    .maxForce         = 0.1f,
    .paused           = false,
};

// losowe rozmieszczenie ryb w świecie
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
        auto t0  = Clock::now();
        gpu_step(&d_fish, params);
        double ms = Ms(Clock::now() - t0).count();

        gpu_download(&d_fish, &h_fish);

        // co 100 klatek drukuj czas kroku GPU
        static int frame = 0;
        if (++frame % 100 == 0)
            printf("[GPU] krok: %.2f ms\n", ms);
    }
    glutPostRedisplay();
}

static void display() { render_frame(&h_fish); }

int main(int argc, char** argv)
{
    // pomiar generowania danych
    auto t0 = Clock::now();
    init_fish();
    printf("[CZAS] generowanie danych: %.2f ms\n", Ms(Clock::now() - t0).count());

    // alokacja i pomiar kopiowania CPU na GPU
    gpu_alloc(&d_fish);
    t0 = Clock::now();
    gpu_upload(&h_fish, &d_fish);
    printf("[CZAS] kopiowanie CPU->GPU: %.2f ms\n", Ms(Clock::now() - t0).count());

    // pomiar jednego kroku CPU (wersja referencyjna)
    t0 = Clock::now();
    cpu_step(&h_fish, params);
    printf("[CZAS] krok CPU (%d ryb): %.2f ms\n", NUM_FISH, Ms(Clock::now() - t0).count());

    // przywracamy oryginalne dane (cpu_step je zmodyfikował)
    init_fish();
    gpu_upload(&h_fish, &d_fish);

    render_init(argc, argv, 800, 600);
    render_set_key_callback(&params);
    glutIdleFunc(idle);
    glutDisplayFunc(display);

    printf("Sterowanie: SPACJA pauza  s/S sep  a/A align  c/C kohezja  q wyjscie\n");
    glutMainLoop();

    gpu_free(&d_fish);
    return 0;
}
