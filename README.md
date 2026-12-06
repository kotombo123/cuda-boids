# Boids CUDA

Symulacja ławicy ryb (algorytm boids) zaimplementowana w CUDA. Ryby grupują się w stada zgodnie z trzema regułami: separacja, wyrównanie kierunku i kohezja. Projekt zawiera implementację GPU (CUDA) oraz referencyjną CPU, a przy starcie wyświetla porównanie czasu wykonania jednego kroku.

## Wymagania

- CUDA Toolkit
- CMake ≥ 3.18
- Kompilator C++17: **MSVC** (Windows) lub **GCC/Clang** (Linux)
- OpenGL — dostępny automatycznie z sterownikiem karty graficznej

Wszystkie pozostałe zależności (FreeGLUT) są dołączone do repozytorium.

## Budowanie

**Linux:**
```bash
cmake -B build
cmake --build build -j$(nproc)
```

**Windows** (Developer Command Prompt dla Visual Studio):
```bash
cmake -B build
cmake --build build --config Release
```

## Uruchamianie

```bash
# Domyślnie 10 000 ryb
./build/boids

# Własna liczba ryb
./build/boids 5000
./build/boids 50000
```

**Windows:** `build\Release\boids.exe`

## Sterowanie

| Klawisz | Akcja |
|---------|-------|
| `SPACJA` | Pauza / wznowienie |
| `1` / `2` / `3` | Wybór rodzaju ryby do edycji parametrów |
| `S` / `s` | Zwiększ / zmniejsz siłę separacji wybranego typu |
| `A` / `a` | Zwiększ / zmniejsz siłę wyrównania wybranego typu |
| `C` / `c` | Zwiększ / zmniejsz siłę kohezji wybranego typu |
| `q` | Wyjście |

## Rodzaje ryb

| Typ | Kolor | Charakterystyka |
|-----|-------|-----------------|
| 1 (klawisz `1`) | Pomarańczowy | Małe, szybkie, ciasne roje |
| 2 (klawisz `2`) | Niebieski | Średnie, zrównoważone zachowanie |
| 3 (klawisz `3`) | Zielony | Duże, wolne, luźne formacje |

Każdy rodzaj ryb grupuje się wyłącznie z rybami tego samego rodzaju.

## Parametry symulacji

Parametry można zmieniać w locie klawiszami po wybraniu odpowiedniego typu (`1`/`2`/`3`). Domyślne wartości są zdefiniowane w `main.cu`, a ich znaczenie opisano w `params.h`:

- **separationRadius / Weight** — promień i siła odpychania od bliskich sąsiadów
- **alignmentRadius / Weight** — promień i siła dopasowania kierunku ruchu
- **cohesionRadius / Weight** — promień i siła przyciągania do środka grupy
- **maxSpeed** — maksymalna prędkość ryby (px/krok)
- **maxForce** — maksymalna zmiana prędkości na jeden krok
