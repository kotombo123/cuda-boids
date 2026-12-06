#pragma once

#define NUM_FISH_DEFAULT 10000
extern int g_num_fish;
#define NUM_FISH_TYPES 3     // liczba rodzajów ryb
#define WORLD_W   2000.0f
#define WORLD_H   2000.0f
#define GRID_CELL_SIZE 100.0f
#define GRID_COLS      ((int)(WORLD_W / GRID_CELL_SIZE))
#define GRID_ROWS      ((int)(WORLD_H / GRID_CELL_SIZE))
#define NUM_CELLS      (GRID_COLS * GRID_ROWS)

// parametry zachowania — oddzielny zestaw dla każdego rodzaju ryb
struct SimParams {
    float separationRadius = 25.0f;
    float alignmentRadius  = 50.0f;
    float cohesionRadius   = 75.0f;

    float separationWeight = 1.5f;
    float alignmentWeight  = 1.0f;
    float cohesionWeight   = 1.0f;

    float maxSpeed = 4.0f;
    float maxForce = 0.1f;
};

// dane ryb w układzie SoA
struct FishSoA {
    float* x;
    float* y;
    float* vx;
    float* vy;
    int*   type;  // rodzaj ryby: 0, 1, 2 …
};

struct GridData {
    int* cell_ids;    // numer komórki dla każdej ryby (posortowany)
    int* fish_ids;    // indeks ryby (posortowany razem z cell_ids)
    int* cell_start;  // gdzie zaczyna się komórka N w posortowanej liście
    int* cell_end;    // gdzie kończy się komórka N (wyłączna granica)
};
