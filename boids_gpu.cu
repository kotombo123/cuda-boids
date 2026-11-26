#include "boids_gpu.cuh"
#include <cuda_runtime.h>

// kernel boids - jeden wątek na rybę
__global__ void boids_kernel(float* x, float* y, float* vx, float* vy, int n, SimParams p)
{
    int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i >= n) return;

    float px = x[i], py = y[i];
    float pvx = vx[i], pvy = vy[i];

    float sep_fx = 0, sep_fy = 0;
    float ali_vx = 0, ali_vy = 0;
    float coh_cx = 0, coh_cy = 0;
    int sep_n = 0, ali_n = 0, coh_n = 0;

    for (int j = 0; j < n; j++) {
        if (j == i) continue;
        float dx = x[j] - px;
        float dy = y[j] - py;
        float d2 = dx*dx + dy*dy;

        // reguła separacji - odpychanie od bliskich sąsiadów
        if (d2 < p.separationRadius * p.separationRadius && d2 > 0.0f) {
            float d = sqrtf(d2);
            sep_fx -= dx / d;
            sep_fy -= dy / d;
            sep_n++;
        }
        // reguła wyrównania - dopasowanie prędkości do sąsiadów
        if (d2 < p.alignmentRadius * p.alignmentRadius) {
            ali_vx += vx[j];
            ali_vy += vy[j];
            ali_n++;
        }
        // reguła kohezji - ruch w kierunku środka grupy
        if (d2 < p.cohesionRadius * p.cohesionRadius) {
            coh_cx += x[j];
            coh_cy += y[j];
            coh_n++;
        }
    }

    if (sep_n > 0) { sep_fx /= sep_n; sep_fy /= sep_n; }
    if (ali_n > 0) { ali_vx /= ali_n; ali_vy /= ali_n; }
    if (coh_n > 0) { coh_cx = coh_cx/coh_n - px; coh_cy = coh_cy/coh_n - py; }

    float ax = sep_fx*p.separationWeight + ali_vx*p.alignmentWeight + coh_cx*p.cohesionWeight;
    float ay = sep_fy*p.separationWeight + ali_vy*p.alignmentWeight + coh_cy*p.cohesionWeight;

    // ograniczenie przyspieszenia
    float a_len = sqrtf(ax*ax + ay*ay);
    if (a_len > p.maxForce && a_len > 0.0f) { ax = ax/a_len*p.maxForce; ay = ay/a_len*p.maxForce; }

    pvx += ax;
    pvy += ay;

    // ograniczenie prędkości do maxSpeed
    float spd = sqrtf(pvx*pvx + pvy*pvy);
    if (spd > p.maxSpeed && spd > 0.0f) { pvx = pvx/spd*p.maxSpeed; pvy = pvy/spd*p.maxSpeed; }

    // zawijanie pozycji na krawędziach świata
    px = fmodf(px + pvx + WORLD_W, WORLD_W);
    py = fmodf(py + pvy + WORLD_H, WORLD_H);

    x[i] = px; y[i] = py;
    vx[i] = pvx; vy[i] = pvy;
}

void gpu_alloc(FishSoA* d)
{
    size_t sz = NUM_FISH * sizeof(float);
    cudaMalloc(&d->x,  sz);
    cudaMalloc(&d->y,  sz);
    cudaMalloc(&d->vx, sz);
    cudaMalloc(&d->vy, sz);
}

void gpu_free(FishSoA* d)
{
    cudaFree(d->x);
    cudaFree(d->y);
    cudaFree(d->vx);
    cudaFree(d->vy);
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

void gpu_step(FishSoA* d, const SimParams& p)
{
    int threads = 256;
    int blocks  = (NUM_FISH + threads - 1) / threads;
    boids_kernel<<<blocks, threads>>>(d->x, d->y, d->vx, d->vy, NUM_FISH, p);
    cudaDeviceSynchronize();
    cudaError_t err = cudaGetLastError();
    if (err != cudaSuccess)
        printf("CUDA error: %s\n", cudaGetErrorString(err));
}
