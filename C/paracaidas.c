/*
 * paracaidas.c - Caida amortiguada de un paracaidista (version en C)
 * IC4700 Lenguajes de Programacion - Proyecto Programado 1
 *
 * Modelo:   (W/g) dv/dt = W - beta*v      v(0) = 0
 *                 dx/dt = v               x(0) = 0
 *
 * Se resuelve con Runge-Kutta de cuarto orden (RK4) y se busca por
 * biseccion el beta con el que se aterriza a 8 km/h.
 * Cada funcion corresponde a un diagrama de Nassi-Shneiderman (../Diagramas).
 *
 * Compilar: gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm
 */

#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---------------------------------------------------------------- */
/* Constantes                                                       */
/* ---------------------------------------------------------------- */

#define G               9.81    /* gravedad (m/s^2)                         */
#define KMH_POR_MS      3.6     /* 1 m/s = 3.6 km/h                         */
#define V_OBJETIVO_KMH  8.0     /* velocidad de aterrizaje pedida (km/h)    */
#define PASOS_POR_ESCALA 20.0   /* pasos RK4 por escala de tiempo           */
#define TOLERANCIA_BETA 1e-9    /* precision relativa de la biseccion       */
#define TOLERANCIA_SUELO 1e-12  /* distancia relativa al suelo al aterrizar */
#define DATO_MINIMO     0.001   /* menor masa (kg) o altura (m) aceptada    */
#define DATO_MAXIMO     100000.0 /* mayor dato: 100 km es el borde de la    */
                                /* atmosfera; arriba no hay aire que frene */
#define FILAS_TABLA     20      /* filas de cada tabla de resultados        */
#define TAUS_INICIO     5.0     /* duracion de la fase inicial, en tau      */

/* ---------------------------------------------------------------- */
/* Entrada de datos                                                 */
/* ---------------------------------------------------------------- */

/* Indica si el texto es un decimal simple: [-]digitos[.digitos] */
static int EsNumero(const char *texto)
{
    int indice = 0, enteros = 0, decimales = 1;

    if (texto[indice] == '-')
        indice++;
    while (isdigit((unsigned char)texto[indice])) {
        indice++;
        enteros++;
    }
    if (texto[indice] == '.') {
        indice++;
        decimales = 0;
        while (isdigit((unsigned char)texto[indice])) {
            indice++;
            decimales++;
        }
    }
    return enteros > 0 && decimales > 0 && texto[indice] == '\0';
}

/* Pide un numero entre minimo y maximo; repite hasta recibir uno valido. */
static double LeerReal(const char *mensaje, double minimo, double maximo)
{
    char linea[128];
    char *texto, *fin;
    double valor = 0.0;
    int c, valido = 0;

    while (!valido) {
        printf("%s", mensaje);
        fflush(stdout);
        if (fgets(linea, sizeof linea, stdin) == NULL) {
            fprintf(stderr, "\nError: no hay mas datos de entrada.\n");
            exit(EXIT_FAILURE);
        }
        if (strchr(linea, '\n') == NULL)           /* linea muy larga:    */
            while ((c = getchar()) != '\n' && c != EOF)  /* descartar el resto */
                ;

        /* Quitar los espacios del inicio y del final. */
        texto = linea;
        while (isspace((unsigned char)*texto))
            texto++;
        fin = texto + strlen(texto);
        while (fin > texto && isspace((unsigned char)fin[-1]))
            fin--;
        *fin = '\0';

        valido = EsNumero(texto);
        if (valido) {
            valor = strtod(texto, NULL);
            valido = (valor >= minimo) && (valor <= maximo);
        }
        if (!valido)
            printf("  Dato invalido: escriba un numero dentro del rango indicado.\n");
    }
    return valor;
}

/* Pide los tres parametros del salto. */
static void LeerDatos(double *masaParacaidista, double *masaEquipo, double *altura)
{
    printf("Datos del salto\n");
    *masaParacaidista = LeerReal("  Peso del paracaidista (0.001 a 100000 kg): ",
                                 DATO_MINIMO, DATO_MAXIMO);
    *masaEquipo       = LeerReal("  Peso de la impedimenta    (0 a 100000 kg): ",
                                 0.0, DATO_MAXIMO);
    *altura           = LeerReal("  Altura de salto       (0.001 a 100000 m) : ",
                                 DATO_MINIMO, DATO_MAXIMO);
}

/* ---------------------------------------------------------------- */
/* Modelo fisico                                                    */
/* ---------------------------------------------------------------- */

/* W = (m_p + m_e) * g, en newtons. */
static double CalcularPeso(double masaParacaidista, double masaEquipo)
{
    return (masaParacaidista + masaEquipo) * G;
}

/* tau = W / (beta g): tiempo en que la velocidad se acerca a W/beta. */
static double ConstanteTiempo(double peso, double beta)
{
    return peso / (beta * G);
}

/* Velocidad al llegar al suelo sin paracaidas: sqrt(2 g H). */
static double VelocidadCaidaLibre(double altura)
{
    return sqrt(2.0 * G * altura);
}

/* dv/dt = g - (beta g / W) v */
static double Aceleracion(double v, double peso, double beta)
{
    return G - (beta * G / peso) * v;
}

/* ---------------------------------------------------------------- */
/* Solucion analitica (solo como referencia para medir el error)    */
/* ---------------------------------------------------------------- */

/* v(t) = (W/beta) (1 - e^(-t/tau)) */
static double VelocidadExacta(double t, double peso, double beta)
{
    double tau = ConstanteTiempo(peso, beta);
    return (peso / beta) * (1.0 - exp(-t / tau));
}

/* x(t) = (W/beta) (t + tau e^(-t/tau) - tau) */
static double DistanciaExacta(double t, double peso, double beta)
{
    double tau = ConstanteTiempo(peso, beta);
    return (peso / beta) * (t + tau * exp(-t / tau) - tau);
}

/* ---------------------------------------------------------------- */
/* Solucion numerica: Runge-Kutta de cuarto orden                   */
/* ---------------------------------------------------------------- */

/* Paso h: 1/20 de la escala de tiempo mas corta del salto
 * (tau, o el tiempo de caida libre sqrt(2H/g)). */
static double CalcularPaso(double peso, double beta, double altura)
{
    double tCaidaLibre = sqrt(2.0 * altura / G);
    return fmin(ConstanteTiempo(peso, beta), tCaidaLibre) / PASOS_POR_ESCALA;
}

/* Un paso RK4 del sistema dx/dt = v, dv/dt = Aceleracion(v).
 * Los incrementos k1v, ..., k4v corresponden a la velocidad y
 * k1x, ..., k4x, a la posicion. */
static void PasoRK4(double h, double peso, double beta, double *x, double *v)
{
    double k1v = h * Aceleracion(*v,             peso, beta);
    double k1x = h * (*v);
    double k2v = h * Aceleracion(*v + k1v / 2.0, peso, beta);
    double k2x = h * (*v + k1v / 2.0);
    double k3v = h * Aceleracion(*v + k2v / 2.0, peso, beta);
    double k3x = h * (*v + k2v / 2.0);
    double k4v = h * Aceleracion(*v + k3v,       peso, beta);
    double k4x = h * (*v + k3v);

    *x += (k1x + 2.0 * k2x + 2.0 * k3x + k4x) / 6.0;
    *v += (k1v + 2.0 * k2v + 2.0 * k3v + k4v) / 6.0;
}

/* Integra desde el reposo hasta tocar el suelo (x = H).
 * El ultimo paso se pasa del suelo: se repite desde el punto anterior con
 * un paso s mas corto, corregido con el metodo de Newton (dx/ds = v)
 * hasta que termina en x = H. */
static void SimularCaida(double peso, double beta, double altura,
                         double *tAterrizaje, double *vAterrizaje)
{
    double h = CalcularPaso(peso, beta, altura);
    double t = 0.0, x = 0.0, v = 0.0;
    double xAnterior = 0.0, vAnterior = 0.0;
    double s;

    while (x < altura) {
        xAnterior = x;
        vAnterior = v;
        PasoRK4(h, peso, beta, &x, &v);
        t += h;
    }

    s = h;
    while (fabs(x - altura) > TOLERANCIA_SUELO * altura) {
        s = s - (x - altura) / v;
        x = xAnterior;
        v = vAnterior;
        PasoRK4(s, peso, beta, &x, &v);
    }

    *tAterrizaje = t - h + s;
    *vAterrizaje = v;
}

/* ---------------------------------------------------------------- */
/* Busqueda de beta por biseccion                                   */
/* ---------------------------------------------------------------- */

/* Beta con el que se aterriza a vObjetivo.
 * La velocidad nunca supera W/beta, asi que la raiz esta en [0, W/vObjetivo].
 * Requiere VelocidadCaidaLibre(H) > vObjetivo (lo revisa el programa principal). */
static double BuscarBeta(double peso, double altura, double vObjetivo)
{
    double betaInf = 0.0;
    double betaSup = peso / vObjetivo;
    double betaMedio = betaSup / 2.0;
    double tAterrizaje, vAterrizaje;

    while (betaSup - betaInf > TOLERANCIA_BETA * betaSup) {
        betaMedio = (betaInf + betaSup) / 2.0;
        SimularCaida(peso, betaMedio, altura, &tAterrizaje, &vAterrizaje);
        if (vAterrizaje > vObjetivo)
            betaInf = betaMedio;   /* frena poco: hace falta mas beta  */
        else
            betaSup = betaMedio;   /* frena de mas: hace falta menos   */
    }
    return betaMedio;
}

/* ---------------------------------------------------------------- */
/* Salida de resultados                                             */
/* ---------------------------------------------------------------- */

static void ImprimirResultados(double peso, double beta,
                               double tAterrizaje, double vAterrizaje)
{
    printf("\nResultados\n");
    printf("  Peso combinado W          : %12.4f N\n", peso);
    printf("  Constante beta            : %12.4f kg/s\n", beta);
    printf("  Velocidad limite W/beta   : %12.4f m/s\n", peso / beta);
    printf("  Tiempo de caida           : %12.4f s\n", tAterrizaje);
    printf("  Velocidad de aterrizaje   : %12.4f m/s (%.4f km/h)\n",
           vAterrizaje, vAterrizaje * KMH_POR_MS);
}

/* Una fila: tiempo, v y x por RK4 junto a los valores exactos. */
static void ImprimirFila(double t, double x, double v, double peso, double beta)
{
    printf("%10.3f%12.6f%12.6f%14.4f%14.4f\n",
           t, v, VelocidadExacta(t, peso, beta), x, DistanciaExacta(t, peso, beta));
}

/* Tabla de 0 a tFinal: RK4 contra la solucion analitica. */
static void ImprimirTabla(const char *titulo, double peso, double beta,
                          double altura, double tFinal)
{
    double intervalo = tFinal / FILAS_TABLA;
    long pasosPorFila = (long)ceil(intervalo / CalcularPaso(peso, beta, altura));
    double h = intervalo / pasosPorFila;
    double t = 0.0, x = 0.0, v = 0.0;
    int fila;
    long paso;

    printf("\n%s\n", titulo);
    printf("%10s%12s%12s%14s%14s\n", "t (s)", "v RK4", "v exacta", "x RK4", "x exacta");
    ImprimirFila(t, x, v, peso, beta);
    for (fila = 1; fila <= FILAS_TABLA; fila++) {
        for (paso = 1; paso <= pasosPorFila; paso++)
            PasoRK4(h, peso, beta, &x, &v);
        t = fila * intervalo;
        ImprimirFila(t, x, v, peso, beta);
    }
}

/* ---------------------------------------------------------------- */
/* Programa principal                                               */
/* ---------------------------------------------------------------- */

int main(void)
{
    double masaParacaidista, masaEquipo, altura;
    double peso, vObjetivo, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicio;

    printf("Caida amortiguada de un paracaidista (C)\n\n");
    LeerDatos(&masaParacaidista, &masaEquipo, &altura);

    peso = CalcularPeso(masaParacaidista, masaEquipo);
    vObjetivo = V_OBJETIVO_KMH / KMH_POR_MS;
    vCaidaLibre = VelocidadCaidaLibre(altura);

    if (vCaidaLibre <= vObjetivo) {
        printf("\nEn caida libre se llega a %.4f km/h: no hace falta paracaidas.\n",
               vCaidaLibre * KMH_POR_MS);
    } else {
        beta = BuscarBeta(peso, altura, vObjetivo);
        SimularCaida(peso, beta, altura, &tAterrizaje, &vAterrizaje);
        ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje);

        tInicio = TAUS_INICIO * ConstanteTiempo(peso, beta);
        if (tInicio < tAterrizaje)
            ImprimirTabla("Fase inicial (5 tau): RK4 contra solucion exacta",
                          peso, beta, altura, tInicio);
        ImprimirTabla("Caida completa: RK4 contra solucion exacta",
                      peso, beta, altura, tAterrizaje);
    }
    return EXIT_SUCCESS;
}
