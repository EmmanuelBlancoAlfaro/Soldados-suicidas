# Especificación técnica: caída amortiguada en paradigma funcional

Mismo algoritmo que el Proyecto 1 (C, Pascal, Fortran), escrito con funciones puras en
**Haskell** y **Scheme**. Las cinco versiones imprimen la misma salida para los mismos datos.

## 1. Modelo

Eje positivo hacia abajo, `W = (m_p + m_e)·g`, resistencia `R = β·v`:

$$\frac{W}{g}\frac{dv}{dt} = W - \beta v,\quad v(0)=0 \qquad\qquad \frac{dx}{dt} = v,\quad x(0)=0$$

Solución analítica (solo para comparar), con $\tau = W/(\beta g)$:

$$v(t) = \frac{W}{\beta}\left(1 - e^{-t/\tau}\right) \qquad x(t) = \frac{W}{\beta}\left(t + \tau e^{-t/\tau} - \tau\right)$$

## 2. El programa como función matemática

**Datos y constantes.** $m_p \in [0.001,\ 10^5]$ kg, $m_e \in [0,\ 10^5]$ kg,
$H \in [0.001,\ 10^5]$ m (100 km es el borde de la atmósfera), $g = 9.81$, $v^{*} = 8/3.6$ m/s,
$\varepsilon = 10^{-9}$, $W = (m_p + m_e)\,g$.

**Sistema.** Para $y = (x, v) \in \mathbb{R}^2$:

$$F_{\beta}(x, v) = \left(v,\; g - \frac{\beta g}{W}\,v\right)$$

**Paso de Runge-Kutta 4** de tamaño $h$:

$$\Phi_{h}(y) = y + \tfrac{1}{6}\,(k_1 + 2k_2 + 2k_3 + k_4)$$
$$k_1 = h F_\beta(y),\quad k_2 = h F_\beta\!\left(y + \tfrac{k_1}{2}\right),\quad k_3 = h F_\beta\!\left(y + \tfrac{k_2}{2}\right),\quad k_4 = h F_\beta(y + k_3)$$

**Tamaño de paso** (sale de los datos):

$$h(\beta) = \frac{1}{20}\,\min\!\left(\frac{W}{\beta g},\ \sqrt{\frac{2H}{g}}\right)$$

**Simulación.** $y_0 = (0, 0)$, $\;y_{n+1} = \Phi_h(y_n)$, $\;N = \min\{\,n : x_n \ge H\,\}$.
El último paso se acorta con el método de Newton ($dx/ds = v$) hasta terminar en el suelo:

$$s_0 = h, \qquad (x_k, v_k) = \Phi_{s_k}(y_{N-1}), \qquad s_{k+1} = s_k - \frac{x_k - H}{v_k}$$

hasta que $|x_k - H| \le 10^{-12} H$. Con ese último $s_k$:

$$T(\beta) = (N-1)\,h + s_k, \qquad V(\beta) = v_k$$

**Bisección** (el último punto medio probado):

$$
B(a, b, m) =
\begin{cases}
m & \text{si } b - a \le \varepsilon\, b \\[2pt]
B(m', b, m') & \text{si } V(m') > v^{*} \\[2pt]
B(a, m', m') & \text{en otro caso}
\end{cases}
\qquad m' = \frac{a+b}{2}
$$

**El programa:**

$$
P(m_p, m_e, H) =
\begin{cases}
\text{"no hace falta paracaídas"} & \text{si } \sqrt{2gH} \le v^{*} \\[2pt]
\big(\beta^{*},\ T(\beta^{*}),\ V(\beta^{*})\big),\quad \beta^{*} = B\!\left(0, \tfrac{W}{v^{*}}, \tfrac{W}{2v^{*}}\right) & \text{en otro caso}
\end{cases}
$$

$P(80, 50, 1500) = (573.8850,\ 675.2265,\ 2.2222)$.

**¿Por qué $[0, W/v^{*}]$?** La aceleración $g - (\beta g/W)v$ se anula en $v = W/\beta$, así que
la velocidad nunca supera $W/\beta$. Con $\beta = W/v^{*}$ se aterriza más lento que $v^{*}$, y con
$\beta \to 0$ (caída libre) más rápido. La raíz está en medio.

## 3. Diseño de módulos

Cada módulo tiene una sola responsabilidad (alto binding) y solo se comunica por parámetros y
valores de retorno (bajo coupling). Solo `Main` hace entrada/salida.

```
Main ──► Simulacion ──► RungeKutta
  │          │
  └──────────┴──────► Fisica
```

| Módulo | Contenido | Puro |
|---|---|---|
| `Fisica` | constantes, `pesoTotal`, `constanteTiempo`, `aceleracion`, solución exacta | sí |
| `RungeKutta` | `pasoRK4`: un paso para **cualquier** `f`, recibida como parámetro | sí |
| `Simulacion` | `sistema`, `calcularPaso`, `simularCaida`, `buscarBeta`, `muestrear` | sí |
| `Main` | `leerReal`, formato de resultados y tablas | no (E/S) |

### Firmas (Haskell)

```haskell
pesoTotal       :: Double -> Double -> Double                     -- mp me -> W
constanteTiempo :: Double -> Double -> Double                     -- W β -> τ
aceleracion     :: Double -> Double -> Double -> Double           -- W β v -> dv/dt
pasoRK4         :: (Estado -> Estado) -> Double -> Estado -> Estado  -- f h y -> Φh(y)
calcularPaso    :: Double -> Double -> Double -> Double           -- W β H -> h
simularCaida    :: Double -> Double -> Double -> (Double, Double) -- W β H -> (T, V)
buscarBeta      :: Double -> Double -> Double -> Double           -- W H v* -> β*
muestrear       :: Double -> Double -> Double -> Double -> Int -> [(Double, Estado)]
```

`type Estado = (Double, Double)` es el par `(x, v)`. En Scheme el estado es el par `(x . v)` y
las funciones tienen los mismos nombres con guiones (`paso-rk4`, `simular-caida`…).

## 4. Elementos del paradigma funcional

| Idea | Dónde se ve |
|---|---|
| Funciones puras | todo menos `Main`: mismo dato, mismo resultado, sin efectos |
| Funciones de orden superior | `pasoRK4` recibe la ecuación `f`; `sistema peso beta` devuelve una función |
| Recursión en vez de ciclos | `avanzar` (simulación) y `biseccion` son recursivas de cola |
| Sin variables que cambian | cada paso crea un estado nuevo; nada se modifica |
| Evaluación perezosa (Haskell) | `muestrear` usa `iterate`, una lista infinita de la que solo se calcula lo que se usa |
| Clausuras (Scheme) | `(sistema peso beta)` devuelve una `lambda` que recuerda `peso` y `beta` |

**Detalle de Haskell:** en `avanzar !t …` el `!` (BangPatterns) evalúa `t` en cada vuelta. Sin él,
la pereza acumularía miles de sumas `t + h` pendientes.

**Detalle de Scheme:** el formato del número se revisa con una expresión regular,
`^-?[0-9]+(\.[0-9]+)?$` (`string-match`); en Haskell, con `span isDigit`. Así las dos versiones
(y las del Proyecto 1) aceptan exactamente los mismos datos.

## 5. Verificación

- `make test`: 24 pruebas por lenguaje (física, RK4 y simulación). Comprueban, entre otras cosas,
  que RK4 coincide con la solución exacta (error < 10⁻⁶), que el aterrizaje ocurre en `x = H`
  (también en un salto de 0.3 m, todavía acelerando), que se aterriza a 8 km/h desde 1 500 m,
  800 m, 5 m y 0.5 m, y que para 0.5 m β = 390.1307, el valor de la solución exacta.
- La salida de Haskell y Scheme se comparó con la de C, Pascal y Fortran con `diff` en 12 casos
  (enunciado, saltos cortos, datos mal escritos como `80,5` o `.5`, límites del rango, líneas de
  200 dígitos, tabuladores): es idéntica.

## Referencias

- [Spiegel83] Spiegel, M. *Ecuaciones Diferenciales Aplicadas*. Prentice-Hall, 1983, pp. 76-78.
- [Burden85] Burden, R.; Faires, J. D. *Análisis Numérico*. Grupo Editorial Iberoamérica, 1985, p. 248.
