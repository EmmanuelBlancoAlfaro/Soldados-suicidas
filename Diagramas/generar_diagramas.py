"""Genera los diagramas de Nassi-Shneiderman (SVG) y el PDF que los junta.

Uso:  python3 generar_diagramas.py      (el PDF necesita rsvg-convert)

Mismo dibujo que en el Proyecto 1, pero sin bloques de ciclo: en el paradigma
funcional no hay "Mientras" ni "Para"; las repeticiones son llamadas recursivas.

Cada diagrama es una lista de bloques:
  ("s", texto)                 instruccion simple
  ("c", texto)                 llamada a otro modulo (rectangulo con barras)
  ("if", cond, [si], [no])     decision
"""

import shutil
import subprocess
import tempfile
from html import escape
from pathlib import Path

ANCHO = 860          # ancho del diagrama
MARGEN = 14
ALTO_FILA = 30
ALTO_DECISION = 52
COLOR = {"s": "#ffffff", "c": "#fdf6e3", "if": "#f3f7ee", "titulo": "#dbe5f1"}

# Fuente del PDF. rsvg-convert respeta una sola fuente, no la lista del SVG (esa
# lista es para los navegadores). Sin esto usaba Iosevka, cuya flecha "←" se mete
# en el espacio siguiente. Cascadia mide lo mismo que DejaVu Sans Mono (0.6 em, unos
# 7.8 px por letra, lo que supone el calculo de anchos). Si no esta instalada, se
# usa la fuente monoespaciada del sistema.
FUENTE_PDF = "CaskaydiaCove NFM"


def texto(x, y, contenido, tam=13, negrita=False, ancla="start"):
    peso = "bold" if negrita else "normal"
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-size="{tam}" font-weight="{peso}" '
            f'text-anchor="{ancla}" xml:space="preserve">{escape(contenido)}</text>')


def rect(x, y, w, h, color):
    return (f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" '
            f'fill="{color}" stroke="#1f2933"/>')


def linea(x1, y1, x2, y2):
    return f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="#1f2933"/>'


def largo(bloques):
    """Caracteres del texto mas largo de una rama (con su sangria)."""
    mayor = 0
    for b in bloques:
        if b[0] in ("s", "c"):
            mayor = max(mayor, len(b[1]) + 2)
        else:
            mayor = max(mayor, largo(b[2]) + largo(b[3]))
    return mayor


def reparto(si, no):
    """Fraccion del ancho para la rama Si: proporcional a su texto."""
    a, b = largo(si), largo(no)
    return min(0.88, max(0.12, a / (a + b)))


def centro_condicion(x, w, mitad, condicion):
    """Centra la condicion sobre el vertice, sin que toque las diagonales.

    A la altura del texto (22 px bajo el borde superior) la diagonal izquierda
    ya entro mitad*22/ALTO_DECISION, y la derecha (w - mitad)*22/ALTO_DECISION.
    """
    medio_texto = len(condicion) * 7.8 / 2 + 6
    fraccion = 22 / ALTO_DECISION
    izquierda = x + mitad * fraccion
    derecha = x + w - (w - mitad) * fraccion
    return min(max(x + mitad, izquierda + medio_texto), derecha - medio_texto)


def dibujar(bloques, x, y, w):
    """Dibuja una secuencia de bloques; devuelve (elementos SVG, alto total)."""
    partes, alto = [], 0
    for b in bloques:
        p, h = dibujar_bloque(b, x, y + alto, w)
        partes += p
        alto += h
    return partes, alto


def dibujar_bloque(b, x, y, w):
    tipo = b[0]
    if tipo == "s":
        return [rect(x, y, w, ALTO_FILA, COLOR["s"]), texto(x + 8, y + 19, b[1])], ALTO_FILA
    if tipo == "c":
        return [rect(x, y, w, ALTO_FILA, COLOR["c"]), linea(x + 6, y, x + 6, y + ALTO_FILA),
                linea(x + w - 6, y, x + w - 6, y + ALTO_FILA),
                texto(x + 14, y + 19, b[1])], ALTO_FILA
    if tipo == "if":
        mitad = w * reparto(b[2], b[3])
        si, h_si = dibujar(b[2], x, y + ALTO_DECISION, mitad)
        no, h_no = dibujar(b[3], x + mitad, y + ALTO_DECISION, w - mitad)
        h = max(h_si, h_no)
        partes = [rect(x, y, w, ALTO_DECISION + h, COLOR["if"]),
                  linea(x, y, x + mitad, y + ALTO_DECISION),
                  linea(x + w, y, x + mitad, y + ALTO_DECISION),
                  linea(x, y + ALTO_DECISION, x + w, y + ALTO_DECISION),
                  linea(x + mitad, y + ALTO_DECISION, x + mitad, y + ALTO_DECISION + h),
                  texto(centro_condicion(x, w, mitad, b[1]), y + 18, b[1], ancla="middle"),
                  texto(x + 10, y + ALTO_DECISION - 8, "Sí", negrita=True),
                  texto(x + w - 10, y + ALTO_DECISION - 8, "No", negrita=True, ancla="end")]
        return partes + si + no, ALTO_DECISION + h
    raise ValueError(f"bloque desconocido: {tipo}")


def diagrama(nombre, entradas, salidas, bloques):
    x, w = MARGEN, ANCHO - 2 * MARGEN
    cab = [rect(x, MARGEN, w, 68, COLOR["titulo"]),
           texto(x + 8, MARGEN + 20, nombre, tam=15, negrita=True),
           texto(x + 8, MARGEN + 38, "Entradas: " + entradas, tam=12),
           texto(x + 8, MARGEN + 56, "Salidas: " + salidas, tam=12)]
    cuerpo, h = dibujar(bloques, x, MARGEN + 68, w)
    alto = MARGEN + 68 + h + MARGEN
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{ANCHO}" height="{alto:.0f}" '
            f'viewBox="0 0 {ANCHO} {alto:.0f}">\n<title>{escape(nombre)}</title>\n'
            f'<rect width="100%" height="100%" fill="#ffffff"/>\n'
            f'<g font-family="DejaVu Sans Mono, Menlo, Consolas, monospace" fill="#111111">\n'
            + "\n".join(cab + cuerpo) + "\n</g>\n</svg>\n")


# ---------------------------------------------------------------------------
# Los diagramas: uno por funcion, en el orden de los modulos
# (Main: entrada, Fisica, RungeKutta, Simulacion, Main: salida).
# "nombre = expresion" define un valor que ya no cambia (no es asignacion).
# ---------------------------------------------------------------------------

DIAGRAMAS = [
    ("01-main", "main (programa principal)", "—", "— (pantalla)", [
        ("s", "Escribir el título"),
        ("c", "mp = leerReal(\"Peso del paracaidista\", DATO_MINIMO, DATO_MAXIMO)"),
        ("c", "me = leerReal(\"Peso de la impedimenta\", 0, DATO_MAXIMO)"),
        ("c", "H  = leerReal(\"Altura de salto\", DATO_MINIMO, DATO_MAXIMO)"),
        ("c", "W = pesoTotal(mp, me)"),
        ("c", "vCaidaLibre = velocidadCaidaLibre(H)"),
        ("if", "vCaidaLibre ≤ V_OBJETIVO", [
            ("s", "Escribir \"no hace falta paracaídas\""),
        ], [
            ("c", "β = buscarBeta(W, H, V_OBJETIVO)"),
            ("c", "(tAterr, vAterr) = simularCaida(W, β, H)"),
            ("c", "tInicio = TAUS_INICIO · constanteTiempo(W, β)"),
            ("c", "Escribir resultados(W, β, tAterr, vAterr)"),
            ("if", "tInicio < tAterr", [
                ("c", "Escribir tabla(\"Fase inicial\", W, β, H, tInicio)"),
            ], [
                ("s", "—"),
            ]),
            ("c", "Escribir tabla(\"Caída completa\", W, β, H, tAterr)"),
        ]),
    ]),
    ("02-leerReal", "leerReal", "mensaje, min, max", "un número con min ≤ número ≤ max", [
        ("s", "Escribir mensaje"),
        ("if", "¿se acabó la entrada?", [
            ("s", "Error y terminar el programa"),
        ], [
            ("s", "linea = leer una línea"),
            ("c", "resultado = interpretar(min, max, linea)"),
            ("if", "resultado es un número", [
                ("s", "Devolver resultado"),
            ], [
                ("s", "Escribir \"Dato inválido\""),
                ("c", "Devolver leerReal(mensaje, min, max)"),
            ]),
        ]),
    ]),
    ("03-interpretar", "interpretar", "min, max, linea", "el número, o «nada» si no sirve", [
        ("s", "texto = linea sin espacios al inicio ni al final"),
        ("c", "formatoOk = esNumero(texto)"),
        ("if", "formatoOk  y  min ≤ número(texto) ≤ max", [
            ("s", "Devolver número(texto)"),
        ], [
            ("s", "Devolver «nada»"),
        ]),
    ]),
    ("04-esNumero", "esNumero", "texto", "verdadero si es  [-]dígitos[.dígitos]", [
        ("s", "sinSigno = texto sin el '-' del inicio (si lo tiene)"),
        ("s", "(enteros, resto) = dígitos del inicio de sinSigno, y lo que sigue"),
        ("if", "resto empieza con '.'", [
            ("s", "decimales = resto sin el '.'"),
            ("s", "decimalesOk = decimales no vacío y solo dígitos"),
        ], [
            ("s", "decimalesOk = resto está vacío"),
        ]),
        ("s", "Devolver (enteros no vacío) y decimalesOk"),
    ]),
    ("05-pesoTotal", "pesoTotal", "mp, me (kg)", "W (N)", [
        ("s", "Devolver (mp + me) · g"),
    ]),
    ("06-velocidadCaidaLibre", "velocidadCaidaLibre", "H", "velocidad al suelo sin paracaídas", [
        ("s", "Devolver √(2 · g · H)"),
    ]),
    ("07-constanteTiempo", "constanteTiempo", "W, β", "τ (s)", [
        ("s", "Devolver W / (β · g)"),
    ]),
    ("08-aceleracion", "aceleracion", "W, β, v", "dv/dt", [
        ("s", "Devolver g − (β · g / W) · v"),
    ]),
    ("09-velocidadExacta", "velocidadExacta", "W, β, t", "v(t) exacta", [
        ("c", "τ = constanteTiempo(W, β)"),
        ("s", "Devolver (W / β) · (1 − e^(−t/τ))"),
    ]),
    ("10-distanciaExacta", "distanciaExacta", "W, β, t", "x(t) exacta", [
        ("c", "τ = constanteTiempo(W, β)"),
        ("s", "Devolver (W / β) · (t + τ · e^(−t/τ) − τ)"),
    ]),
    ("11-sumar", "sumar", "(a, b), (c, d)", "su suma, componente por componente", [
        ("s", "Devolver (a + c, b + d)"),
    ]),
    ("12-escalar", "escalar", "k, (a, b)", "el estado multiplicado por k", [
        ("s", "Devolver (k · a, k · b)"),
    ]),
    ("13-pasoRK4", "pasoRK4",
     "f (función de estado en estado), h, w = (x, v)", "el estado un paso después (w no cambia)", [
        ("c", "k1 = escalar(h, f(w))"),
        ("c", "k2 = escalar(h, f(sumar(w, escalar(1/2, k1))))"),
        ("c", "k3 = escalar(h, f(sumar(w, escalar(1/2, k2))))"),
        ("c", "k4 = escalar(h, f(sumar(w, k3)))"),
        ("s", "Devolver w + (k1 + 2·k2 + 2·k3 + k4) / 6        (componente por componente)"),
    ]),
    ("14-sistema", "sistema", "W, β", "una función de estado en estado", [
        ("c", "Devolver la función que a (x, v) le asocia (v, aceleracion(W, β, v))"),
    ]),
    ("15-calcularPaso", "calcularPaso", "W, β, H", "h (s)", [
        ("s", "tCaidaLibre = √(2 · H / g)"),
        ("c", "Devolver min(constanteTiempo(W, β), tCaidaLibre) / PASOS_POR_ESCALA"),
    ]),
    ("16-simularCaida", "simularCaida", "W, β, H", "(tAterrizaje, vAterrizaje)", [
        ("c", "h = calcularPaso(W, β, H)"),
        ("c", "f = sistema(W, β)"),
        ("c", "Devolver avanzar(0, (0, 0))        (avanzar y acortar usan h, f y H)"),
    ]),
    ("17-avanzar", "avanzar  (dentro de simularCaida)",
     "t, anterior = (x, v)", "(tAterrizaje, vAterrizaje)", [
        ("c", "siguiente = pasoRK4(f, h, anterior)"),
        ("if", "x de siguiente < H", [
            ("c", "Devolver avanzar(t + h, siguiente)"),
        ], [
            ("c", "Devolver acortar(t, anterior, h, siguiente)"),
        ]),
    ]),
    ("18-acortar", "acortar  (dentro de simularCaida; método de Newton, dx/ds = v)",
     "t, anterior, s, (x, v) = estado al final del paso s", "(tAterrizaje, vAterrizaje)", [
        ("if", "|x − H| ≤ TOLERANCIA_SUELO · H", [
            ("s", "Devolver (t + s, v)"),
        ], [
            ("s", "nuevo = s − (x − H) / v"),
            ("c", "Devolver acortar(t, anterior, nuevo, pasoRK4(f, nuevo, anterior))"),
        ]),
    ]),
    ("19-buscarBeta", "buscarBeta", "W, H, vObjetivo  (requiere caída libre > vObjetivo)", "β", [
        ("s", "βSup = W / vObjetivo"),
        ("c", "Devolver biseccion(0, βSup, βSup / 2)      (biseccion usa W, H y vObjetivo)"),
    ]),
    ("20-biseccion", "biseccion  (dentro de buscarBeta)", "inf, sup, medio", "β", [
        ("if", "sup − inf ≤ TOLERANCIA_BETA · sup", [
            ("s", "Devolver medio"),
        ], [
            ("s", "nuevo = (inf + sup) / 2"),
            ("c", "(_, vAterr) = simularCaida(W, nuevo, H)"),
            ("if", "vAterr > vObjetivo", [
                ("c", "Devolver biseccion(nuevo, sup, nuevo)"),
            ], [
                ("c", "Devolver biseccion(inf, nuevo, nuevo)"),
            ]),
        ]),
    ]),
    ("21-muestrear", "muestrear", "W, β, H, tFinal, n", "n + 1 muestras (t, (x, v)) de 0 a tFinal", [
        ("s", "intervalo = tFinal / n"),
        ("c", "pasosPorFila = techo(intervalo / calcularPaso(W, β, H))"),
        ("s", "h = intervalo / pasosPorFila"),
        ("c", "f = sistema(W, β)"),
        ("c", "estado 0 = (0, 0);   estado i+1 = avanzarFila(estado i)"),
        ("s", "Devolver las muestras (i · intervalo, estado i), para i desde 0 hasta n"),
    ]),
    ("22-avanzarFila", "avanzarFila  (dentro de muestrear; usa f, h y pasosPorFila)",
     "estado", "el estado después de pasosPorFila pasos RK4", [
        ("c", "Devolver el estado tras aplicarle pasoRK4(f, h, ·) pasosPorFila veces"),
    ]),
    ("23-resultados", "resultados", "W, β, tAterr, vAterr", "lista de líneas de texto (no escribe nada)", [
        ("s", "Devolver las líneas: \"Resultados\", W, β, W / β, tAterr, vAterr en m/s y km/h"),
    ]),
    ("24-fila", "fila", "W, β, (t, (x, v))", "una línea de texto", [
        ("c", "Devolver t, v, velocidadExacta(W, β, t), x, distanciaExacta(W, β, t)"),
    ]),
    ("25-tabla", "tabla", "titulo, W, β, H, tFinal", "lista de líneas de texto (no escribe nada)", [
        ("c", "muestras = muestrear(W, β, H, tFinal, FILAS_TABLA)"),
        ("c", "Devolver titulo, encabezados y fila(W, β, m) para cada m de muestras"),
    ]),
]


def main():
    carpeta = Path(__file__).parent
    for viejo in carpeta.glob("*.svg"):
        viejo.unlink()
    archivos = []
    for archivo, nombre, entradas, salidas, bloques in DIAGRAMAS:
        ruta = carpeta / f"{archivo}.svg"
        ruta.write_text(diagrama(nombre, entradas, salidas, bloques), encoding="utf-8")
        archivos.append(str(ruta))
    print(f"{len(archivos)} diagramas SVG generados.")
    if shutil.which("rsvg-convert"):
        pdf = carpeta / "diagramas-nassi-shneiderman.pdf"
        with tempfile.NamedTemporaryFile("w", suffix=".css") as estilo:
            estilo.write(f'text {{ font-family: "{FUENTE_PDF}"; }}\n')
            estilo.flush()
            subprocess.run(["rsvg-convert", "-f", "pdf", "-s", estilo.name, "-o", str(pdf)]
                           + archivos, check=True)
        print(f"PDF generado: {pdf.name}")
    else:
        print("No se encontró rsvg-convert: no se generó el PDF.")


if __name__ == "__main__":
    main()
