cmake_minimum_required(VERSION 3.18)
project(boids_cuda LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CUDA_STANDARD 17)

# GTX 1050 Ti = Pascal = sm_61
# zmień na sm_75 (Turing), sm_86 (Ampere) jeśli inny GPU
set(CMAKE_CUDA_ARCHITECTURES 61)

# ----------------------------------------------------------------
# FreeGLUT - pobierany automatycznie przy pierwszym cmake
# nie trzeba instalować niczego na serwerze
# ----------------------------------------------------------------
include(FetchContent)

FetchContent_Declare(
    freeglut
    GIT_REPOSITORY https://github.com/freeglut/freeglut.git
    GIT_TAG        v3.4.0
    GIT_SHALLOW    TRUE
)

set(FREEGLUT_BUILD_DEMOS   OFF CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_STATIC_LIBS ON  CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)

FetchContent_MakeAvailable(freeglut)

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
