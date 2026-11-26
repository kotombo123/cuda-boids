#pragma once

// liczba ryb ustalana przy starcie, niezmienna w trakcie symulacji
#define NUM_FISH 10000

// rozmiary świata 2D
#define WORLD_W 2000.0f
#define WORLD_H 2000.0f

// parametry algorytmu boids, modyfikowalne w trakcie działania programu
struct SimParams {
    float separationRadius;
    float alignmentRadius;
    float cohesionRadius;

    float separationWeight;
    float alignmentWeight;
    float cohesionWeight;

    float maxSpeed;
    float maxForce;

    bool paused;
};

// dane ryb w układzie SoA (Structure of Arrays) - wymagane, AoS daje -10%
struct FishSoA {
    float* x;
    float* y;
    float* vx;
    float* vy;
};
