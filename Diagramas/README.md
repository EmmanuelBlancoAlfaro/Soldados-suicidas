# Diagramas de Nassi-Shneiderman (paradigma funcional)

Diseño del algoritmo **sin especificar lenguaje**: cada diagrama es una función con el mismo
nombre en [Haskell](../haskell/src/) y en [Scheme](../scheme/) (en Scheme, con guiones:
`leerReal` → `leer-real`, `esNumero` → `es-numero?`).

Todos juntos en un documento: [`diagramas-nassi-shneiderman.pdf`](diagramas-nassi-shneiderman.pdf).

## Diferencias con los diagramas del Proyecto 1

Es el mismo algoritmo, pero escrito como funciones puras:

| Proyecto 1 (imperativo) | Proyecto 2 (funcional) |
|---|---|
| `x ← x + …` cambia el valor de una variable | `k1 = …` le da nombre a un valor, que ya no cambia |
| Ciclos `Mientras` y `Para` | No hay ciclos: una función se llama a sí misma (recursión) |
| `PasoRK4` modifica `x` y `v` (parámetros de salida) | `pasoRK4` devuelve un estado nuevo; el anterior no cambia |
| `ImprimirTabla` escribe en pantalla | `tabla` devuelve las líneas; solo `main` y `leerReal` escriben y leen |

## Notación

| Bloque | Significado |
|---|---|
| Rectángulo blanco | Instrucción o valor con nombre |
| Rectángulo con barras laterales (amarillo) | Llamada a otra función (o a sí misma: recursión) |
| Triángulo con ramas Sí / No (verde) | Decisión |

`nombre = expresión` define un valor. `W` = peso combinado, `H` = altura, `β` = constante del
paracaídas, estado = `(x, v)`. Las funciones marcadas "dentro de …" (`avanzar`, `acortar`,
`biseccion`, `avanzarFila`) son locales: usan los valores de la función que las contiene.

Dos funciones se escriben distinto en cada lenguaje, con el mismo resultado:
- `esNumero`: Haskell sigue el diagrama (`span isDigit`); Scheme usa la expresión regular
  equivalente `^-?[0-9]+(\.[0-9]+)?$`.
- `muestrear` y `avanzarFila`: Haskell usa `iterate` (lista perezosa); Scheme, recursión de cola.

## Constantes

| Nombre | Valor | Uso |
|---|---|---|
| `g` | 9.81 m/s² | Gravedad |
| `V_OBJETIVO` | 8 km/h = 8 / 3.6 m/s | Velocidad de aterrizaje pedida |
| `PASOS_POR_ESCALA` | 20 | Pasos RK4 por escala de tiempo (τ o caída libre) |
| `TOLERANCIA_BETA` | 10⁻⁹ | Precisión relativa de la bisección |
| `TOLERANCIA_SUELO` | 10⁻¹² | Distancia relativa al suelo con la que termina la simulación |
| `DATO_MINIMO` | 0.001 | Menor masa (kg) o altura (m) aceptada |
| `DATO_MAXIMO` | 100 000 | Mayor dato: 100 km es el borde de la atmósfera |
| `FILAS_TABLA` | 20 | Filas de cada tabla |
| `TAUS_INICIO` | 5 | Duración de la fase inicial, en τ |

## Índice

| # | Función | Módulo | Qué hace |
|---|---|---|---|
| 1 | [main](01-main.svg) | Main | Lee, busca β, simula y escribe los resultados |
| 2 | [leerReal](02-leerReal.svg) | Main | Lee un número dentro de un rango; si es inválido, se llama otra vez |
| 3 | [interpretar](03-interpretar.svg) | Main | Convierte una línea en número, o «nada» |
| 4 | [esNumero](04-esNumero.svg) | Main | Revisa que el texto sea `[-]dígitos[.dígitos]` |
| 5 | [pesoTotal](05-pesoTotal.svg) | Fisica | `W = (mp + me)·g` |
| 6 | [velocidadCaidaLibre](06-velocidadCaidaLibre.svg) | Fisica | `√(2·g·H)`: decide si hace falta paracaídas |
| 7 | [constanteTiempo](07-constanteTiempo.svg) | Fisica | `τ = W/(β·g)` |
| 8 | [aceleracion](08-aceleracion.svg) | Fisica | `dv/dt = g − (β·g/W)·v` |
| 9 | [velocidadExacta](09-velocidadExacta.svg) | Fisica | `v(t)` analítica |
| 10 | [distanciaExacta](10-distanciaExacta.svg) | Fisica | `x(t)` analítica |
| 11 | [sumar](11-sumar.svg) | RungeKutta | Suma de dos estados |
| 12 | [escalar](12-escalar.svg) | RungeKutta | Estado multiplicado por un número |
| 13 | [pasoRK4](13-pasoRK4.svg) | RungeKutta | Un paso de RK4 para cualquier función `f` (orden superior) |
| 14 | [sistema](14-sistema.svg) | Simulacion | Devuelve la función `(x, v) ↦ (v, dv/dt)` |
| 15 | [calcularPaso](15-calcularPaso.svg) | Simulacion | `h = min(τ, √(2H/g))/20` |
| 16 | [simularCaida](16-simularCaida.svg) | Simulacion | Integra desde el reposo hasta el suelo |
| 17 | [avanzar](17-avanzar.svg) | Simulacion | Un paso RK4 por llamada, hasta pasar el suelo |
| 18 | [acortar](18-acortar.svg) | Simulacion | Newton: acorta el último paso hasta terminar en `x = H` |
| 19 | [buscarBeta](19-buscarBeta.svg) | Simulacion | Arranca la bisección en `[0, W/v*]` |
| 20 | [biseccion](20-biseccion.svg) | Simulacion | Parte el intervalo a la mitad hasta aterrizar a 8 km/h |
| 21 | [muestrear](21-muestrear.svg) | Simulacion | Estados de 0 a `tFinal` para la tabla |
| 22 | [avanzarFila](22-avanzarFila.svg) | Simulacion | Varios pasos RK4 entre dos filas |
| 23 | [resultados](23-resultados.svg) | Main | Líneas del resumen |
| 24 | [fila](24-fila.svg) | Main | Una fila: RK4 y valores exactos |
| 25 | [tabla](25-tabla.svg) | Main | Tabla de 0 a `tFinal` |

## Regenerar

Los diagramas se describen en [`generar_diagramas.py`](generar_diagramas.py). Si cambia el
algoritmo, se edita ahí y se ejecuta:

```sh
python3 generar_diagramas.py    # crea los SVG y, con rsvg-convert, el PDF
```

## Diagramas

![main](01-main.svg)
![leerReal](02-leerReal.svg)
![interpretar](03-interpretar.svg)
![esNumero](04-esNumero.svg)
![pesoTotal](05-pesoTotal.svg)
![velocidadCaidaLibre](06-velocidadCaidaLibre.svg)
![constanteTiempo](07-constanteTiempo.svg)
![aceleracion](08-aceleracion.svg)
![velocidadExacta](09-velocidadExacta.svg)
![distanciaExacta](10-distanciaExacta.svg)
![sumar](11-sumar.svg)
![escalar](12-escalar.svg)
![pasoRK4](13-pasoRK4.svg)
![sistema](14-sistema.svg)
![calcularPaso](15-calcularPaso.svg)
![simularCaida](16-simularCaida.svg)
![avanzar](17-avanzar.svg)
![acortar](18-acortar.svg)
![buscarBeta](19-buscarBeta.svg)
![biseccion](20-biseccion.svg)
![muestrear](21-muestrear.svg)
![avanzarFila](22-avanzarFila.svg)
![resultados](23-resultados.svg)
![fila](24-fila.svg)
![tabla](25-tabla.svg)
