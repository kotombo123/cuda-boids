#include "boids_gpu.cuh"
#include <cuda_runtime.h>
#include <thrust/sort.h>
#include <thrust/device_ptr.h>
#include <cstdio>

// ----------------------------------------------------------------
// KERNEL 1: przypisanie każdej ryby do komórki siatki
// wynik: cell_ids[i] = numer komórki ryby i, fish_ids[i] = i
// ----------------------------------------------------------------
__global__ void assign_cells_kernel(
    const float* x, const float* y, int n,
    int* cell_ids, int* fish_ids)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;

    int cx = (int)(x[i] / GRID_CELL_SIZE);
    int cy = (int)(y[i] / GRID_CELL_SIZE);
    cx = max(0, min(cx, GRID_COLS - 1));
    cy = max(0, min(cy, GRID_ROWS - 1));

    cell_ids[i] = cy * GRID_COLS + cx;
    fish_ids[i] = i;
}

// ----------------------------------------------------------------
// KERNEL 2: budowanie tablic cell_start i cell_end
// wywołujemy po thrust::sort_by_key na (cell_ids, fish_ids)
// cell_start[c] = pierwszy indeks ryby z komórki c w posortowanej liście
// ----------------------------------------------------------------
__global__ void build_cell_starts_kernel(
    const int* sorted_cell_ids, int n,
    int* cell_start, int* cell_end)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;

    int cell = sorted_cell_ids[i];

    if (i == 0 || sorted_cell_ids[i - 1] != cell)
        cell_start[cell] = i;
    if (i == n - 1 || sorted_cell_ids[i + 1] != cell)
        cell_end[cell] = i + 1;
}

// ----------------------------------------------------------------
// KERNEL 3: główna symulacja boids z użyciem siatki
// każdy wątek obsługuje jedną rybę, sprawdza tylko 9 komórek (3x3)
// złożoność: O(N * k), gdzie k = średnia liczba ryb w 9 komórkach
// ----------------------------------------------------------------
__global__ void boids_kernel(
    float* x, float* y, float* vx, float* vy, int n,
    const int* sorted_fish_ids,
    const int* cell_start, const int* cell_end,
    SimParams p)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;

    float px = x[i], py = y[i];
    float pvx = vx[i], pvy = vy[i];

    float sep_fx = 0, sep_fy = 0;
    float ali_vx = 0, ali_vy = 0;
    float coh_cx = 0, coh_cy = 0;
    int   sep_n = 0,  ali_n = 0,  coh_n = 0;

    int cx = (int)(px / GRID_CELL_SIZE);
    int cy = (int)(py / GRID_CELL_SIZE);
    cx = max(0, min(cx, GRID_COLS - 1));
    cy = max(0, min(cy, GRID_ROWS - 1));

    // przeglądamy tylko 3x3 sąsiednie komórki zamiast wszystkich N ryb
    for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
            int nx = cx + dx;
            int ny = cy + dy;
            if (nx < 0 || nx >= GRID_COLS || ny < 0 || ny >= GRID_ROWS) continue;

            int cell  = ny * GRID_COLS + nx;
            int start = cell_start[cell];
            int end   = cell_end[cell];
            if (start < 0) continue;

            for (int idx = start; idx < end; idx++) {
                int j = sorted_fish_ids[idx];
                if (j == i) continue;

                float ddx = x[j] - px;
                float ddy = y[j] - py;
                float d2  = ddx * ddx + ddy * ddy;

                if (d2 < p.separationRadius * p.separationRadius && d2 > 0.0f) {
                    float d = sqrtf(d2);
                    sep_fx -= ddx / d;
                    sep_fy -= ddy / d;
                    sep_n++;
                }
                if (d2 < p.alignmentRadius * p.alignmentRadius) {
                    ali_vx += vx[j];
                    ali_vy += vy[j];
                    ali_n++;
                }
                if (d2 < p.cohesionRadius * p.cohesionRadius) {
                    coh_cx += x[j];
                    coh_cy += y[j];
                    coh_n++;
                }
            }
        }
    }

    if (sep_n > 0) { sep_fx /= sep_n; sep_fy /= sep_n; }
    if (ali_n > 0) { ali_vx /= ali_n; ali_vy /= ali_n; }
    if (coh_n > 0) { coh_cx = coh_cx / coh_n - px; coh_cy = coh_cy / coh_n - py; }

    float ax = sep_fx * p.separationWeight
             + ali_vx * p.alignmentWeight
             + coh_cx * p.cohesionWeight;
    float ay = sep_fy * p.separationWeight
             + ali_vy * p.alignmentWeight
             + coh_cy * p.cohesionWeight;

    float a_len = sqrtf(ax * ax + ay * ay);
    if (a_len > p.maxForce && a_len > 0.0f) {
        ax = ax / a_len * p.maxForce;
        ay = ay / a_len * p.maxForce;
    }

    pvx += ax;
    pvy += ay;

    float spd = sqrtf(pvx * pvx + pvy * pvy);
    if (spd > p.maxSpeed && spd > 0.0f) {
        pvx = pvx / spd * p.maxSpeed;
        pvy = pvy / spd * p.maxSpeed;
    }

    x[i]  = fmodf(px + pvx + WORLD_W, WORLD_W);
    y[i]  = fmodf(py + pvy + WORLD_H, WORLD_H);
    vx[i] = pvx;
    vy[i] = pvy;
}

// ----------------------------------------------------------------
// Funkcje pomocnicze - zarządzanie pamięcią
// ----------------------------------------------------------------

void gpu_alloc(FishSoA* d, GridData* g)
{
    size_t fsz = NUM_FISH  * sizeof(float);
    size_t isz = NUM_FISH  * sizeof(int);
    size_t csz = NUM_CELLS * sizeof(int);

    cudaMalloc(&d->x,  fsz);
    cudaMalloc(&d->y,  fsz);
    cudaMalloc(&d->vx, fsz);
    cudaMalloc(&d->vy, fsz);

    cudaMalloc(&g->cell_ids,   isz);
    cudaMalloc(&g->fish_ids,   isz);
    cudaMalloc(&g->cell_start, csz);
    cudaMalloc(&g->cell_end,   csz);
}

void gpu_free(FishSoA* d, GridData* g)
{
    cudaFree(d->x);  cudaFree(d->y);
    cudaFree(d->vx); cudaFree(d->vy);

    cudaFree(g->cell_ids);   cudaFree(g->fish_ids);
    cudaFree(g->cell_start); cudaFree(g->cell_end);
}

void gpu_upload(const FishSoA* h, FishSoA* d)
{
    size_t sz = NUM_FISH * sizeof(float);
    cudaMemcpy(d->x,  h->x,  sz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->y,  h->y,  sz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->vx, h->vx, sz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->vy, h->vy, sz, cudaMemcpyHostToDevice);
}

void gpu_download(const FishSoA* d, FishSoA* h)
{
    size_t sz = NUM_FISH * sizeof(float);
    cudaMemcpy(h->x,  d->x,  sz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->y,  d->y,  sz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->vx, d->vx, sz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->vy, d->vy, sz, cudaMemcpyDeviceToHost);
}

void gpu_step(FishSoA* d, GridData* g, const SimParams& p)
{
    int threads = 256;
    int blocks  = (NUM_FISH + threads - 1) / threads;

    // KROK 1: przypisz ryby do komórek
    assign_cells_kernel<<<blocks, threads>>>(
        d->x, d->y, NUM_FISH, g->cell_ids, g->fish_ids);

    // KROK 2: posortuj pary (cell_id, fish_id) po cell_id przez thrust
    thrust::device_ptr<int> d_cells(g->cell_ids);
    thrust::device_ptr<int> d_fish(g->fish_ids);
    thrust::sort_by_key(d_cells, d_cells + NUM_FISH, d_fish);

    // KROK 3: zresetuj cell_start/end i zbuduj tablice startów
    cudaMemset(g->cell_start, -1, NUM_CELLS * sizeof(int));
    cudaMemset(g->cell_end,    0, NUM_CELLS * sizeof(int));
    build_cell_starts_kernel<<<blocks, threads>>>(
        g->cell_ids, NUM_FISH, g->cell_start, g->cell_end);

    // KROK 4: główna symulacja boids
    boids_kernel<<<blocks, threads>>>(
        d->x, d->y, d->vx, d->vy, NUM_FISH,
        g->fish_ids, g->cell_start, g->cell_end, p);

    cudaDeviceSynchronize();
    cudaError_t err = cudaGetLastError();
    if (err != cudaSuccess)
        printf("CUDA error: %s\n", cudaGetErrorString(err));
}
