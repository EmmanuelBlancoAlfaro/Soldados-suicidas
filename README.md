# Soldados-suicidas

**Proyecto Programado 1 — Paradigma imperativo/procedimental**
IC4700 Lenguajes de Programación · Segundo Semestre 2026 · Grupo 2

Diseño de un algoritmo, mediante **programación estructurada**, que resuelve numéricamente una ecuación
diferencial ordinaria (la caída amortiguada de un paracaidista) y su implementación en tres lenguajes
imperativos/procedimentales: **C**, **Pascal** y **Fortran**.

Integrantes: 
- Sebastian Andres Chaves Rojas
- Emmanuel Blanco Alfaro
- Crisitan Jose Borbon Martinez 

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
9. [Referencias](#9-referencias)

---

## 1. El problema

Un paracaidista cae verticalmente **desde el reposo**, con el paracaídas **ya abierto** (salto de línea
estática). El peso combinado del paracaidista y su equipo es $W$. El aire ejerce una fuerza de
resistencia proporcional a la velocidad, $R = \beta v$.

Se debe obtener:

- la velocidad del paracaidista en función del tiempo, $v(t)$;
- la distancia recorrida en función del tiempo, $x(t)$;
- el valor de la constante $\beta$ del paracaídas que garantiza un aterrizaje seguro.

**Pregunta de investigación:** encontrar, *mediante el algoritmo*, el valor de $\beta$ tal que una persona
de **80 kg** con un equipo de **50 kg**, que salta desde **1 500 m**, llegue al suelo a aproximadamente
**8 km/h**.

El programa recibe tres parámetros del usuario:

| Parámetro               | Unidad |
|-------------------------|--------|
| Peso del paracaidista   | kg     |
| Peso de la impedimenta  | kg     |
| Altura de salto         | m      |

> En lenguaje cotidiano el "peso" se da en kg, pero en el modelo $W$ es una **fuerza**. Por eso el
> programa convierte: $W = (m_{paracaidista} + m_{equipo}) \cdot g$, con $g = 9.81\ \text{m/s}^2$.

## 2. Modelo matemático

Se toma el punto de salto $A$ como origen y el eje positivo **hacia abajo**. Actúan dos fuerzas: el peso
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

Cuando $t \to \infty$, la velocidad tiende a la **velocidad límite** $v_L = W/\beta$.

En los programas, esta solución se usa como **referencia** para medir el error de la solución numérica.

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

> **Nota:** el enunciado indica $i = 1, 2, \dots, N-1$, pero para generar los $N+1$ puntos
> $w_0, \dots, w_N$ el índice debe recorrer $i = 0, 1, \dots, N-1$ (así aparece en [Burden85]).

### Adaptación al problema

Se resuelve el **sistema** de dos ecuaciones acopladas, aplicando RK4 a ambas en el mismo paso:

$$
\frac{dv}{dt} = f_v(t, v) = g - \frac{\beta g}{W}\,v
\qquad\qquad
\frac{dx}{dt} = f_x(t, v) = v
$$

Así **no** se usa la fórmula analítica de $v(t)$ para calcular $x(t)$: ambas magnitudes salen
exclusivamente del método numérico.

Detalles de la implementación:

- **Intervalo de integración.** No se conoce de antemano el tiempo de llegada $b$, así que se integra con
  un paso $h$ fijo **mientras** $x < H$ (altura de salto). $N$ es el número de pasos que se dieron.
- **Instante del aterrizaje.** En el último paso $x$ pasa de estar por debajo de $H$ a superarlo. La
  velocidad de aterrizaje se obtiene por interpolación lineal entre esos dos puntos.
- **Elección del paso.** La constante de tiempo del sistema es $\tau = W/(\beta g)$. Si $h$ es grande
  comparado con $\tau$, RK4 se vuelve inestable. Se usa $h = \min(0.05,\ \tau/20)$.

## 5. Técnica computacional: búsqueda de β

La velocidad de aterrizaje $v_{aterrizaje}(\beta)$ **disminuye** al aumentar $\beta$. Encontrar el
$\beta$ buscado equivale entonces a resolver

$$
F(\beta) = v_{aterrizaje}(\beta) - v_{objetivo} = 0, \qquad v_{objetivo} = 8\ \text{km/h} \approx 2.2222\ \text{m/s}
$$

Para resolverla se usa el **método de bisección**:

1. **Acotar:** empezar con $\beta = 1$ e irlo duplicando hasta que la velocidad de aterrizaje sea menor
   que la objetivo. Así se obtiene un intervalo $[\beta_{inf}, \beta_{sup}]$ que contiene la raíz.
2. **Bisecar:** en cada iteración simular la caída con RK4 usando $\beta_{medio}$, y quedarse con la mitad
   del intervalo donde cambia el signo de $F$.
3. **Detener** cuando $\beta_{sup} - \beta_{inf} < 10^{-6}$.

Cada evaluación de $F(\beta)$ corresponde a una simulación completa del salto, hecha con RK4.

### Valor de referencia esperado

Desde 1 500 m el paracaidista alcanza la velocidad límite mucho antes de aterrizar ($\tau \approx 0.23$ s
contra $\approx 675$ s de caída). Por eso el resultado debe coincidir con $\beta \approx W / v_{objetivo}$:

$$
\beta \approx \frac{130 \cdot 9.81}{2.2222} \approx 573.885\ \text{N·s/m (kg/s)}
$$

Un prototipo del algoritmo confirmó este valor: $\beta = 573.885$, tiempo de caída $\approx 675.2$ s y
29 iteraciones de bisección. Cualquiera de las tres implementaciones debe reproducir este resultado.

## 6. Diseño estructurado del algoritmo

Los tres programas siguen **el mismo diseño**, definido en los diagramas de Nassi-Shneiderman de
[`Diagramas/`](Diagramas/). Cada módulo hace una sola cosa (**cohesión / binding funcional**) y se comunica
solo por parámetros (**acoplamiento / coupling de datos**). No hay variables globales: solo constantes
($g$, velocidad objetivo, tolerancia).

| Módulo                | Entradas                       | Salidas                             | Responsabilidad                                         |
|-----------------------|--------------------------------|-------------------------------------|---------------------------------------------------------|
| `LeerDatos`           | —                              | masa paracaidista, masa equipo, $H$ | Pedir y validar (> 0) los tres parámetros del usuario   |
| `CalcularPeso`        | masas                          | $W$                                 | $W = (m_p + m_e)\,g$                                    |
| `DerivadaVelocidad`   | $t, v, W, \beta$               | $dv/dt$                             | Evaluar $f_v$                                           |
| `DerivadaPosicion`    | $t, v$                         | $dx/dt$                             | Evaluar $f_x$                                           |
| `PasoRK4`             | $t, x, v, h, W, \beta$         | $x_{i+1}, v_{i+1}$                  | Avanzar un paso de Runge-Kutta 4 en el sistema          |
| `SimularCaida`        | $W, \beta, H$                  | $t_{aterrizaje}, v_{aterrizaje}$    | Iterar `PasoRK4` mientras $x < H$ e interpolar al final |
| `BuscarBeta`          | $W, H, v_{objetivo}$           | $\beta$                             | Acotar y bisecar usando `SimularCaida`                  |
| `VelocidadAnalitica`  | $t, W, \beta$                  | $v(t)$                              | Solución exacta (forma 1)                               |
| `DistanciaAnalitica`  | $t, W, \beta$                  | $x(t)$                              | Solución exacta (forma 1)                               |
| `ImprimirTabla`       | $W, \beta, H$                  | — (salida en pantalla)              | Tabla $t$, $v_{RK4}$, $v_{exacta}$, $x_{RK4}$, $x_{exacta}$, error |
| Programa principal    | —                              | —                                   | Coordinar: leer → calcular W → buscar β → reportar      |

Flujo general:

```
Programa principal
 ├─ LeerDatos
 ├─ CalcularPeso
 ├─ BuscarBeta ──► SimularCaida ──► PasoRK4 ──► DerivadaVelocidad / DerivadaPosicion
 ├─ SimularCaida (con el β encontrado: tiempo y velocidad de aterrizaje)
 └─ ImprimirTabla ──► PasoRK4, VelocidadAnalitica, DistanciaAnalitica
```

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
├── README.md          ← explicación general (este archivo)
├── Diagramas/         ← diagramas de Nassi-Shneiderman, independientes del lenguaje
├── C/                 ← implementación en C      + README.md propio
├── Pascal/            ← implementación en Pascal + README.md propio
└── Fortran/           ← implementación en Fortran + README.md propio
```

Cada carpeta de lenguaje tiene su propio `README.md`, que explica los detalles de esa implementación.

## 8. Compilación y ejecución

| Lenguaje | Compilador          | Comando                                                          |
|----------|---------------------|------------------------------------------------------------------|
| C        | GCC (MinGW / MSYS2) | `gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm` |
| Pascal   | Free Pascal         | `fpc paracaidas.pas`                                             |
| Fortran  | GNU Fortran         | `gfortran -std=f2008 -Wall -O2 paracaidas.f90 -o paracaidas`     |

Las instrucciones específicas están en el README de cada carpeta.

## 9. Referencias

- **[Spiegel83]** Spiegel, Murray. *Ecuaciones Diferenciales Aplicadas*. México DF: Prentice-Hall, 1983,
  pp. 76-78. (Planteamiento del modelo.)
- **[Burden85]** Burden, Richard L.; J. Douglas Faires. *Análisis Numérico*. México DF: Grupo Editorial
  Iberoamérica, 1985, p. 248. (Método de Runge-Kutta de cuarto orden.)
