cmake_minimum_required(VERSION 3.18)
project(boids_cuda LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CUDA_STANDARD 17)

set(CMAKE_CUDA_ARCHITECTURES 61)

set(FREEGLUT_BUILD_DEMOS      OFF CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_STATIC_LIBS ON  CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)

add_subdirectory(libs/freeglut)

find_package(OpenGL REQUIRED)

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

target_compile_options(boids PRIVATE
    $<$<COMPILE_LANGUAGE:CUDA>:-lineinfo>
)
