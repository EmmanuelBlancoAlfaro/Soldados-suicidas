# Diagramas de Nassi-Shneiderman

Diseño del algoritmo, independiente del lenguaje. Es la plantilla de la que salen las tres
implementaciones ([C](../C/), [Pascal](../Pascal/) y [Fortran](../Fortran/)): cada diagrama es un módulo,
y en los tres programas existe un subprograma con el mismo nombre y los mismos parámetros.

Los 17 diagramas también están juntos en un solo documento:
[`diagramas-nassi-shneiderman.pdf`](diagramas-nassi-shneiderman.pdf).

## Notación

| Símbolo                                   | Significado                                                        |
|-------------------------------------------|--------------------------------------------------------------------|
| Encabezado azul                           | Nombre del módulo, sus entradas y sus salidas                      |
| Rectángulo blanco                         | Instrucción simple (asignación, lectura, escritura)                |
| Rectángulo crema con barras laterales     | Instrucción que llama a otro módulo                                |
| Triángulo con **Sí** / **No**             | Decisión (si-entonces-si no)                                       |
| Franja superior + cuerpo sangrado         | Ciclo con condición al inicio (*Mientras*, *Para*)                 |
| Cuerpo sangrado + franja inferior         | Ciclo con condición al final (*Repetir … Hasta que*)               |
| ∅                                         | Rama vacía (no se hace nada)                                       |
| `←`                                       | Asignación                                                         |
| `⌈ ⌉`, `\| \|`, `mín`                      | Techo, valor absoluto y mínimo                                     |
| `texto[i]`, `∈`                           | Carácter número i del texto; pertenece al conjunto                 |

Los nombres en MAYÚSCULAS son constantes del programa:

| Constante          | Valor     | Uso                                                           |
|--------------------|-----------|---------------------------------------------------------------|
| `g`                | 9.81 m/s² | Aceleración de la gravedad                                    |
| `V_OBJETIVO`       | 8 km/h    | Velocidad de aterrizaje deseada (2.2222 m/s)                  |
| `TOLERANCIA_BETA`  | 10⁻⁹      | Ancho relativo final del intervalo de β en la bisección       |
| `TOLERANCIA_SUELO` | 10⁻¹²     | Distancia relativa al suelo con la que termina el último paso |
| `PASO_MAXIMO`      | 0.01 s    | Paso de integración máximo                                    |
| `DIVISIONES_TAU`   | 20        | El paso no supera τ/20                                        |
| `TAUS_INICIALES`   | 5         | Duración de la tabla de la fase inicial (5τ)                  |
| `FILAS_TABLA`      | 20        | Intervalos en que se divide cada tabla                        |
| `HOLGURA_PASOS`    | 10⁻⁶      | Margen para que el redondeo no agregue un paso por fila       |
| `VALOR_MINIMO`     | 0.001     | Menor dato aceptado (kg o m)                                  |
| `VALOR_MAXIMO`     | 100 000   | Mayor dato aceptado (kg o m)                                  |

## Índice

Los diagramas están en orden descendente: primero el programa principal y luego los módulos que este
va usando.

| #  | Módulo                                                    | Qué hace                                                       |
|----|-----------------------------------------------------------|----------------------------------------------------------------|
| 1  | [Programa principal](01-programa-principal.svg)           | Coordina la lectura, el cálculo de β y el reporte              |
| 2  | [LeerDatos](02-LeerDatos.svg)                             | Pide los tres parámetros del salto                             |
| 3  | [LeerReal](03-LeerReal.svg)                               | Lee un real entre VALOR_MINIMO y VALOR_MAXIMO                  |
| 4  | [EsNumeroDecimal](04-EsNumeroDecimal.svg)                 | Revisa que el texto tenga la forma de un número                |
| 5  | [CalcularPeso](05-CalcularPeso.svg)                       | W = (m_p + m_e) · g                                            |
| 6  | [BuscarBeta](06-BuscarBeta.svg)                           | Biseca [0, W/vObjetivo] hasta aterrizar a 8 km/h               |
| 7  | [SimularCaida](07-SimularCaida.svg)                       | Integra con RK4 y acorta el último paso hasta el suelo         |
| 8  | [CalcularPaso](08-CalcularPaso.svg)                       | Elige el paso h de integración                                 |
| 9  | [ConstanteTiempo](09-ConstanteTiempo.svg)                 | τ = W / (β · g)                                                |
| 10 | [PasoRK4](10-PasoRK4.svg)                                 | Un paso de Runge-Kutta 4 para el sistema (x, v)                |
| 11 | [DerivadaVelocidad](11-DerivadaVelocidad.svg)             | f_v(t, v) = g − (β·g/W) · v                                    |
| 12 | [DerivadaPosicion](12-DerivadaPosicion.svg)               | f_x(t, v) = v                                                  |
| 13 | [ImprimirResultados](13-ImprimirResultados.svg)           | Resumen del salto                                              |
| 14 | [ImprimirTabla](14-ImprimirTabla.svg)                     | Tabla RK4 contra la solución analítica                         |
| 15 | [ImprimirFila](15-ImprimirFila.svg)                       | Una fila de la tabla, con sus errores                          |
| 16 | [VelocidadAnalitica](16-VelocidadAnalitica.svg)           | v(t) exacta                                                    |
| 17 | [DistanciaAnalitica](17-DistanciaAnalitica.svg)           | x(t) exacta                                                    |

## Diagramas

### 1. Programa principal
![Programa principal](01-programa-principal.svg)

### 2. LeerDatos
![LeerDatos](02-LeerDatos.svg)

### 3. LeerReal
![LeerReal](03-LeerReal.svg)

### 4. EsNumeroDecimal
![EsNumeroDecimal](04-EsNumeroDecimal.svg)

### 5. CalcularPeso
![CalcularPeso](05-CalcularPeso.svg)

### 6. BuscarBeta
![BuscarBeta](06-BuscarBeta.svg)

### 7. SimularCaida
![SimularCaida](07-SimularCaida.svg)

### 8. CalcularPaso
![CalcularPaso](08-CalcularPaso.svg)

### 9. ConstanteTiempo
![ConstanteTiempo](09-ConstanteTiempo.svg)

### 10. PasoRK4
![PasoRK4](10-PasoRK4.svg)

### 11. DerivadaVelocidad
![DerivadaVelocidad](11-DerivadaVelocidad.svg)

### 12. DerivadaPosicion
![DerivadaPosicion](12-DerivadaPosicion.svg)

### 13. ImprimirResultados
![ImprimirResultados](13-ImprimirResultados.svg)

### 14. ImprimirTabla
![ImprimirTabla](14-ImprimirTabla.svg)

### 15. ImprimirFila
![ImprimirFila](15-ImprimirFila.svg)

### 16. VelocidadAnalitica
![VelocidadAnalitica](16-VelocidadAnalitica.svg)

### 17. DistanciaAnalitica
![DistanciaAnalitica](17-DistanciaAnalitica.svg)
