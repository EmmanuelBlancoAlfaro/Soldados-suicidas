"""Genera los diagramas de Nassi-Shneiderman (SVG) y el PDF que los junta.

Uso:  python3 generar_diagramas.py      (el PDF necesita rsvg-convert)

Cada diagrama es una lista de bloques:
  ("s", texto)                 instruccion simple
  ("c", texto)                 llamada a otro modulo (rectangulo con barras)
  ("w", condicion, [bloques])  Mientras condicion
  ("f", encabezado, [bloques]) Para (ciclo con contador)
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
SANGRIA = 28         # ancho de la barra izquierda de un ciclo
ALTO_DECISION = 52
COLOR = {"s": "#ffffff", "c": "#fdf6e3", "w": "#eef1f5", "if": "#f3f7ee", "titulo": "#dbe5f1"}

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
        elif b[0] in ("w", "f"):
            mayor = max(mayor, len(b[1]) + 9, largo(b[2]) + 4)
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
    if tipo in ("w", "f"):
        etiqueta = ("Mientras " if tipo == "w" else "Para ") + b[1]
        cuerpo, h = dibujar(b[2], x + SANGRIA, y + ALTO_FILA, w - SANGRIA)
        total = ALTO_FILA + h
        return [rect(x, y, w, total, COLOR["w"]), texto(x + 8, y + 19, etiqueta)] + cuerpo, total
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
# Los diagramas: uno por modulo, en el mismo orden que en el codigo.
# ---------------------------------------------------------------------------

DIAGRAMAS = [
    ("01-programa-principal", "Programa principal", "—", "— (pantalla)", [
        ("c", "LeerDatos(mp, me, H)"),
        ("c", "W ← CalcularPeso(mp, me)"),
        ("s", "vObjetivo ← V_OBJETIVO_KMH / KMH_POR_MS"),
        ("c", "vCaidaLibre ← VelocidadCaidaLibre(H)"),
        ("if", "vCaidaLibre ≤ vObjetivo", [
            ("s", "Escribir \"no hace falta paracaídas\""),
        ], [
            ("c", "β ← BuscarBeta(W, H, vObjetivo)"),
            ("c", "SimularCaida(W, β, H, tAterr, vAterr)"),
            ("c", "ImprimirResultados(W, β, tAterr, vAterr)"),
            ("s", "tInicio ← 5 · ConstanteTiempo(W, β)"),
            ("if", "tInicio < tAterr", [
                ("c", "ImprimirTabla(\"Fase inicial\", W, β, H, tInicio)"),
            ], [
                ("s", "—"),
            ]),
            ("c", "ImprimirTabla(\"Caída completa\", W, β, H, tAterr)"),
        ]),
    ]),
    ("02-LeerDatos", "LeerDatos", "—", "mp, me, H", [
        ("c", "mp ← LeerReal(\"Peso del paracaidista\", DATO_MINIMO, DATO_MAXIMO)"),
        ("c", "me ← LeerReal(\"Peso de la impedimenta\", 0, DATO_MAXIMO)"),
        ("c", "H  ← LeerReal(\"Altura de salto\", DATO_MINIMO, DATO_MAXIMO)"),
    ]),
    ("03-LeerReal", "LeerReal", "mensaje, minimo, maximo", "valor (minimo ≤ valor ≤ maximo)", [
        ("s", "valido ← falso"),
        ("w", "no valido", [
            ("s", "Escribir mensaje"),
            ("if", "¿se acabó la entrada?", [
                ("s", "Error y terminar el programa"),
            ], [
                ("s", "Leer texto y quitarle los espacios"),
            ]),
            ("c", "valido ← EsNumero(texto)"),
            ("if", "valido", [
                ("s", "valor ← texto convertido a número"),
                ("s", "valido ← minimo ≤ valor ≤ maximo"),
            ], [
                ("s", "—"),
            ]),
            ("if", "no valido", [
                ("s", "Escribir \"Dato inválido\""),
            ], [
                ("s", "—"),
            ]),
        ]),
        ("s", "Devolver valor"),
    ]),
    ("04-EsNumero", "EsNumero", "texto", "verdadero si es  [-]dígitos[.dígitos]", [
        ("s", "i ← primer carácter;  enteros ← 0;  decimales ← 1"),
        ("if", "texto[i] = '-'", [
            ("s", "i ← i + 1"),
        ], [
            ("s", "—"),
        ]),
        ("w", "texto[i] es dígito", [
            ("s", "i ← i + 1;  enteros ← enteros + 1"),
        ]),
        ("if", "texto[i] = '.'", [
            ("s", "i ← i + 1;  decimales ← 0"),
            ("w", "texto[i] es dígito", [
                ("s", "i ← i + 1;  decimales ← decimales + 1"),
            ]),
        ], [
            ("s", "—"),
        ]),
        ("s", "Devolver (enteros > 0) y (decimales > 0) y (se llegó al final del texto)"),
    ]),
    ("05-CalcularPeso", "CalcularPeso", "mp, me (kg)", "W (N)", [
        ("s", "Devolver (mp + me) · g"),
    ]),
    ("06-VelocidadCaidaLibre", "VelocidadCaidaLibre", "H", "velocidad al suelo sin paracaídas", [
        ("s", "Devolver √(2 · g · H)"),
    ]),
    ("07-ConstanteTiempo", "ConstanteTiempo", "W, β", "τ (s)", [
        ("s", "Devolver W / (β · g)"),
    ]),
    ("08-Aceleracion", "Aceleracion", "v, W, β", "dv/dt", [
        ("s", "Devolver g − (β · g / W) · v"),
    ]),
    ("09-VelocidadExacta", "VelocidadExacta", "t, W, β", "v(t) exacta", [
        ("c", "τ ← ConstanteTiempo(W, β)"),
        ("s", "Devolver (W / β) · (1 − e^(−t/τ))"),
    ]),
    ("10-DistanciaExacta", "DistanciaExacta", "t, W, β", "x(t) exacta", [
        ("c", "τ ← ConstanteTiempo(W, β)"),
        ("s", "Devolver (W / β) · (t + τ · e^(−t/τ) − τ)"),
    ]),
    ("11-CalcularPaso", "CalcularPaso", "W, β, H", "h (s)", [
        ("s", "tCaidaLibre ← √(2 · H / g)"),
        ("s", "Devolver min(ConstanteTiempo(W, β), tCaidaLibre) / PASOS_POR_ESCALA"),
    ]),
    ("12-PasoRK4", "PasoRK4", "h, W, β; x, v (entrada y salida)", "x, v un paso después", [
        ("s", "k1v ← h · Aceleracion(v, W, β)              k1x ← h · v"),
        ("s", "k2v ← h · Aceleracion(v + k1v/2, W, β)      k2x ← h · (v + k1v/2)"),
        ("s", "k3v ← h · Aceleracion(v + k2v/2, W, β)      k3x ← h · (v + k2v/2)"),
        ("s", "k4v ← h · Aceleracion(v + k3v, W, β)        k4x ← h · (v + k3v)"),
        ("s", "x ← x + (k1x + 2·k2x + 2·k3x + k4x) / 6"),
        ("s", "v ← v + (k1v + 2·k2v + 2·k3v + k4v) / 6"),
    ]),
    ("13-SimularCaida", "SimularCaida", "W, β, H", "tAterrizaje, vAterrizaje", [
        ("c", "h ← CalcularPaso(W, β, H)"),
        ("s", "t ← 0;  x ← 0;  v ← 0;  xAnt ← 0;  vAnt ← 0"),
        ("w", "x < H", [
            ("s", "xAnt ← x;  vAnt ← v"),
            ("c", "PasoRK4(h, W, β, x, v)"),
            ("s", "t ← t + h"),
        ]),
        ("s", "s ← h        (el último paso se pasó del suelo: se acorta)"),
        ("w", "|x − H| > TOLERANCIA_SUELO · H        (método de Newton, dx/ds = v)", [
            ("s", "s ← s − (x − H) / v"),
            ("s", "x ← xAnt;  v ← vAnt"),
            ("c", "PasoRK4(s, W, β, x, v)"),
        ]),
        ("s", "tAterrizaje ← t − h + s;  vAterrizaje ← v"),
    ]),
    ("14-BuscarBeta", "BuscarBeta", "W, H, vObjetivo  (requiere caída libre > vObjetivo)", "β", [
        ("s", "βInf ← 0;  βSup ← W / vObjetivo;  βMedio ← βSup / 2"),
        ("w", "βSup − βInf > TOLERANCIA_BETA · βSup", [
            ("s", "βMedio ← (βInf + βSup) / 2"),
            ("c", "SimularCaida(W, βMedio, H, tAterr, vAterr)"),
            ("if", "vAterr > vObjetivo", [
                ("s", "βInf ← βMedio"),
            ], [
                ("s", "βSup ← βMedio"),
            ]),
        ]),
        ("s", "Devolver βMedio"),
    ]),
    ("15-ImprimirResultados", "ImprimirResultados", "W, β, tAterrizaje, vAterrizaje", "— (pantalla)", [
        ("s", "Escribir W, β, W/β, tAterrizaje"),
        ("s", "Escribir vAterrizaje en m/s y en km/h"),
    ]),
    ("16-ImprimirFila", "ImprimirFila", "t, x, v, W, β", "— (pantalla)", [
        ("c", "Escribir t, v, VelocidadExacta(t, W, β), x, DistanciaExacta(t, W, β)"),
    ]),
    ("17-ImprimirTabla", "ImprimirTabla", "titulo, W, β, H, tFinal", "— (pantalla)", [
        ("s", "intervalo ← tFinal / FILAS_TABLA"),
        ("s", "pasosPorFila ← techo(intervalo / CalcularPaso(W, β, H))"),
        ("s", "h ← intervalo / pasosPorFila;  t ← 0;  x ← 0;  v ← 0"),
        ("s", "Escribir titulo y encabezados"),
        ("c", "ImprimirFila(t, x, v, W, β)"),
        ("f", "fila ← 1 hasta FILAS_TABLA", [
            ("f", "paso ← 1 hasta pasosPorFila", [
                ("c", "PasoRK4(h, W, β, x, v)"),
            ]),
            ("s", "t ← fila · intervalo"),
            ("c", "ImprimirFila(t, x, v, W, β)"),
        ]),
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
