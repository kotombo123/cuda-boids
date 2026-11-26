#pragma once
#include "params.h"

// sekwencyjna wersja CPU - wymagana do porównania czasowego z GPU
void cpu_step(FishSoA* h_fish, const SimParams& params);
