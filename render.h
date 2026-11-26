#pragma once
#include "params.h"

// inicjalizacja okna OpenGL
void render_init(int argc, char** argv, int win_w, int win_h);

// rysowanie jednej klatki - każda ryba jako strzałka wskazująca kierunek ruchu
void render_frame(const FishSoA* h_fish);

// rejestracja callbacku klawiatury do zmiany SimParams w czasie rzeczywistym
void render_set_key_callback(SimParams* params);

// aktualna liczba klatek na sekundę
float render_get_fps();
