# Soldados-suicidas

Proyecto Programado 1 — Paradigma imperativo/procedimental
IC4700 Lenguajes de Programación · Segundo Semestre 2026 · Grupo 2

Diseño de un algoritmo, mediante programación estructurada, que resuelve numéricamente una ecuación
diferencial ordinaria (la caída amortiguada de un paracaidista) y su implementación en tres lenguajes
imperativos/procedimentales: C, Pascal y Fortran.

Integrantes: 
- Sebastian Andres Chaves Rojas
- Emmanuel Blanco Alfaro
- Cristian Jose Borbon Martinez

---

## Tabla de contenidos

1. [El problema](#1-el-problema)
2. [Modelo matemático](#2-modelo-matemático)
3. [Forma 1: solución analítica](#3-forma-1-solución-analítica)
4. [Forma 2: solución numérica (Runge-Kutta de cuarto orden)](#4-forma-2-solución-numérica-runge-kutta-de-cuarto-orden)
5. [Técnica computacional: búsqueda de β](#5-técnica-computacional-búsqueda-de-β)
6. [Diseño estructurado del algoritmo](#6-diseño-estructurado-del-algoritmo)
7. [Estructura del repositorio](#7-estructura-del-repositorio)
8. [Compilación y ejecución](#8-compilación-y-ejecución)
9. [Resultados](#9-resultados)
10. [Referencias](#10-referencias)

---

## 1. El problema

Un paracaidista cae verticalmente desde el reposo, con el paracaídas ya abierto (salto de línea
estática). El peso combinado del paracaidista y su equipo es $W$. El aire ejerce una fuerza de
resistencia proporcional a la velocidad, $R = \beta v$.

Se debe obtener:

- la velocidad del paracaidista en función del tiempo, $v(t)$;
- la distancia recorrida en función del tiempo, $x(t)$;
- el valor de la constante $\beta$ del paracaídas que garantiza un aterrizaje seguro.

Pregunta de investigación: encontrar, *mediante el algoritmo*, el valor de $\beta$ tal que una persona
de 80 kg con un equipo de 50 kg, que salta desde 1 500 m, llegue al suelo a aproximadamente
8 km/h.

El programa recibe tres parámetros del usuario:

| Parámetro               | Unidad | Valores aceptados |
|-------------------------|--------|-------------------|
| Peso del paracaidista   | kg     | 0.001 a 100 000   |
| Peso de la impedimenta  | kg     | 0.001 a 100 000   |
| Altura de salto         | m      | 0.001 a 100 000   |

Los pesos se dan en kilogramos (masa), como en el enunciado; el programa calcula el peso en newtons,
$W = (m_p + m_e)\,g$. Los límites de los datos dejan fuera valores sin sentido físico (masas de
microgramos, alturas fuera de la atmósfera) que además provocarían desbordes o simulaciones
interminables.

## 2. Modelo matemático

Se toma el punto de salto $A$ como origen y el eje positivo hacia abajo. Actúan dos fuerzas: el peso
$W$ (hacia abajo) y la resistencia $R = \beta v$ (hacia arriba). Por la segunda ley de Newton, con
$m = W/g$:

$$
\frac{W}{g}\,\frac{dv}{dt} = W - \beta v, \qquad v(0) = 0
$$

y, como la distancia es la integral de la velocidad:

$$
\frac{dx}{dt} = v, \qquad x(0) = 0
$$

## 3. Forma 1: solución analítica

La ecuación es de variables separables. Integrando y aplicando $v(0)=0$ se obtiene:

$$
v(t) = \frac{W}{\beta}\left(1 - e^{-\beta g t / W}\right)
$$

Integrando de nuevo con $x(0)=0$:

$$
x(t) = \frac{W}{\beta}\left(t + \frac{W}{\beta g}\,e^{-\beta g t / W} - \frac{W}{\beta g}\right)
$$

Cuando $t \to \infty$, la velocidad tiende a la velocidad límite $v_L = W/\beta$.

En los programas, esta solución se usa como referencia para medir el error de la solución numérica.

## 4. Forma 2: solución numérica (Runge-Kutta de cuarto orden)

En problemas reales casi nunca se dispone de la solución analítica, así que se calculan los valores de la
solución directamente a partir de la ecuación. Para un problema $y' = f(t, y)$, $y(a) = \alpha$, con
paso $h$, el método RK4 es:

$$
\begin{aligned}
w_0 &= \alpha \\
k_1 &= h\,f(t_i,\ w_i) \\
k_2 &= h\,f\!\left(t_i + \tfrac{h}{2},\ w_i + \tfrac{1}{2}k_1\right) \\
k_3 &= h\,f\!\left(t_i + \tfrac{h}{2},\ w_i + \tfrac{1}{2}k_2\right) \\
k_4 &= h\,f(t_{i+1},\ w_i + k_3) \\
w_{i+1} &= w_i + \tfrac{1}{6}(k_1 + 2k_2 + 2k_3 + k_4)
\end{aligned}
$$

> Nota: el enunciado indica $i = 1, 2, \dots, N-1$, pero para generar los $N+1$ puntos
> $w_0, \dots, w_N$ el índice debe recorrer $i = 0, 1, \dots, N-1$ (así aparece en [Burden85]).

### Adaptación al problema

Se resuelve el sistema de dos ecuaciones acopladas, aplicando RK4 a ambas en el mismo paso:

$$
\frac{dv}{dt} = f_v(t, v) = g - \frac{\beta g}{W}\,v
\qquad\qquad
\frac{dx}{dt} = f_x(t, v) = v
$$

Así no se usa la fórmula analítica de $v(t)$ para calcular $x(t)$: ambas magnitudes salen
exclusivamente del método numérico.

Detalles de la implementación:

- Intervalo de integración. No se conoce de antemano el tiempo de llegada $b$, así que se integra con
  un paso $h$ fijo mientras $x < H$ (altura de salto). $N$ es el número de pasos que se dieron.
- Instante del aterrizaje. El último paso termina más allá del suelo ($x \ge H$). Ese paso se repite
  desde el punto anterior con un paso $s$ más corto, que se corrige con el método de Newton
  ($s \leftarrow s - (x - H)/v$, porque $dx/ds = v$) hasta que el paso termina en $x = H$ (con
  error relativo menor que $10^{-12}$). Así el tiempo y la velocidad de aterrizaje tienen la misma
  precisión que el resto de la integración RK4. Como $x$ crece y es convexa, Newton converge desde
  $s = h$ en pocas iteraciones.
  - No se usa interpolación lineal entre los dos últimos puntos: la cuerda de una curva convexa
    cruza $H$ antes de tiempo y subestima la velocidad en un error de orden $a^2h^2/(8v)$. En saltos
    cortos, donde el paracaidista aún acelera, eso daba β con un error de hasta 3 %.
- Elección del paso. La constante de tiempo del sistema es $\tau = W/(\beta g)$. Si $h$ es grande
  comparado con $\tau$, RK4 se vuelve inestable. Se usa $h = \min(0.01,\ \tau/20)$. El tope de
  0.01 s asegura al menos unos 20 pasos aun en las caídas más cortas que necesitan paracaídas
  (≈ 0.23 s).

## 5. Técnica computacional: búsqueda de β

La velocidad con la que se llega al suelo disminuye al aumentar β. Encontrar el β buscado equivale
entonces a resolver la ecuación

$$
F(\beta) = v_{aterrizaje}(\beta) - v_{objetivo} = 0
$$

donde la velocidad objetivo es 8 km/h ≈ 2.2222 m/s.

Para resolverla se usa el método de bisección:

1. Intervalo inicial: `[0, W / v_objetivo]`. La propia ecuación diferencial da la cota superior:
   la aceleración $g - (\beta g/W)\,v$ se anula en $v = W/\beta$, así que la velocidad nunca llega
   a superar $W/\beta$. Con $\beta = W/v_{objetivo}$ se aterriza, por lo tanto, a menos de la
   velocidad objetivo ($F < 0$). En el otro extremo, con β → 0 (caída libre) se llega a más de la
   velocidad objetivo ($F > 0$; el caso contrario se descarta antes, ver abajo).
2. Bisecar: en cada iteración simular la caída con RK4 usando el punto medio `beta_medio`, y quedarse
   con la mitad del intervalo donde cambia el signo de F.
3. Detener cuando el ancho del intervalo es menor que `1e-9 · beta_sup`. La tolerancia es
   relativa, así que funciona igual para cualquier escala de β; con una tolerancia absoluta, un β
   muy grande nunca se podría bisecar hasta ese ancho (por la precisión finita de los números
   reales) y un β muy pequeño quedaría sin cifras significativas.

Cada evaluación de F(β) corresponde a una simulación completa del salto, hecha con RK4. Como el
intervalo inicial ya contiene la raíz y su ancho relativo se reduce a la mitad en cada iteración,
siempre se hacen unas 30 iteraciones, sin importar los datos.

### Caso sin paracaídas

Si la altura es tan pequeña que aun en caída libre se llega al suelo a 8 km/h o menos
($\sqrt{2gH} \le v_{objetivo}$, es decir $H \lesssim 0.25$ m), F(β) es negativa para todo β > 0 y no
hay raíz. El programa principal detecta ese caso antes de buscar β y lo informa.

### Valor de referencia esperado

Desde 1 500 m el paracaidista alcanza la velocidad límite mucho antes de aterrizar (τ ≈ 0.23 s, contra
≈ 675 s de caída). Por eso el resultado debe coincidir con la fórmula de la velocidad límite despejada
para β:

$$
\beta \approx \frac{W}{v_{objetivo}} = \frac{130 \cdot 9.81}{2.2222} \approx 573.885
$$

Las unidades de β son N·s/m, equivalentes a kg/s.

Las tres implementaciones reproducen este valor: β = 573.8850 N·s/m y tiempo de caída 675.2265 s,
con 30 iteraciones de bisección sobre el intervalo inicial [0, 573.885] (ver [Resultados](#9-resultados)).
El resultado coincide en todas sus cifras con el β que se obtiene resolviendo la misma condición
con la solución analítica.

## 6. Diseño estructurado del algoritmo

Los tres programas siguen el mismo diseño, definido en los diagramas de Nassi-Shneiderman de
[`Diagramas/`](Diagramas/) (un diagrama por módulo). Cada módulo hace una sola cosa (cohesión / binding
funcional) y se comunica solo por parámetros (acoplamiento / coupling de datos). No hay variables
globales: solo constantes con nombre ($g$, velocidad objetivo, tolerancia, paso máximo, etc.).

| Módulo                | Entradas                         | Salidas                             | Responsabilidad                                          |
|-----------------------|----------------------------------|-------------------------------------|----------------------------------------------------------|
| Programa principal    | —                                | —                                   | Coordinar: leer → calcular W → buscar β → reportar       |
| `LeerDatos`           | —                                | masa paracaidista, masa equipo, $H$ | Pedir los tres parámetros del salto                      |
| `LeerReal`            | mensaje                          | valor                               | Leer un número real; repetir hasta que sea válido y esté entre 0.001 y 100 000 |
| `EsNumeroDecimal`     | texto                            | verdadero / falso                   | Revisar que el texto tenga la forma de un número decimal |
| `CalcularPeso`        | masas                            | $W$                                 | $W = (m_p + m_e)\,g$                                     |
| `BuscarBeta`          | $W, H, v_{objetivo}$             | $\beta$                             | Bisecar $[0, W/v_{objetivo}]$ usando `SimularCaida`      |
| `SimularCaida`        | $W, \beta, H$                    | $t_{aterrizaje}, v_{aterrizaje}$    | Iterar `PasoRK4` mientras $x < H$ y acortar el último paso (Newton) hasta $x = H$ |
| `CalcularPaso`        | $W, \beta$                       | $h$                                 | $h = \min(0.01,\ \tau/20)$                               |
| `ConstanteTiempo`     | $W, \beta$                       | $\tau$                              | $\tau = W/(\beta g)$                                      |
| `PasoRK4`             | $t, h, W, \beta$; $x, v$ (e/s)   | $x_{i+1}, v_{i+1}$                  | Avanzar un paso de Runge-Kutta 4 en el sistema           |
| `DerivadaVelocidad`   | $t, v, W, \beta$                 | $dv/dt$                             | Evaluar $f_v$                                            |
| `DerivadaPosicion`    | $t, v$                           | $dx/dt$                             | Evaluar $f_x$                                            |
| `ImprimirResultados`  | $W, \beta, t_{aterrizaje}, v_{aterrizaje}$ | — (pantalla)             | Resumen del salto con el β encontrado                    |
| `ImprimirTabla`       | título, $W, \beta, t_{final}$    | — (pantalla)                        | Tabla RK4 contra solución analítica de 0 a $t_{final}$   |
| `ImprimirFila`        | $t, x, v, W, \beta$              | — (pantalla)                        | Una fila: $t$, $v$, $v_{exacta}$, error, $x$, $x_{exacta}$, error |
| `VelocidadAnalitica`  | $t, W, \beta$                    | $v(t)$                              | Solución exacta (forma 1)                                |
| `DistanciaAnalitica`  | $t, W, \beta$                    | $x(t)$                              | Solución exacta (forma 1)                                |

Los módulos de derivada reciben $t$ aunque este sistema no dependa explícitamente del tiempo
(es autónomo): así `PasoRK4` es una traducción directa de la forma general $y' = f(t, y)$ del método.

Flujo general:

```
Programa principal
 ├─ LeerDatos ──► LeerReal ──► EsNumeroDecimal
 ├─ CalcularPeso
 ├─ BuscarBeta ──► SimularCaida ──► CalcularPaso ──► ConstanteTiempo
 │                              └─► PasoRK4 ──► DerivadaVelocidad / DerivadaPosicion
 ├─ SimularCaida (con el β encontrado: tiempo y velocidad de aterrizaje)
 ├─ ImprimirResultados
 └─ ImprimirTabla (dos veces: fase inicial de 5τ y caída completa)
     ├─ CalcularPaso, PasoRK4
     └─ ImprimirFila ──► VelocidadAnalitica / DistanciaAnalitica ──► ConstanteTiempo
```

### Validación de los datos

Cada lenguaje trae su propia función para convertir texto en número (`strtod` en C, `Val` en Pascal,
la lectura con formato libre en Fortran), y cada una acepta cosas distintas: `strtod` acepta
hexadecimal (`0x10` = 16), `Val` acepta `1e+` como 1, y la lectura de Fortran toma `12,5` como 12,
`12 abc` como 12 y `2*80` como 80 (factor de repetición). Si el diseño delegara la validación en
esas funciones, las tres versiones no harían lo mismo con los mismos datos.

Por eso el diseño incluye su propio módulo, `EsNumeroDecimal`, que acepta exactamente la forma

```
[signo] dígitos [. dígitos] [(e | E) [signo] dígitos]      con al menos un dígito en la mantisa
```

después de quitar los espacios del inicio y del final. Por ejemplo, se aceptan `80`, `+80`, `.5`,
`5.`, `1.5e3` y `1E-2`. Se rechazan `12,5`, `12 5`, `1e`, `1e+`, `0x10`, `inf`, `nan`, `1d3` y
`2*80`. Solo si el texto pasa esa revisión se convierte con la función del lenguaje, y luego se
revisa que el valor esté entre 0.001 y 100 000. Ante un dato inválido el programa explica el rango
y vuelve a preguntar. Si la entrada se acaba antes de tiempo, termina con código 1.

`EsNumeroDecimal` recorre el texto con un índice y se detiene en el primer carácter que no encaja.
El texto lleva al final un centinela (un carácter que no puede ser parte del número: el `'\0'` en
C y un espacio en Pascal y Fortran), así que ningún recorrido se sale del texto y no hace falta
evaluar condiciones en cortocircuito, algo que Fortran no garantiza.

Correspondencia de los parámetros de salida entre los lenguajes:

| Concepto             | C                       | Pascal                  | Fortran                    |
|----------------------|-------------------------|-------------------------|----------------------------|
| Parámetro de salida  | puntero (`double *v`)   | `var v: real`           | `intent(out)`              |
| Parámetro de entrada | por valor               | por valor / `const`     | `intent(in)`               |
| Módulo que retorna   | función                 | `function`              | `function`                 |
| Módulo sin retorno   | función `void`          | `procedure`             | `subroutine`               |

## 7. Estructura del repositorio

```
Soldados-suicidas/
├── README.md                    ← explicación general (este archivo)
├── Diagramas/                   ← diagramas de Nassi-Shneiderman, independientes del lenguaje
│   ├── README.md                ← notación e índice de los diagramas
│   ├── 01-programa-principal.svg … 17-DistanciaAnalitica.svg
│   └── diagramas-nassi-shneiderman.pdf   ← los 17 diagramas en un solo documento
├── C/
│   ├── README.md
│   └── paracaidas.c
├── Pascal/
│   ├── README.md
│   └── paracaidas.pas
└── Fortran/
    ├── README.md
    └── paracaidas.f90
```

Cada carpeta de lenguaje tiene su propio `README.md`, que explica los detalles de esa implementación.

## 8. Compilación y ejecución

Desde la carpeta de cada lenguaje:

| Lenguaje | Compilador                | Comando                                                                                      |
|----------|---------------------------|----------------------------------------------------------------------------------------------|
| C        | GCC (C99)                 | `gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm`                             |
| Pascal   | Free Pascal 3.x           | `fpc -O2 paracaidas.pas`                                                                     |
| Fortran  | GNU Fortran (Fortran 2008)| `gfortran -std=f2008 -Wall -Wno-unused-dummy-argument -O2 paracaidas.f90 -o paracaidas`     |

Los tres compilan sin advertencias con esos comandos. Luego se ejecuta `./paracaidas` (o
`paracaidas.exe` en Windows) y se escriben los tres datos que pide el programa. También se le pueden
pasar por la entrada estándar:

```sh
printf '80\n50\n1500\n' | ./paracaidas
```

Las instrucciones específicas están en el README de cada carpeta.

## 9. Resultados

Respuesta a la pregunta de investigación (80 kg + 50 kg, 1 500 m, 8 km/h). Las tres versiones
imprimen exactamente los mismos valores:

```
Resultados
  Peso combinado W              :    1275.3000 N
  Velocidad objetivo            :       2.2222 m/s (8.0000 km/h)
  Constante del paracaidas beta :     573.8850 N*s/m
  Velocidad limite W/beta       :       2.2222 m/s (8.0000 km/h)
  Tiempo de caida               :     675.2265 s
  Velocidad de aterrizaje (RK4) :       2.2222 m/s (8.0000 km/h)
```

**El paracaídas debe tener β ≈ 573.885 N·s/m (kg/s).**

Después del resumen, cada programa imprime dos tablas que comparan RK4 con la solución analítica:
la fase inicial (los primeros 5τ ≈ 1.13 s, donde la velocidad cambia) y la caída completa. Extracto de
la fase inicial:

```
     t (s)       v RK4    v exacta     error       x RK4    x exacta     error
                 (m/s)       (m/s)                   (m)         (m)
     0.000    0.000000    0.000000  0.00E+00      0.0000      0.0000  0.00E+00
     0.057    0.491554    0.491554  1.13E-08      0.0145      0.0145  2.55E-09
     0.113    0.874376    0.874376  1.75E-08      0.0536      0.0536  3.97E-09
     0.227    1.404712    1.404712  2.13E-08      0.1852      0.1852  4.82E-09
     0.566    2.039811    2.039811  1.19E-08      0.7964      0.7964  2.69E-09
     1.133    2.207249    2.207249  1.95E-09      2.0170      2.0170  4.41E-10
```

El error de RK4 se mantiene por debajo de $3 \times 10^{-8}$ m/s en la velocidad y de
$5 \times 10^{-9}$ m en la distancia durante toda la caída.

Otras corridas usadas para comprobar que las tres versiones coinciden:

| Paracaidista | Equipo | Altura   | β (N·s/m) | Tiempo de caída | Velocidad límite W/β | Observación                                  |
|--------------|--------|----------|-----------|-----------------|----------------------|----------------------------------------------|
| 80 kg        | 50 kg  | 1 500 m  | 573.8850  | 675.2265 s      | 8.0000 km/h          | Pregunta de investigación                    |
| 70 kg        | 20 kg  | 10 000 m | 397.3050  | 4 500.2265 s    | 8.0000 km/h          | Salto muy alto                               |
| 60 kg        | 15 kg  | 800 m    | 331.0875  | 360.2265 s      | 8.0000 km/h          |                                              |
| 100 kg       | 0.5 kg | 3 m      | 443.2307  | 1.5752 s        | 8.0077 km/h          | Aterriza antes de llegar a la velocidad límite |
| 80 kg        | 50 kg  | 0.3 m    | 135.5398  | 0.2584 s        | 33.8726 km/h         | Caída muy corta, lejos de la velocidad límite |
| 80 kg        | 50 kg  | 0.2 m    | —         | —               | —                    | En caída libre llega a 7.13 km/h: no hace falta β |

En todos los casos con paracaídas la velocidad de aterrizaje calculada es 8.0000 km/h, y cada β
coincide en todas sus cifras con el que se obtiene de la solución analítica.

En las corridas cortas β ya no es $W/v_{objetivo}$, porque el paracaidista llega al suelo antes de
alcanzar la velocidad límite; ahí es donde la simulación numérica es indispensable.

### Comprobación de las tres versiones

Las tres versiones imprimen exactamente la misma salida, byte por byte, en una batería de más de 30
corridas. La batería incluye los casos de la tabla, datos mal escritos (`abc`, `12,5`, `12 abc`,
`0x10`, `1e400`, `2*80`, tabuladores, fin de línea de Windows), datos fuera de rango, fin de
entrada anticipado y los extremos del rango (0.001 y 100 000). La validación también se probó con
400 textos generados al azar: las tres versiones aceptan y rechazan exactamente los mismos, de
acuerdo con la forma descrita en [Validación de los datos](#validación-de-los-datos). El caso más
lento (100 000 kg, 100 000 kg y 100 000 m) tarda entre 4 y 5 s; la pregunta de investigación, menos de 0.1 s.

Para que la salida sea idéntica, cada versión fija algunos detalles que cada compilador resuelve a su
manera (constantes `Double` en Pascal, formato `2.35E-08` en las tres, margen de redondeo al calcular
los pasos por fila de la tabla). Están explicados en el README de cada carpeta.

Cuando β es muy pequeño (alturas apenas mayores que 0.25 m), τ es enorme y la fórmula analítica de
$x(t)$ pierde cifras al restar números casi iguales ($t + \tau e^{-t/\tau} - \tau$). En ese caso la
columna de error de $x$ muestra unos $10^{-7}$ m, que vienen de la fórmula y no de RK4.

## 10. Referencias

- [Spiegel83] Spiegel, Murray. *Ecuaciones Diferenciales Aplicadas*. México DF: Prentice-Hall, 1983,
  pp. 76-78. (Planteamiento del modelo.)
- [Burden85] Burden, Richard L.; J. Douglas Faires. *Análisis Numérico*. México DF: Grupo Editorial
  Iberoamérica, 1985, p. 248. (Método de Runge-Kutta de cuarto orden.)

## Integrantes

| Nombre                    | Carné      |
|---------------------------|------------|
| Sebastian Chaves Rojas    | 2025121975 |
| Emmanuel Blanco Alfaro    | 2025077600 |
| Cristian Borbón Martinez  | 2025092314 |
