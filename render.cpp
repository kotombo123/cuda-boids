#include "render.h"
#include <GL/glut.h>
#include <cmath>
#include <chrono>
#include <cstdio>

// kolory poszczególnych rodzajów ryb (R, G, B)
static const float TYPE_COLORS[NUM_FISH_TYPES][3] = {
    {1.0f, 0.45f, 0.0f},   // typ 0 — pomarańczowe (małe, szybkie)
    {0.2f,  0.6f, 1.0f},   // typ 1 — niebieskie  (średnie)
    {0.1f,  0.9f, 0.3f},   // typ 2 — zielone     (duże, wolne)
};

// rozmiary strzałek — większa ryba = większa strzałka
static const float TYPE_LEN[NUM_FISH_TYPES]   = { 4.0f, 6.0f, 9.0f };
static const float TYPE_WIDTH[NUM_FISH_TYPES] = { 1.8f, 2.5f, 3.5f };

static SimParams* g_params        = nullptr;
static int*       g_selected_type = nullptr;
static bool*      g_paused        = nullptr;
static float      g_fps           = 0.0f;
static int        g_frames        = 0;
static auto       g_t0            = std::chrono::steady_clock::now();

// rysuje trójkąt w pozycji (x,y) skierowany wzdłuż (vx,vy)
static void draw_arrow(float x, float y, float vx, float vy, int t)
{
    float angle = atan2f(vy, vx);
    float len   = TYPE_LEN[t];
    float width = TYPE_WIDTH[t];

    float tx = x + cosf(angle) * len;
    float ty = y + sinf(angle) * len;
    float lx = x + cosf(angle + 2.4f) * width;
    float ly = y + sinf(angle + 2.4f) * width;
    float rx = x + cosf(angle - 2.4f) * width;
    float ry = y + sinf(angle - 2.4f) * width;

    glColor3f(TYPE_COLORS[t][0], TYPE_COLORS[t][1], TYPE_COLORS[t][2]);
    glBegin(GL_TRIANGLES);
        glVertex2f(tx, ty);
        glVertex2f(lx, ly);
        glVertex2f(rx, ry);
    glEnd();
}

void render_init(int argc, char** argv, int win_w, int win_h)
{
    glutInit(&argc, argv);
    glutInitDisplayMode(GLUT_DOUBLE | GLUT_RGB);
    glutInitWindowSize(win_w, win_h);
    glutCreateWindow("Boids CUDA");

    glClearColor(0.05f, 0.05f, 0.15f, 1.0f);
    glMatrixMode(GL_PROJECTION);
    glLoadIdentity();
    glOrtho(0, WORLD_W, 0, WORLD_H, -1, 1);
    glMatrixMode(GL_MODELVIEW);
    glLoadIdentity();
}

void render_frame(const FishSoA* h)
{
    glClear(GL_COLOR_BUFFER_BIT);

    for (int i = 0; i < g_num_fish; i++)
        draw_arrow(h->x[i], h->y[i], h->vx[i], h->vy[i], h->type[i]);

    glutSwapBuffers();

    // pomiar FPS
    g_frames++;
    auto  now     = std::chrono::steady_clock::now();
    float elapsed = std::chrono::duration<float>(now - g_t0).count();
    if (elapsed >= 1.0f) {
        g_fps    = g_frames / elapsed;
        g_frames = 0;
        g_t0     = now;

        int t = g_selected_type ? *g_selected_type : 0;
        if (g_params) {
            printf("FPS: %.1f | Typ: %d | sep=%.1f ali=%.1f coh=%.1f%s\n",
                   g_fps, t,
                   g_params[t].separationWeight,
                   g_params[t].alignmentWeight,
                   g_params[t].cohesionWeight,
                   (g_paused && *g_paused) ? " [PAUZA]" : "");
        } else {
            printf("FPS: %.1f\n", g_fps);
        }
    }
}

static void key_cb(unsigned char key, int, int)
{
    int t = g_selected_type ? *g_selected_type : 0;

    switch (key) {
        // pauza globalna
        case ' ':
            if (g_paused) *g_paused = !(*g_paused);
            break;

        // wybór edytowanego rodzaju ryb
        case '1': if (g_selected_type) *g_selected_type = 0; break;
        case '2': if (g_selected_type) *g_selected_type = 1; break;
        case '3': if (g_selected_type) *g_selected_type = 2; break;

        // separationWeight
        case 's': if (g_params) g_params[t].separationWeight -= 0.1f; break;
        case 'S': if (g_params) g_params[t].separationWeight += 0.1f; break;

        // alignmentWeight
        case 'a': if (g_params) g_params[t].alignmentWeight -= 0.1f; break;
        case 'A': if (g_params) g_params[t].alignmentWeight += 0.1f; break;

        // cohesionWeight
        case 'c': if (g_params) g_params[t].cohesionWeight -= 0.1f; break;
        case 'C': if (g_params) g_params[t].cohesionWeight += 0.1f; break;

        case 'q': exit(0);
    }
}

void render_set_key_callback(SimParams* params, int* selected_type, bool* paused)
{
    g_params        = params;
    g_selected_type = selected_type;
    g_paused        = paused;
    glutKeyboardFunc(key_cb);
}

float render_get_fps() { return g_fps; }
