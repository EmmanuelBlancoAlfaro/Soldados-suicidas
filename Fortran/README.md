# Implementación en Fortran

Versión en Fortran del algoritmo descrito en el [README principal](../README.md) y en los
[diagramas de Nassi-Shneiderman](../Diagramas/). Todo el programa está en
[`paracaidas.f90`](paracaidas.f90) (formato libre, estándar Fortran 2008).

## Requisitos

- GNU Fortran (`gfortran`) 9 o posterior (probado con 14.2), u otro compilador de Fortran 2008.
- En Windows: `gfortran` de [MSYS2](https://www.msys2.org/) / MinGW-w64.

## Compilación

```sh
gfortran -std=f2008 -Wall -Wno-unused-dummy-argument -O2 paracaidas.f90 -o paracaidas
```

- `-std=f2008` exige que el código cumpla el estándar Fortran 2008.
- `-Wall` activa las advertencias.
- `-Wno-unused-dummy-argument` silencia un único aviso esperado: `DerivadaVelocidad` y
  `DerivadaPosicion` reciben `t` para respetar la forma $f(t, y)$ del método, aunque este sistema no
  dependa del tiempo. Con esta opción el programa compila sin advertencias.

El compilador también genera `caida_amortiguada.mod`, la interfaz compilada del módulo. Se puede
borrar y git la ignora.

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
`12 abc`, `2*80`, `1d3`), el programa lo rechaza y vuelve a preguntar. Si la entrada se termina antes
de tiempo, muestra un error y termina con código 1 (`gfortran` agrega la línea `STOP 1` en la salida
de errores).

## Organización del código

El archivo tiene dos unidades de programa:

1. **`module caida_amortiguada`**: las constantes y todos los subprogramas, agrupados por secciones
   (entrada, modelo físico, solución analítica, RK4, bisección, salida).
2. **`program paracaidas`**: el programa principal, que solo coordina las llamadas.

Cada módulo de los diagramas corresponde a un subprograma con el mismo nombre.

## Detalles propios de Fortran

- **Módulo en lugar de procedimientos internos.** Si los subprogramas estuvieran después del
  `contains` del programa principal, podrían ver sus variables por *host association*, y eso es
  equivalente a tener variables globales. Al ponerlos en un módulo, todo dato entra por parámetros.
- **Encapsulación.** El módulo es `private` por defecto y solo exporta (`public`) lo que el programa
  principal usa. `EsNumeroDecimal`, `LeerReal`, `PasoRK4`, las derivadas, las soluciones analíticas e `ImprimirFila`
  quedan ocultos.
- **`function` y `subroutine`.** Los módulos que devuelven un solo valor son `function` con cláusula
  `result`. Los que devuelven varios valores o solo imprimen son `subroutine` y se invocan con `call`.
- **Intención de los argumentos.** Todo argumento declara su `intent`: `intent(in)` para las entradas,
  `intent(out)` para las salidas (`SimularCaida`, `LeerDatos`) e `intent(inout)` para `x` y `v` en
  `PasoRK4`. El compilador verifica que se respeten.
- **Precisión.** `real64` (de `iso_fortran_env`) da la misma precisión que `double` en C. Todas las
  constantes literales llevan el sufijo `_dp` para no perder precisión.
- **`implicit none`** en el módulo y en el programa: toda variable debe declararse.
- **Constantes** con el atributo `parameter`.
- **Entrada robusta.** Se lee la línea como texto. Los tabuladores y demás caracteres de control se
  cambian por blancos (gfortran ya quita el `\r` de los fines de línea de Windows), y `adjustl` y
  `trim` quitan los blancos de los extremos. `EsNumeroDecimal` revisa la forma del texto y solo
  entonces se convierte con una lectura interna `read(linea, *, iostat=estado)`. La revisión previa
  es indispensable: la lectura con formato libre trata la coma, el blanco y `/` como separadores y
  `*` como factor de repetición, así que por sí sola toma `12,5` como 12, `12 abc` como 12 y `2*80`
  como 80. También acepta `1d3` y `1+3` como 1000. `flush` asegura que el mensaje se vea antes de
  esperar la respuesta.
- **Centinela en lugar de cortocircuito.** Fortran no garantiza que `a .and. b` deje de evaluar `b`
  cuando `a` es falso. Por eso `EsNumeroDecimal` no usa condiciones como `i <= n .and. texto(i:i)
  ...`: recibe el texto con un blanco al final (`trim(linea) // ' '`), y ese blanco detiene todos los
  recorridos sin salirse de la cadena.
- **Formato.** La columna `t` usa `f10.3`: con `f8.3`, los tiempos de 10 000 s o más (saltos de más
  de unos 22 km) salían como `********`. En el mensaje de dato inválido se usa `f5.3` y no `f0.3`,
  que imprime `.001` sin el cero inicial.
