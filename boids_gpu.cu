#include "boids_gpu.cuh"
#include <cuda_runtime.h>
#include <thrust/sort.h>
#include <thrust/device_ptr.h>
#include <cstdio>

// KERNEL 1: przypisanie każdej ryby do komórki siatki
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

// KERNEL 2: budowanie tablic cell_start i cell_end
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

// KERNEL 3: główna symulacja boids z siatką i obsługą rodzajów ryb
// każdy wątek obsługuje jedną rybę, sprawdza 9 sąsiednich komórek (3x3)
// ryba uwzględnia jako sąsiadów TYLKO ryby tego samego rodzaju
__global__ void boids_kernel(
    float* x, float* y, float* vx, float* vy,
    const int* type, int n,
    const int* sorted_fish_ids,
    const int* cell_start, const int* cell_end,
    SimParams p0, SimParams p1, SimParams p2)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;

    // wybierz parametry dla swojego rodzaju
    int t = type[i];
    SimParams p = (t == 0) ? p0 : ((t == 1) ? p1 : p2);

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

    for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
            int nx2 = cx + dx;
            int ny2 = cy + dy;
            if (nx2 < 0 || nx2 >= GRID_COLS || ny2 < 0 || ny2 >= GRID_ROWS) continue;

            int cell  = ny2 * GRID_COLS + nx2;
            int start = cell_start[cell];
            int end   = cell_end[cell];
            if (start < 0) continue;

            for (int idx = start; idx < end; idx++) {
                int j = sorted_fish_ids[idx];
                if (j == i) continue;
                // uwzględniamy tylko ryby tego samego rodzaju
                if (type[j] != t) continue;

                float ddx = x[j] - px;
                float ddy = y[j] - py;
                float d2  = ddx * ddx + ddy * ddy;

                if (d2 < p.separationRadius * p.separationRadius && d2 > 0.0f) {
                    float d = sqrtf(d2);
                    sep_fx -= ddx / d; sep_fy -= ddy / d; sep_n++;
                }
                if (d2 < p.alignmentRadius * p.alignmentRadius) {
                    ali_vx += vx[j]; ali_vy += vy[j]; ali_n++;
                }
                if (d2 < p.cohesionRadius * p.cohesionRadius) {
                    coh_cx += x[j]; coh_cy += y[j]; coh_n++;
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

// ------------------------------------------------------------------ //

void gpu_alloc(FishSoA* d, GridData* g)
{
    size_t fsz = g_num_fish * sizeof(float);
    size_t isz = g_num_fish * sizeof(int);
    size_t csz = NUM_CELLS  * sizeof(int);

    cudaMalloc(&d->x,    fsz);
    cudaMalloc(&d->y,    fsz);
    cudaMalloc(&d->vx,   fsz);
    cudaMalloc(&d->vy,   fsz);
    cudaMalloc(&d->type, isz);  // tablica rodzajów

    cudaMalloc(&g->cell_ids,   isz);
    cudaMalloc(&g->fish_ids,   isz);
    cudaMalloc(&g->cell_start, csz);
    cudaMalloc(&g->cell_end,   csz);
}

void gpu_free(FishSoA* d, GridData* g)
{
    cudaFree(d->x);  cudaFree(d->y);
    cudaFree(d->vx); cudaFree(d->vy);
    cudaFree(d->type);

    cudaFree(g->cell_ids);   cudaFree(g->fish_ids);
    cudaFree(g->cell_start); cudaFree(g->cell_end);
}

void gpu_upload(const FishSoA* h, FishSoA* d)
{
    size_t fsz = g_num_fish * sizeof(float);
    size_t isz = g_num_fish * sizeof(int);
    cudaMemcpy(d->x,    h->x,    fsz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->y,    h->y,    fsz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->vx,   h->vx,   fsz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->vy,   h->vy,   fsz, cudaMemcpyHostToDevice);
    cudaMemcpy(d->type, h->type, isz, cudaMemcpyHostToDevice);
}

void gpu_download(const FishSoA* d, FishSoA* h)
{
    size_t fsz = g_num_fish * sizeof(float);
    cudaMemcpy(h->x,  d->x,  fsz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->y,  d->y,  fsz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->vx, d->vx, fsz, cudaMemcpyDeviceToHost);
    cudaMemcpy(h->vy, d->vy, fsz, cudaMemcpyDeviceToHost);
    // type się nie zmienia — nie pobieramy
}

void gpu_step(FishSoA* d, GridData* g, const SimParams* params)
{
    int threads = 256;
    int blocks  = (g_num_fish + threads - 1) / threads;

    // przypisujemy ryby do komórek
    assign_cells_kernel<<<blocks, threads>>>(
        d->x, d->y, g_num_fish, g->cell_ids, g->fish_ids);

    // sortujemy pary (cell_id, fish_id) po cell_id przez thrust
    thrust::device_ptr<int> d_cells(g->cell_ids);
    thrust::device_ptr<int> d_fish(g->fish_ids);
    thrust::sort_by_key(d_cells, d_cells + g_num_fish, d_fish);

    // resetujemy cell_start/end i budujemy tablice startów
    cudaMemset(g->cell_start, -1, NUM_CELLS * sizeof(int));
    cudaMemset(g->cell_end,    0, NUM_CELLS * sizeof(int));
    build_cell_starts_kernel<<<blocks, threads>>>(
        g->cell_ids, g_num_fish, g->cell_start, g->cell_end);

    // główna symulacja — przekazujemy parametry każdego rodzaju osobno
    boids_kernel<<<blocks, threads>>>(
        d->x, d->y, d->vx, d->vy, d->type, g_num_fish,
        g->fish_ids, g->cell_start, g->cell_end,
        params[0], params[1], params[2]);

    cudaDeviceSynchronize();
    cudaError_t err = cudaGetLastError();
    if (err != cudaSuccess)
        printf("CUDA error: %s\n", cudaGetErrorString(err));
}
