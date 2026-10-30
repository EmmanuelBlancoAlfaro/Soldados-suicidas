# Implementación en C

Versión en C del algoritmo descrito en el [README principal](../README.md) y en los
[diagramas de Nassi-Shneiderman](../Diagramas/). Todo el programa está en
[`paracaidas.c`](paracaidas.c).

## Requisitos

- Un compilador de C99: GCC 7 o posterior, o Clang.
- En Windows: GCC de [MSYS2](https://www.msys2.org/) / MinGW-w64.

## Compilación

```sh
gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm
```

- `-std=c99` fija el estándar del lenguaje (se usan `fmin` y declaraciones mezcladas con código, que
  son de C99).
- `-Wall -Wextra` activan las advertencias; el programa compila sin ninguna, incluso con `-pedantic`,
  `-Wshadow` y `-Wconversion`.
- `-lm` enlaza la biblioteca matemática (`exp`, `sqrt`, `ceil`, `fmin`, `fabs`).

## Ejecución

```sh
./paracaidas
```

```
Caida amortiguada de un paracaidista: RK4 + biseccion

Datos del salto
  Masa del paracaidista (kg) : 80
  Masa de la impedimenta (kg): 50
  Altura de salto (m)        : 1500

Resultados
  Peso combinado W              :    1275.3000 N
  Velocidad objetivo            :       2.2222 m/s (8.0000 km/h)
  Constante del paracaidas beta :     573.8850 N*s/m
  Velocidad limite W/beta       :       2.2222 m/s (8.0000 km/h)
  Tiempo de caida               :     675.2265 s
  Velocidad de aterrizaje (RK4) :       2.2222 m/s (8.0000 km/h)

RK4 contra solucion analitica: fase inicial (5 tau)
   ...
RK4 contra solucion analitica: caida completa
   ...
```

Los datos también se pueden pasar por la entrada estándar: `printf '80\n50\n1500\n' | ./paracaidas`.

Si se escribe algo que no es un número decimal entre 0.001 y 100 000 (texto, `0`, `-5`, `12x`,
`12,5`, `0x10`, `inf`, `nan`, `1e400`), el programa lo rechaza y vuelve a preguntar. Si la entrada se
termina antes de tiempo (Ctrl+D / Ctrl+Z), muestra un error y termina con código 1.

## Organización del código

El archivo está dividido en las mismas secciones que el diseño, de abajo hacia arriba (cada función se
define antes de usarse, así que no hacen falta prototipos):

| Sección                       | Funciones                                                    |
|-------------------------------|--------------------------------------------------------------|
| Entrada de datos              | `EsNumeroDecimal`, `LeerReal`, `LeerDatos`                   |
| Modelo físico                 | `CalcularPeso`, `ConstanteTiempo`, `CalcularPaso`, `DerivadaVelocidad`, `DerivadaPosicion` |
| Solución analítica            | `VelocidadAnalitica`, `DistanciaAnalitica`                   |
| Runge-Kutta de cuarto orden   | `PasoRK4`, `SimularCaida`                                    |
| Búsqueda de β (bisección)     | `BuscarBeta`                                                 |
| Salida de resultados          | `ImprimirResultados`, `ImprimirFila`, `ImprimirTabla`        |
| Programa principal            | `main`                                                       |

## Detalles propios de C

- **Parámetros de salida por puntero.** Los módulos que devuelven más de un valor reciben punteros:
  `LeerDatos(double *masaParacaidista, ...)`, `SimularCaida(..., double *tAterrizaje, double *vAterrizaje)`
  y `PasoRK4(..., double *x, double *v)` (entrada y salida). Los módulos que devuelven un solo valor
  son funciones con `return`.
- **Sin variables globales.** Todas las variables son locales; los datos viajan solo por parámetros.
  Las constantes del modelo (`G`, `V_OBJETIVO`, `TOLERANCIA_BETA`, etc.) son macros `#define` con nombre.
- **Funciones `static`.** Todas las funciones, menos `main`, tienen alcance de archivo: no forman parte
  de ninguna interfaz externa.
- **Entrada robusta.** Se lee la línea completa con `fgets`, se le quitan los espacios del inicio y
  del final (`isspace`) y `EsNumeroDecimal` revisa su forma. Solo entonces se convierte con `strtod`.
  La revisión previa es necesaria porque `strtod` por sí sola también acepta hexadecimal (`0x10`),
  `inf` y `nan`. El `'\0'` que cierra la cadena hace de centinela en `EsNumeroDecimal`. Se evita
  `scanf("%lf")`, que deja la entrada sin consumir cuando el usuario escribe texto y produce ciclos
  infinitos.
- **Formato de la tabla.** Los errores se imprimen con `%10.2E` (`2.35E-08`), el mismo formato que
  producen Pascal y Fortran.
- **Parámetro `t` sin usar.** `DerivadaVelocidad` y `DerivadaPosicion` reciben `t` para respetar la
  forma $f(t, y)$ del método, aunque este sistema no dependa del tiempo. `(void)t;` le indica al
  compilador que es intencional.
- **Programación estructurada.** Solo se usan secuencia, `if`/`else`, `while`, `do`/`while` y `for`,
  sin `goto`, `break` ni `continue`. La única salida anticipada es `exit(EXIT_FAILURE)` cuando se acaba
  la entrada.
