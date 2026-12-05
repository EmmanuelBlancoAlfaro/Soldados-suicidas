# Diagramas de Nassi-Shneiderman

Diseño del algoritmo **sin especificar lenguaje**. Es la plantilla de las tres versiones
([C](../C/), [Pascal](../Pascal/), [Fortran](../Fortran/)): cada diagrama es un módulo con el
mismo nombre en el código.

Todos juntos en un documento: [`diagramas-nassi-shneiderman.pdf`](diagramas-nassi-shneiderman.pdf).

## Notación

| Bloque | Significado |
|---|---|
| Rectángulo blanco | Instrucción |
| Rectángulo con barras laterales (amarillo) | Llamada a otro módulo |
| Bloque con barra a la izquierda (gris) | Ciclo `Mientras` / `Para` |
| Triángulo con ramas Sí / No (verde) | Decisión |

`←` es asignación. `W` = peso combinado, `H` = altura, `β` = constante del paracaídas.

## Constantes

| Nombre | Valor | Uso |
|---|---|---|
| `g` | 9.81 m/s² | Gravedad |
| `KMH_POR_MS` | 3.6 | Conversión m/s → km/h |
| `V_OBJETIVO_KMH` | 8 km/h | Velocidad de aterrizaje pedida |
| `PASOS_POR_ESCALA` | 20 | Pasos RK4 por escala de tiempo (τ o caída libre) |
| `TOLERANCIA_BETA` | 10⁻⁹ | Precisión relativa de la bisección |
| `TOLERANCIA_SUELO` | 10⁻¹² | Distancia relativa al suelo con la que termina la simulación |
| `DATO_MINIMO` | 0.001 | Menor masa (kg) o altura (m) aceptada |
| `DATO_MAXIMO` | 100 000 | Mayor dato: 100 km es el borde de la atmósfera |
| `FILAS_TABLA` | 20 | Filas de cada tabla |

## Índice

| # | Módulo | Qué hace |
|---|---|---|
| 1 | [Programa principal](01-programa-principal.svg) | Lee, busca β, simula y reporta |
| 2 | [LeerDatos](02-LeerDatos.svg) | Pide los tres datos, cada uno con su rango |
| 3 | [LeerReal](03-LeerReal.svg) | Lee un número dentro de un rango; repite si es inválido |
| 4 | [EsNumero](04-EsNumero.svg) | Revisa que el texto sea `[-]dígitos[.dígitos]` |
| 5 | [CalcularPeso](05-CalcularPeso.svg) | `W = (mp + me)·g` |
| 6 | [VelocidadCaidaLibre](06-VelocidadCaidaLibre.svg) | `√(2·g·H)`: decide si hace falta paracaídas |
| 7 | [ConstanteTiempo](07-ConstanteTiempo.svg) | `τ = W/(β·g)` |
| 8 | [Aceleracion](08-Aceleracion.svg) | `dv/dt = g − (β·g/W)·v` |
| 9 | [VelocidadExacta](09-VelocidadExacta.svg) | `v(t)` analítica |
| 10 | [DistanciaExacta](10-DistanciaExacta.svg) | `x(t)` analítica |
| 11 | [CalcularPaso](11-CalcularPaso.svg) | `h = min(τ, √(2H/g))/20` |
| 12 | [PasoRK4](12-PasoRK4.svg) | Un paso de Runge-Kutta 4 para `(x, v)` |
| 13 | [SimularCaida](13-SimularCaida.svg) | Integra hasta el suelo; Newton para el último paso |
| 14 | [BuscarBeta](14-BuscarBeta.svg) | Bisección hasta aterrizar a 8 km/h |
| 15 | [ImprimirResultados](15-ImprimirResultados.svg) | Resumen |
| 16 | [ImprimirFila](16-ImprimirFila.svg) | Una fila: RK4 y valores exactos |
| 17 | [ImprimirTabla](17-ImprimirTabla.svg) | Tabla de 0 a `tFinal` |

## Regenerar

Los diagramas se describen en [`generar_diagramas.py`](generar_diagramas.py). Si cambia el
algoritmo, se edita ahí y se ejecuta:

```sh
python3 generar_diagramas.py    # crea los SVG y, con rsvg-convert, el PDF
```

## Diagramas

![Programa principal](01-programa-principal.svg)
![LeerDatos](02-LeerDatos.svg)
![LeerReal](03-LeerReal.svg)
![EsNumero](04-EsNumero.svg)
![CalcularPeso](05-CalcularPeso.svg)
![VelocidadCaidaLibre](06-VelocidadCaidaLibre.svg)
![ConstanteTiempo](07-ConstanteTiempo.svg)
![Aceleracion](08-Aceleracion.svg)
![VelocidadExacta](09-VelocidadExacta.svg)
![DistanciaExacta](10-DistanciaExacta.svg)
![CalcularPaso](11-CalcularPaso.svg)
![PasoRK4](12-PasoRK4.svg)
![SimularCaida](13-SimularCaida.svg)
![BuscarBeta](14-BuscarBeta.svg)
![ImprimirResultados](15-ImprimirResultados.svg)
![ImprimirFila](16-ImprimirFila.svg)
![ImprimirTabla](17-ImprimirTabla.svg)
