cmake_minimum_required(VERSION 3.18)
project(boids_cuda LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CUDA_STANDARD 17)

# GTX 1050 Ti = Pascal = sm_61
set(CMAKE_CUDA_ARCHITECTURES 61)

find_package(OpenGL REQUIRED)
find_package(GLUT REQUIRED)

add_executable(boids
    main.cu
    boids_gpu.cu
    boids_cpu.cpp
    render.cpp
)

target_include_directories(boids PRIVATE ${OPENGL_INCLUDE_DIR} ${GLUT_INCLUDE_DIR})
target_link_libraries(boids PRIVATE ${OPENGL_LIBRARIES} ${GLUT_LIBRARIES})

# Useful during development: keep debug info in device code
target_compile_options(boids PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:-G -lineinfo>
)

# Build:
#   mkdir build && cd build
#   cmake .. && make -j$(nproc)
#   ./boids
