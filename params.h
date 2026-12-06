#pragma once

#define NUM_FISH_DEFAULT 10000
extern int g_num_fish;

#define NUM_FISH_TYPES 3
#define WORLD_W        2000.0f
#define WORLD_H        2000.0f
#define GRID_CELL_SIZE 100.0f
#define GRID_COLS      ((int)(WORLD_W / GRID_CELL_SIZE))
#define GRID_ROWS      ((int)(WORLD_H / GRID_CELL_SIZE))
#define NUM_CELLS      (GRID_COLS * GRID_ROWS)

// Parametry zachowania jednego rodzaju ryb.
struct SimParams {
    float separationRadius = 25.0f;  // promień odpychania — ryby bliżej uciekają od siebie
    float alignmentRadius  = 50.0f;  // promień wyrównania — ryby w tym zasięgu dopasowują kierunek
    float cohesionRadius   = 75.0f;  // promień skupienia — ryby ciągną w stronę środka grupy

    float separationWeight = 1.5f;   // siła odpychania
    float alignmentWeight  = 1.0f;   // siła wyrównania kierunku
    float cohesionWeight   = 1.0f;   // siła skupienia

    float maxSpeed = 4.0f;           // maksymalna prędkość (px/krok)
    float maxForce = 0.1f;           // maksymalna zmiana prędkości na krok
};

struct FishSoA {
    float* x;
    float* y;
    float* vx;
    float* vy;
    int*   type;
};

struct GridData {
    int* cell_ids;
    int* fish_ids;
    int* cell_start;
    int* cell_end;
};
