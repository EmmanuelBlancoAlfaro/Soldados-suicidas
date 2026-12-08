# Caída amortiguada de un paracaidista: paradigma funcional

Proyecto Programado 2 · IC4700 Lenguajes de Programación · II Semestre 2026

El problema del [Proyecto 1](../README.md) resuelto con funciones puras en **Haskell** y **Scheme** (Guile).

Integrantes:

- Sebastian Andres Chaves Rojas
- Emmanuel Blanco Alfaro
- Cristian Jose Borbon Martinez

Un paracaidista cae desde el reposo con el paracaídas abierto; el aire lo frena con `R = β·v`.
El programa resuelve el movimiento con **Runge-Kutta de cuarto orden** y encuentra la constante
**β** con la que se aterriza a **8 km/h**. Recibe tres datos, como decimales simples (`80`, `0.5`):

| Dato | Rango | Por qué |
|---|---|---|
| Peso del paracaidista | 0.001 a 100 000 kg | debe haber alguien que caiga |
| Peso de la impedimenta | 0 a 100 000 kg | se puede saltar sin equipo |
| Altura del salto | 0.001 a 100 000 m | 100 km es el borde de la atmósfera: más arriba no hay aire |

## Resultado (80 kg + 50 kg desde 1 500 m)

| | Valor |
|---|---|
| **β encontrada** | **573.8850 kg/s** |
| Tiempo de caída | 675.2265 s |
| Velocidad de aterrizaje | 2.2222 m/s = 8.0000 km/h |

El programa calcula β simulando la caída con RK4 y ajustándola por bisección. El resultado coincide con
la velocidad límite `W/β = 8 km/h`, porque esa velocidad se alcanza en ~1 s y la caída dura ~11 min.
Haskell, Scheme y las versiones en C, Pascal y Fortran dan **exactamente** la misma salida.

## Ejecutar

Los comandos se ejecutan desde esta carpeta (`cd Paradigma-funcional`).

| Herramienta | Versión probada | Arch Linux |
|---|---|---|
| GHC | 9.6.7 | `sudo pacman -S ghc` |
| Guile | 3.0.11 | `sudo pacman -S guile` |

```sh
make run-haskell     # compila y ejecuta Haskell
make run-scheme      # ejecuta Scheme
make test            # 24 pruebas en cada lenguaje
make clean           # borra lo compilado

printf '80\n50\n1500\n' | ./haskell/build/paracaidista   # datos por la entrada estándar
```

Tiempos medidos: 1 500 m tarda ~0.6 s en Haskell y ~4 s en Scheme; 10 km, ~4 s y ~28 s. El peor
caso del rango (100 km) tarda ~30 s en Haskell y ~3.5 min en Scheme, porque cada una de las ~30
simulaciones de la bisección recorre toda la caída y Scheme crea pares nuevos en cada paso.

El `Makefile` compila Haskell con `-dynamic` porque el paquete `ghc` de Arch trae solo bibliotecas
dinámicas. En otro sistema: `make run-haskell GHC="ghc -O1 -Wall"`.

## Cómo está hecho

| Módulo | Qué hace |
|---|---|
| `Fisica` | constantes, peso, `τ`, aceleración y solución exacta |
| `RungeKutta` | un paso RK4 para cualquier sistema `f` (función de orden superior) |
| `Simulacion` | paso `h`, simular hasta el suelo, buscar β, muestrear para la tabla |
| `Main` | revisar el formato y el rango de los datos e imprimir; el único módulo con entrada/salida |

1. **Paso `h = min(τ, √(2H/g))/20`:** sale de los datos, no es un valor fijo.
2. **Simular:** RK4 desde el reposo mientras `x < H`; el último paso se repite más corto,
   corregido con Newton, hasta terminar en el suelo (error relativo < 10⁻¹²).
3. **Buscar β:** bisección en `[0, W/v_obj]` hasta una precisión relativa de 10⁻⁹.
4. **Saltos muy bajos:** si en caída libre ya se llega a ≤ 8 km/h, avisa que no hace falta paracaídas.

## Documentación

- [`docs/especificacion-tecnica.md`](docs/especificacion-tecnica.md): modelo, **el programa como
  función matemática**, diseño de módulos y elementos funcionales.
- [`Diagramas/`](Diagramas/README.md): diagramas de Nassi-Shneiderman, una función por diagrama
  (SVG + PDF), y su generador.
- [`docs/nota-tecnica.md`](docs/nota-tecnica.md): asistente de IA, tokens y costo.
- [`docs/prompts.md`](docs/prompts.md): secuencia de prompts.

## Estructura

```
├── Makefile
├── haskell/
│   ├── src/        Fisica.hs  RungeKutta.hs  Simulacion.hs  Main.hs
│   └── pruebas/    Pruebas.hs
├── scheme/         fisica.scm  runge-kutta.scm  simulacion.scm  main.scm  pruebas.scm
├── Diagramas/      diagramas de Nassi-Shneiderman (SVG + PDF) y su generador
└── docs/
```

## Referencias

- [Spiegel83] Spiegel, M. *Ecuaciones Diferenciales Aplicadas*. Prentice-Hall, 1983, pp. 76-78.
- [Burden85] Burden, R.; Faires, J. D. *Análisis Numérico*. Grupo Editorial Iberoamérica, 1985, p. 248.
