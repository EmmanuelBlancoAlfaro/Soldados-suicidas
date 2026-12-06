# El programa como función matemática

El algoritmo de los [diagramas de Nassi-Shneiderman](../Diagramas/README.md), escrito como
una función en un libro de texto de matemáticas. Es el mismo en C, Pascal y Fortran (y en el
Proyecto 2, Haskell y Scheme): las cinco versiones calculan esta función.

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

**Correspondencia con los módulos:** $F_\beta$ es `Aceleracion` (junto con $dx/dt = v$), $\Phi_h$ es `PasoRK4`,
$h(\beta)$ es `CalcularPaso`, $T$ y $V$ son `SimularCaida`, $B$ es `BuscarBeta` y $P$ es el programa principal.
