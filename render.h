#pragma once
#include "params.h"

// inicjalizacja okna OpenGL (GLUT)
void render_init(int argc, char** argv, int win_w, int win_h);

// rysowanie jednej klatki — każda ryba jako strzałka z kolorem wg rodzaju
void render_frame(const FishSoA* h_fish);

// rejestracja callbacku klawiatury; params — tablica NUM_FISH_TYPES zestawów,
// selected_type — wskaźnik na aktualnie edytowany rodzaj, paused — pauza globalna
void render_set_key_callback(SimParams* params, int* selected_type, bool* paused);

// aktualna liczba klatek na sekundę
float render_get_fps();
