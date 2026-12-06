#pragma once
#include "params.h"

// sekwencyjna wersja CPU — wymagana do porównania czasowego z GPU
// ryby grupują się tylko z własnym rodzajem
void cpu_step(FishSoA* h_fish, const SimParams* params);
