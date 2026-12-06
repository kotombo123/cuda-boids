cmake_minimum_required(VERSION 3.18)
project(boids_cuda LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CUDA_STANDARD 17)

# GTX 1050 Ti = Pascal = sm_61
# zmień na sm_75 (Turing), sm_86 (Ampere) jeśli inny GPU
set(CMAKE_CUDA_ARCHITECTURES 61)

# ----------------------------------------------------------------
# FreeGLUT - źródła wgrane lokalnie w libs/freeglut
# nie wymaga internetu ani instalacji na serwerze
# ----------------------------------------------------------------
set(FREEGLUT_BUILD_DEMOS      OFF CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_STATIC_LIBS ON  CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)

add_subdirectory(libs/freeglut)

find_package(OpenGL REQUIRED)

# ----------------------------------------------------------------
add_executable(boids
    main.cu
    boids_gpu.cu
    boids_cpu.cpp
    render.cpp
)

target_include_directories(boids PRIVATE
    ${OPENGL_INCLUDE_DIR}
    ${freeglut_SOURCE_DIR}/include
)

target_link_libraries(boids PRIVATE
    ${OPENGL_LIBRARIES}
    freeglut_static
)

# informacje o debugowaniu kerneli - usuń -G w release dla szybkości
target_compile_options(boids PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:-lineinfo>
)

# ----------------------------------------------------------------
# Budowanie:
#   mkdir build && cd build
#   cmake ..              <- pobiera freeglut automatycznie
#   make -j$(nproc)
#   ./boids
# ----------------------------------------------------------------
