#include "params.h"
#include "boids_gpu.cuh"
#include "boids_cpu.h"
#include "render.h"

#include <GL/glut.h>
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <chrono>
#include <vector>

// definicja zmiennej globalnej zadeklarowanej w params.h
int g_num_fish = NUM_FISH_DEFAULT;

// ---------- dane hosta (alokowane po ustaleniu g_num_fish) ----------
static std::vector<float> h_x, h_y, h_vx, h_vy;
static std::vector<int>   h_type;
static FishSoA h_fish;  // wskaźniki ustawiane w main()

// ---------- parametry symulacji (osobne dla każdego rodzaju) ----------
static SimParams g_params[NUM_FISH_TYPES] = {
    // typ 0 — małe/szybkie, ścisłe roje
    { /*sep*/ 20.0f, /*ali*/ 40.0f, /*coh*/ 60.0f,
      /*sw*/  2.0f,  /*aw*/  1.2f,  /*cw*/  0.8f,
      /*maxSpd*/ 5.5f, /*maxF*/ 0.15f },
    // typ 1 — średnie/zrównoważone (domyślne boids)
    { /*sep*/ 25.0f, /*ali*/ 50.0f, /*coh*/ 75.0f,
      /*sw*/  1.5f,  /*aw*/  1.0f,  /*cw*/  1.0f,
      /*maxSpd*/ 4.0f, /*maxF*/ 0.10f },
    // typ 2 — duże/wolne, luźne formacje
    { /*sep*/ 35.0f, /*ali*/ 70.0f, /*coh*/ 100.0f,
      /*sw*/  1.0f,  /*aw*/  0.8f,  /*cw*/  1.2f,
      /*maxSpd*/ 2.5f, /*maxF*/ 0.07f },
};

static bool g_paused        = false;
static int  g_selected_type = 0;

// ---------- dane GPU ----------
static FishSoA  d_fish;
static GridData d_grid;

// ---------- inicjalizacja ryb ----------
static void init_fish()
{
    for (int i = 0; i < g_num_fish; i++) {
        h_x[i]    = (float)rand() / RAND_MAX * WORLD_W;
        h_y[i]    = (float)rand() / RAND_MAX * WORLD_H;
        float ang = (float)rand() / RAND_MAX * 6.2831853f;
        h_vx[i]   = cosf(ang) * 2.0f;
        h_vy[i]   = sinf(ang) * 2.0f;
        h_type[i] = i * NUM_FISH_TYPES / g_num_fish;
    }
}

// ---------- GLUT callbacks ----------
static void display_cb()
{
    gpu_download(&d_fish, &h_fish);
    render_frame(&h_fish);
}

static void idle_cb()
{
    if (!g_paused)
        gpu_step(&d_fish, &d_grid, g_params);
    glutPostRedisplay();
}

// ---------- main ----------
int main(int argc, char** argv)
{
    if (argc >= 2) {
        int n = atoi(argv[1]);
        if (n > 0) {
            g_num_fish = n;
        } else {
            fprintf(stderr, "Nieprawidłowa liczba ryb: %s\n", argv[1]);
            return 1;
        }
    }

    printf("Liczba ryb: %d\n", g_num_fish);

    // alokacja buforów hosta
    h_x.resize(g_num_fish);
    h_y.resize(g_num_fish);
    h_vx.resize(g_num_fish);
    h_vy.resize(g_num_fish);
    h_type.resize(g_num_fish);
    h_fish = { h_x.data(), h_y.data(), h_vx.data(), h_vy.data(), h_type.data() };

    srand(42);
    init_fish();

    gpu_alloc(&d_fish, &d_grid);
    gpu_upload(&h_fish, &d_fish);

    // benchmark CPU (1 krok)
    {
        auto t0 = std::chrono::steady_clock::now();
        cpu_step(&h_fish, g_params);
        auto t1 = std::chrono::steady_clock::now();
        float ms = std::chrono::duration<float, std::milli>(t1 - t0).count();
        printf("CPU krok: %.1f ms\n", ms);
    }

    // przywróć oryginalne dane i wyślij na GPU
    init_fish();
    gpu_upload(&h_fish, &d_fish);

    // benchmark GPU (1 krok)
    {
        auto t0 = std::chrono::steady_clock::now();
        gpu_step(&d_fish, &d_grid, g_params);
        cudaDeviceSynchronize();
        auto t1 = std::chrono::steady_clock::now();
        float ms = std::chrono::duration<float, std::milli>(t1 - t0).count();
        printf("GPU krok: %.1f ms\n", ms);
    }

    init_fish();
    gpu_upload(&h_fish, &d_fish);

    printf("Sterowanie:\n"
           "  SPACJA   — pauza\n"
           "  1/2/3    — wybierz typ ryby do edycji\n"
           "  S/s      — separation +/-\n"
           "  A/a      — alignment  +/-\n"
           "  C/c      — cohesion   +/-\n"
           "  q        — wyjście\n");

    render_init(argc, argv, 900, 900);
    render_set_key_callback(g_params, &g_selected_type, &g_paused);

    glutDisplayFunc(display_cb);
    glutIdleFunc(idle_cb);

    glutMainLoop();

    gpu_free(&d_fish, &d_grid);
    return 0;
}
