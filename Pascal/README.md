# Implementación en Pascal

Versión en Pascal del algoritmo descrito en el [README principal](../README.md) y en los
[diagramas de Nassi-Shneiderman](../Diagramas/). Todo el programa está en
[`paracaidas.pas`](paracaidas.pas).

## Requisitos

- [Free Pascal](https://www.freepascal.org/) 3.0 o posterior (probado con 3.2.2).
- En Windows sirve el instalador oficial de Free Pascal o el que trae Lazarus.

## Compilación

```sh
fpc -O2 paracaidas.pas
```

Se genera el ejecutable `paracaidas` (`paracaidas.exe` en Windows) y un archivo objeto `paracaidas.o`,
que se puede borrar. El programa usa el modo por defecto de Free Pascal (Pascal clásico) y compila sin
advertencias.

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

Si se escribe algo que no es un número decimal entre 0.001 y 100 000 (texto, `0`, `-5`, `12,5`,
`1e+`, `1e400`), el programa lo rechaza y vuelve a preguntar. Si la entrada se termina antes de
tiempo, muestra un error y termina con código 1.

## Organización del código

Los subprogramas están en el mismo orden que en la versión en C, agrupados por secciones (entrada,
modelo físico, solución analítica, RK4, bisección, salida), y al final está el programa principal.
Cada módulo de los diagramas corresponde a un subprograma con el mismo nombre.

## Detalles propios de Pascal

- **`function` y `procedure`.** Los módulos que devuelven un solo valor son `function` (`CalcularPeso`,
  `BuscarBeta`, `DerivadaVelocidad`, ...). Los que devuelven varios valores o solo imprimen son
  `procedure` (`LeerDatos`, `SimularCaida`, `PasoRK4`, `ImprimirTabla`, ...).
- **Paso de parámetros.** Las entradas se pasan por valor y las salidas con `var`:
  `SimularCaida(peso, beta, altura: Double; var tAterrizaje, vAterrizaje: Double)`. En `PasoRK4`,
  `x` y `v` son `var` porque se leen y se actualizan. Los textos se pasan como `const`.
- **Sin variables globales visibles.** Las variables del programa principal se declaran después de
  todos los subprogramas, justo antes del `begin` final. Así ningún subprograma puede verlas y todo
  dato tiene que entrar por parámetros (acoplamiento solo de datos).
- **Valor de retorno clásico.** Las funciones asignan su resultado al nombre de la función
  (`CalcularPeso := ...`), como en Pascal estándar.
- **Tipos.** Se usa `Double` explícitamente para tener la misma precisión que `double` en C y
  `real64` en Fortran. Hay tres detalles de Free Pascal que se cuidan para que los cálculos sean
  idénticos a los de las otras dos versiones:
  - Las constantes reales se declaran `Double(...)`. Sin el tipo, Free Pascal las guarda como
    `Extended` (80 bits en x86-64), y las expresiones que las usan se calculan con esa precisión.
    Antes de este cambio, el redondeo distinto hacía que una tabla diera 6 pasos RK4 por fila en lugar
    de 5.
  - `Exp` devuelve `Extended`. Su resultado se guarda en una variable `Double` antes de seguir
    calculando (`VelocidadAnalitica`, `DistanciaAnalitica`).
  - Los contadores de `ImprimirTabla` y de `EsNumeroDecimal` son `Longint`. En el modo por defecto de
    Free Pascal, `Integer` es de 16 bits (máximo 32 767), y una caída de más de unos 16 km necesita
    más pasos por fila: el contador se desbordaba y la tabla salía con `NaN`.
- **Aritmética IEEE.** Free Pascal detiene el programa con una excepción ante un desborde de punto
  flotante; por ejemplo, `Val('1e400', ...)` terminaba con `EOverflow`. Al inicio del programa
  principal se llama a `SetExceptionMask` para que, como en C y Fortran, el desborde dé `+Inf`, que
  luego la validación de rango rechaza.
- **Unidades.** `Math` aporta `Min`, `Ceil` y `SetExceptionMask`. `SysUtils` aporta `Trim` y
  `FloatToStrF`, que se usa para imprimir los errores en notación científica con el mismo formato de
  C y Fortran (`2.35E-08`).
- **Entrada robusta.** Se lee la línea completa con `ReadLn` (en un `AnsiString`, sin límite de
  largo) y se le quitan los espacios con `Trim`. `EsNumeroDecimal` revisa su forma y solo entonces se
  convierte con `Val`. `Val` por sí solo no basta: acepta `1e+` como 1. Para `EsNumeroDecimal` se le
  agrega un espacio al final del texto como centinela. Antes de leer se revisa `EOF(Input)`.
- **Parámetro `t` sin usar.** `DerivadaVelocidad` y `DerivadaPosicion` reciben `t` para respetar la
  forma $f(t, y)$ del método. Free Pascal solo lo menciona si se piden sugerencias (`-vh`).
