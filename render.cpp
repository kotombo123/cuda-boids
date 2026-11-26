#include "render.h"
#include <GL/glut.h>
#include <cmath>
#include <chrono>
#include <cstdio>

static SimParams* g_params  = nullptr;
static float      g_fps     = 0.0f;
static int        g_frames  = 0;
static auto       g_t0      = std::chrono::steady_clock::now();

// rysuje strzałkę (trójkąt) w pozycji (x,y) skierowaną wzdłuż (vx,vy)
static void draw_arrow(float x, float y, float vx, float vy)
{
    float angle = atan2f(vy, vx);
    float len   = 6.0f;
    float width = 2.5f;

    float tx = x + cosf(angle) * len;
    float ty = y + sinf(angle) * len;
    float lx = x + cosf(angle + 2.4f) * width;
    float ly = y + sinf(angle + 2.4f) * width;
    float rx = x + cosf(angle - 2.4f) * width;
    float ry = y + sinf(angle - 2.4f) * width;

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

    for (int i = 0; i < NUM_FISH; i++)
        draw_arrow(h->x[i], h->y[i], h->vx[i], h->vy[i]);

    glutSwapBuffers();

    // pomiar FPS
    g_frames++;
    auto now     = std::chrono::steady_clock::now();
    float elapsed = std::chrono::duration<float>(now - g_t0).count();
    if (elapsed >= 1.0f) {
        g_fps    = g_frames / elapsed;
        g_frames = 0;
        g_t0     = now;
        printf("FPS: %.1f\n", g_fps);
    }
}

static void key_cb(unsigned char key, int, int)
{
    if (!g_params) return;
    // klawisze zmieniają wagi reguł boids bez restartu programu
    switch (key) {
        case ' ': g_params->paused            = !g_params->paused;  break;
        case 's': g_params->separationWeight -= 0.1f;               break;
        case 'S': g_params->separationWeight += 0.1f;               break;
        case 'a': g_params->alignmentWeight  -= 0.1f;               break;
        case 'A': g_params->alignmentWeight  += 0.1f;               break;
        case 'c': g_params->cohesionWeight   -= 0.1f;               break;
        case 'C': g_params->cohesionWeight   += 0.1f;               break;
        case 'q': exit(0);
    }
}

void render_set_key_callback(SimParams* p) { g_params = p; glutKeyboardFunc(key_cb); }
float render_get_fps()                     { return g_fps; }
