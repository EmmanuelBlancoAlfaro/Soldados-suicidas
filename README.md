# Soldados-suicidas: caída amortiguada de un paracaidista

IC4700 Lenguajes de Programación · II Semestre 2026 · Grupo 2

Este repositorio contiene los **dos proyectos programados**, que resuelven el mismo problema:

| Proyecto | Paradigma | Lenguajes | Dónde está |
|---|---|---|---|
| **1** | Imperativo/procedimental | C, Pascal y Fortran | la raíz del repositorio (este README) |
| **2** | Funcional | Haskell y Scheme | [`Paradigma-funcional/`](Paradigma-funcional/README.md) |

Cada proyecto tiene su propio código, diagramas, nota técnica y lista de prompts.
Lo que sigue describe el **Proyecto 1**, hecho con programación estructurada.

## 1. El problema

Un paracaidista cae desde el reposo con el paracaídas abierto. El aire lo frena con una fuerza
proporcional a la velocidad, `R = β·v`. Se pide:

1. la velocidad en función del tiempo, `v(t)`;
2. la distancia recorrida en función del tiempo, `x(t)`;
3. el valor de `β` para aterrizar a unos **8 km/h** (caso: 80 kg + 50 kg de equipo, desde 1 500 m).

El programa recibe **tres datos**, escritos como decimales simples (`80`, `0.5`, `1500.25`):

| Dato | Rango aceptado | Por qué |
|---|---|---|
| Masa del paracaidista | 0.001 a 100 000 kg | debe haber alguien que caiga |
| Masa de la impedimenta | 0 a 100 000 kg | se puede saltar sin equipo |
| Altura del salto | 0.001 a 100 000 m | 100 km es el borde de la atmósfera: más arriba no hay aire que frene y el modelo `R = β·v` deja de valer |

Si un dato está mal escrito (`80,5`, `abc`) o fuera de rango, el programa lo vuelve a pedir.

## 2. Modelo matemático

Con el eje positivo hacia abajo y `W = (m_p + m_e)·g`, la segunda ley de Newton da:

$$\frac{W}{g}\frac{dv}{dt} = W - \beta v,\quad v(0)=0 \qquad\qquad \frac{dx}{dt} = v,\quad x(0)=0$$

**Solución analítica** (se usa solo para comparar), con $\tau = W/(\beta g)$:

$$v(t) = \frac{W}{\beta}\left(1 - e^{-t/\tau}\right) \qquad x(t) = \frac{W}{\beta}\left(t + \tau e^{-t/\tau} - \tau\right)$$

## 3. Algoritmo

| Parte | Qué hace |
|---|---|
| **RK4** | Avanza el sistema `(x, v)` un paso `h` con la fórmula del enunciado [Burden85, p. 248]. |
| **Paso `h`** | `h = min(τ, √(2H/g)) / 20`: un veinteavo de la escala de tiempo más corta del salto. Sale de los datos, no es un valor fijo. |
| **Simular caída** | Repite RK4 mientras `x < H`. El último paso se pasa del suelo: se repite desde el punto anterior con un paso `s` más corto, corregido con Newton (`s ← s − (x − H)/v`, porque `dx/ds = v`) hasta que termina en el suelo (error relativo < 10⁻¹²). |
| **Buscar β** | Bisección en `[0, W/v_obj]`: la velocidad nunca supera `W/β`, así que con `β = W/v_obj` se aterriza más lento que 8 km/h. Se para cuando el intervalo mide menos de `10⁻⁹·β`. |
| **Sin paracaídas** | Si en caída libre se llega a ≤ 8 km/h (`√(2gH) ≤ v_obj`, saltos de menos de ~0.25 m), se avisa que no hace falta paracaídas. |

El diseño completo, módulo por módulo, está en los
[diagramas de Nassi-Shneiderman](Diagramas/README.md). El mismo algoritmo, escrito como una
función matemática, está en [`docs/funcion-matematica.md`](docs/funcion-matematica.md).

## 4. Diseño estructurado (coupling y binding)

- **Alto binding (cohesión funcional):** cada módulo hace una sola cosa: revisar el formato de un
  número, leer un dato, calcular `W`, dar un paso RK4, simular la caída, buscar β, imprimir una fila.
- **Bajo coupling (acoplamiento de datos):** los módulos se comunican **solo por parámetros**. No hay
  variables globales; solo constantes con nombre (`G`, `V_OBJETIVO_KMH`, `TOLERANCIA_BETA`…).
- **Mismo diseño en los tres lenguajes:** mismos módulos, mismos nombres, misma salida.

```
Programa principal
 ├─ LeerDatos ─► LeerReal ─► EsNumero
 ├─ CalcularPeso
 ├─ VelocidadCaidaLibre
 ├─ BuscarBeta ─► SimularCaida ─► CalcularPaso ─► ConstanteTiempo
 │                             └─► PasoRK4 ─► Aceleracion
 ├─ ImprimirResultados
 └─ ImprimirTabla ─► PasoRK4, ImprimirFila ─► VelocidadExacta, DistanciaExacta
```

| Concepto | C | Pascal | Fortran |
|---|---|---|---|
| Módulo que devuelve un valor | función | `function` | `function` |
| Módulo sin valor de retorno | función `void` | `procedure` | `subroutine` |
| Parámetro de salida | puntero (`double *v`) | `var v: Double` | `intent(out)` / `intent(inout)` |

## 5. Compilar y ejecutar

| Lenguaje | Comando (desde su carpeta) |
|---|---|
| C | `gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm` |
| Pascal | `fpc -O2 paracaidas.pas` |
| Fortran | `gfortran -std=f2008 -Wall -O2 paracaidas.f90 -o paracaidas` |

```sh
./paracaidas                              # pide los tres datos
printf '80\n50\n1500\n' | ./paracaidas    # o pasarlos por la entrada estándar
```

Los tres compilan sin advertencias. Tiempo de ejecución: menos de 0.1 s para 1 500 m; el peor
caso del rango (100 km) tarda unos 5 s en C, porque cada una de las ~30 simulaciones de la
bisección recorre toda la caída. Detalles de cada lenguaje: [C](C/README.md),
[Pascal](Pascal/README.md), [Fortran](Fortran/README.md).

## 6. Resultado (pregunta de investigación)

Las tres versiones imprimen **exactamente** lo mismo:

```
Resultados
  Peso combinado W          :    1275.3000 N
  Constante beta            :     573.8850 kg/s
  Velocidad limite W/beta   :       2.2222 m/s
  Tiempo de caida           :     675.2265 s
  Velocidad de aterrizaje   :       2.2222 m/s (8.0000 km/h)
```

**β ≈ 573.885 kg/s** (N·s/m). Tiene sentido: la velocidad límite se alcanza en ~1 s (5τ ≈ 1.13 s) y
la caída dura ~675 s, así que se aterriza prácticamente a `W/β`; despejando, `β ≈ W/v_obj`.
Después del resumen, el programa imprime dos tablas (fase inicial de 5τ y caída completa) donde
RK4 coincide con la solución analítica en todas las cifras mostradas. En saltos tan cortos que la
caída dura menos de 5τ, imprime solo la tabla completa.

Se comprobó además contra la solución analítica en saltos cortos, donde el paracaidista todavía
acelera al llegar: para 0.5 m el programa da β = 390.1307 y la solución exacta da 390.1307.

## 7. Estructura

```
Soldados-suicidas/
├── README.md
├── Diagramas/      diagramas de Nassi-Shneiderman (SVG + PDF) y su generador
├── C/              paracaidas.c
├── Pascal/         paracaidas.pas
├── Fortran/        paracaidas.f90
├── docs/
│   ├── funcion-matematica.md   el algoritmo como función matemática
│   ├── nota-tecnica.md         asistente de IA, tokens y costo
│   └── prompts.md              secuencia de prompts
└── Paradigma-funcional/        Proyecto 2 completo: Haskell y Scheme
```

## Referencias

- [Spiegel83] Spiegel, M. *Ecuaciones Diferenciales Aplicadas*. Prentice-Hall, 1983, pp. 76-78.
- [Burden85] Burden, R.; Faires, J. D. *Análisis Numérico*. Grupo Editorial Iberoamérica, 1985, p. 248.

## Integrantes

| Nombre                    | Carné      |
|---------------------------|------------|
| Sebastian Chaves Rojas    | 2025121975 |
| Emmanuel Blanco Alfaro    | 2025077600 |
| Cristian Borbón Martinez  | 2025092314 |
