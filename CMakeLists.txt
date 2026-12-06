cmake_minimum_required(VERSION 3.18)
project(boids_cuda LANGUAGES CXX CUDA)

set(CMAKE_CXX_STANDARD  17)
set(CMAKE_CUDA_STANDARD 17)

# Ustaw architekturę GPU:
#   - "native" wykrywa kartę na maszynie budującej (CMake ≥ 3.24)
#   - podaj konkretne SM jeśli budujesz na innej maszynie niż uruchamiasz,
#     np. "75" (Turing/RTX 20xx) lub "86" (Ampere/RTX 30xx)
if(CMAKE_VERSION VERSION_GREATER_EQUAL "3.24")
    set(CMAKE_CUDA_ARCHITECTURES native)
else()
    set(CMAKE_CUDA_ARCHITECTURES 75)
endif()

# --- FreeGLUT bundlowany w libs/freeglut ---
set(FREEGLUT_BUILD_DEMOS        OFF CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_STATIC_LIBS  ON  CACHE BOOL "" FORCE)
set(FREEGLUT_BUILD_SHARED_LIBS  OFF CACHE BOOL "" FORCE)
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
