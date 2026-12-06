#pragma once
#include "params.h"

// alokacja tablic SoA na GPU (w tym tablica type)
void gpu_alloc(FishSoA* d_fish, GridData* d_grid);

// zwolnienie pamięci GPU
void gpu_free(FishSoA* d_fish, GridData* d_grid);

// kopiowanie danych z hosta na urządzenie
void gpu_upload(const FishSoA* h_fish, FishSoA* d_fish);

// kopiowanie wyników z urządzenia na hosta (przed renderowaniem)
void gpu_download(const FishSoA* d_fish, FishSoA* h_fish);

// jeden krok symulacji: buduje siatkę i liczy boids
// params — tablica NUM_FISH_TYPES zestawów parametrów (jeden na rodzaj)
void gpu_step(FishSoA* d_fish, GridData* d_grid, const SimParams* params);
