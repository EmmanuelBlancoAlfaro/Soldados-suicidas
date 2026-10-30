/*
 * paracaidas.c
 *
 * Proyecto Programado 1 - IC4700 Lenguajes de Programacion
 * Caida amortiguada de un paracaidista (version en C).
 *
 * Resuelve el problema de valor inicial
 *
 *     (W/g) dv/dt = W - beta*v,   v(0) = 0
 *           dx/dt = v,            x(0) = 0
 *
 * con el metodo de Runge-Kutta de cuarto orden, y busca por biseccion el
 * valor de beta con el que el paracaidista llega al suelo a 8 km/h.
 * La solucion analitica se usa solo como referencia para medir el error.
 *
 * El diseno sigue los diagramas de Nassi-Shneiderman de ../Diagramas:
 * cada modulo hace una sola tarea y se comunica solo por parametros.
 *
 * Compilacion: gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm
 */

#include <ctype.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ------------------------------------------------------------------------- */
/* Constantes del modelo y del metodo                                        */
/* ------------------------------------------------------------------------- */

#define G                9.81              /* gravedad (m/s^2)                */
#define FACTOR_KMH       3.6               /* 1 m/s = 3.6 km/h                */
#define V_OBJETIVO       (8.0 / FACTOR_KMH) /* velocidad de aterrizaje (m/s)  */
#define TOLERANCIA_BETA  1e-9              /* ancho relativo final de beta    */
#define TOLERANCIA_SUELO 1e-12             /* distancia relativa al suelo     */
#define PASO_MAXIMO      0.01              /* paso de integracion maximo (s)  */
#define DIVISIONES_TAU   20.0              /* pasos por constante de tiempo   */
#define TAUS_INICIALES   5.0               /* duracion de la fase inicial     */
#define FILAS_TABLA      20                /* intervalos de la tabla          */
#define HOLGURA_PASOS    1e-6              /* margen de redondeo en el techo  */
#define VALOR_MINIMO     0.001             /* menor dato aceptado (kg o m)    */
#define VALOR_MAXIMO     100000.0          /* mayor dato aceptado (kg o m)    */
#define LONGITUD_LINEA   128               /* tamano del bufer de entrada     */

/* ------------------------------------------------------------------------- */
/* Entrada de datos                                                          */
/* ------------------------------------------------------------------------- */

/* Indica si el texto tiene la forma  [signo] digitos [. digitos]
 * [(e|E) [signo] digitos], con al menos un digito en la mantisa.
 * El '\0' que cierra la cadena hace de centinela: ningun recorrido lo pasa. */
static int EsNumeroDecimal(const char *texto)
{
    int i = 0;
    int digitosMantisa = 0, digitosExponente = 0;
    int valido;

    if (texto[i] == '+' || texto[i] == '-')
        i++;
    while (isdigit((unsigned char)texto[i])) {
        i++;
        digitosMantisa++;
    }
    if (texto[i] == '.') {
        i++;
        while (isdigit((unsigned char)texto[i])) {
            i++;
            digitosMantisa++;
        }
    }
    valido = (digitosMantisa > 0);

    if (valido && (texto[i] == 'e' || texto[i] == 'E')) {
        i++;
        if (texto[i] == '+' || texto[i] == '-')
            i++;
        while (isdigit((unsigned char)texto[i])) {
            i++;
            digitosExponente++;
        }
        valido = (digitosExponente > 0);
    }

    return valido && (texto[i] == '\0');
}

/* Muestra el mensaje y lee un numero real entre VALOR_MINIMO y VALOR_MAXIMO;
 * repite hasta que el usuario escriba uno valido. Termina el programa si se
 * acaba la entrada. */
static double LeerReal(const char *mensaje)
{
    char linea[LONGITUD_LINEA];
    char *texto, *fin;
    double valor = 0.0;
    int valido = 0;

    do {
        printf("%s", mensaje);
        fflush(stdout);

        if (fgets(linea, sizeof linea, stdin) == NULL) {
            printf("\n");
            fprintf(stderr, "Error: la entrada termino antes de tiempo.\n");
            exit(EXIT_FAILURE);
        }

        /* Quitar los espacios en blanco del inicio y del final. */
        texto = linea;
        while (isspace((unsigned char)*texto))
            texto++;
        fin = texto + strlen(texto);
        while (fin > texto && isspace((unsigned char)fin[-1]))
            fin--;
        *fin = '\0';

        valido = 0;
        if (EsNumeroDecimal(texto)) {
            valor = strtod(texto, NULL);
            valido = (valor >= VALOR_MINIMO) && (valor <= VALOR_MAXIMO);
        }
        if (!valido)
            printf("  Valor invalido: escriba un numero entre %.3f y %.0f.\n",
                   VALOR_MINIMO, VALOR_MAXIMO);
    } while (!valido);

    return valor;
}

/* Pide los tres parametros del salto. */
static void LeerDatos(double *masaParacaidista, double *masaEquipo, double *altura)
{
    printf("Datos del salto\n");
    *masaParacaidista = LeerReal("  Masa del paracaidista (kg) : ");
    *masaEquipo       = LeerReal("  Masa de la impedimenta (kg): ");
    *altura           = LeerReal("  Altura de salto (m)        : ");
}

/* ------------------------------------------------------------------------- */
/* Modelo fisico                                                             */
/* ------------------------------------------------------------------------- */

/* Peso combinado W = (m_p + m_e) g, en newtons. */
static double CalcularPeso(double masaParacaidista, double masaEquipo)
{
    return (masaParacaidista + masaEquipo) * G;
}

/* Constante de tiempo tau = W / (beta g): en unos 5 tau la velocidad
 * alcanza practicamente la velocidad limite W / beta. */
static double ConstanteTiempo(double peso, double beta)
{
    return peso / (beta * G);
}

/* Paso de integracion: una fraccion de la constante de tiempo, para que
 * RK4 sea estable y preciso, sin pasar de PASO_MAXIMO. */
static double CalcularPaso(double peso, double beta)
{
    return fmin(PASO_MAXIMO, ConstanteTiempo(peso, beta) / DIVISIONES_TAU);
}

/* f_v(t, v) = g - (beta g / W) v : la ley de Newton despejada para dv/dt. */
static double DerivadaVelocidad(double t, double v, double peso, double beta)
{
    (void)t;    /* el sistema es autonomo: f no depende explicitamente de t */
    return G - (beta * G / peso) * v;
}

/* f_x(t, v) = v : la distancia es la integral de la velocidad. */
static double DerivadaPosicion(double t, double v)
{
    (void)t;
    return v;
}

/* ------------------------------------------------------------------------- */
/* Solucion analitica (forma 1), usada como referencia                       */
/* ------------------------------------------------------------------------- */

/* v(t) = (W/beta) (1 - e^(-beta g t / W)) */
static double VelocidadAnalitica(double t, double peso, double beta)
{
    return (peso / beta) * (1.0 - exp(-beta * G * t / peso));
}

/* x(t) = (W/beta) (t + tau e^(-t/tau) - tau),  con tau = W / (beta g) */
static double DistanciaAnalitica(double t, double peso, double beta)
{
    double tau = ConstanteTiempo(peso, beta);

    return (peso / beta) * (t + tau * exp(-t / tau) - tau);
}

/* ------------------------------------------------------------------------- */
/* Solucion numerica (forma 2): Runge-Kutta de cuarto orden                  */
/* ------------------------------------------------------------------------- */

/* Avanza un paso h del sistema (x, v) desde el instante t.
 * kNv son los incrementos de la velocidad y kNx los de la posicion. */
static void PasoRK4(double t, double h, double peso, double beta,
                    double *x, double *v)
{
    double k1v = h * DerivadaVelocidad(t,           *v,             peso, beta);
    double k1x = h * DerivadaPosicion (t,           *v);
    double k2v = h * DerivadaVelocidad(t + h / 2.0, *v + k1v / 2.0, peso, beta);
    double k2x = h * DerivadaPosicion (t + h / 2.0, *v + k1v / 2.0);
    double k3v = h * DerivadaVelocidad(t + h / 2.0, *v + k2v / 2.0, peso, beta);
    double k3x = h * DerivadaPosicion (t + h / 2.0, *v + k2v / 2.0);
    double k4v = h * DerivadaVelocidad(t + h,       *v + k3v,       peso, beta);
    double k4x = h * DerivadaPosicion (t + h,       *v + k3v);

    *x += (k1x + 2.0 * k2x + 2.0 * k3x + k4x) / 6.0;
    *v += (k1v + 2.0 * k2v + 2.0 * k3v + k4v) / 6.0;
}

/* Simula la caida desde el reposo hasta recorrer la altura H y devuelve el
 * instante y la velocidad del aterrizaje. El ultimo paso termina mas alla
 * del suelo (x >= H): se repite desde el punto anterior con un paso s mas
 * corto, que se corrige con el metodo de Newton (dx/ds = v) hasta que el
 * paso termina en x = H. Como x crece y es convexa, s baja hacia la raiz. */
static void SimularCaida(double peso, double beta, double altura,
                         double *tAterrizaje, double *vAterrizaje)
{
    double h = CalcularPaso(peso, beta);
    double t = 0.0, x = 0.0, v = 0.0;
    double tAnterior = 0.0, xAnterior = 0.0, vAnterior = 0.0;
    double s;

    while (x < altura) {
        tAnterior = t;
        xAnterior = x;
        vAnterior = v;
        PasoRK4(t, h, peso, beta, &x, &v);
        t += h;
    }

    s = h;
    while (fabs(x - altura) > TOLERANCIA_SUELO * altura) {
        s -= (x - altura) / v;
        x = xAnterior;
        v = vAnterior;
        PasoRK4(tAnterior, s, peso, beta, &x, &v);
    }

    *tAterrizaje = tAnterior + s;
    *vAterrizaje = v;
}

/* ------------------------------------------------------------------------- */
/* Tecnica computacional: busqueda de beta por biseccion                     */
/* ------------------------------------------------------------------------- */

/* Devuelve el beta con el que la velocidad de aterrizaje es vObjetivo.
 * Esa velocidad decrece al crecer beta y nunca supera la velocidad limite
 * W/beta (ahi la aceleracion se anula), asi que con beta = W/vObjetivo se
 * aterriza mas lento que vObjetivo: la raiz esta en [0, W/vObjetivo].
 * Se biseca ese intervalo hasta que su ancho relativo es menor que
 * TOLERANCIA_BETA. Requiere que en caida libre se llegue a mas de vObjetivo. */
static double BuscarBeta(double peso, double altura, double vObjetivo)
{
    double betaInf = 0.0;
    double betaSup = peso / vObjetivo;
    double betaMedio, tAterrizaje, vAterrizaje;

    /* Conservar la mitad del intervalo donde cambia el signo. */
    while (betaSup - betaInf > TOLERANCIA_BETA * betaSup) {
        betaMedio = (betaInf + betaSup) / 2.0;
        SimularCaida(peso, betaMedio, altura, &tAterrizaje, &vAterrizaje);
        if (vAterrizaje > vObjetivo)
            betaInf = betaMedio;
        else
            betaSup = betaMedio;
    }

    return (betaInf + betaSup) / 2.0;
}

/* ------------------------------------------------------------------------- */
/* Salida de resultados                                                      */
/* ------------------------------------------------------------------------- */

/* Resumen del salto con el beta encontrado. */
static void ImprimirResultados(double peso, double beta,
                               double tAterrizaje, double vAterrizaje)
{
    double vLimite = peso / beta;

    printf("\nResultados\n");
    printf("  Peso combinado W              : %12.4f N\n", peso);
    printf("  Velocidad objetivo            : %12.4f m/s (%.4f km/h)\n",
           V_OBJETIVO, V_OBJETIVO * FACTOR_KMH);
    printf("  Constante del paracaidas beta : %12.4f N*s/m\n", beta);
    printf("  Velocidad limite W/beta       : %12.4f m/s (%.4f km/h)\n",
           vLimite, vLimite * FACTOR_KMH);
    printf("  Tiempo de caida               : %12.4f s\n", tAterrizaje);
    printf("  Velocidad de aterrizaje (RK4) : %12.4f m/s (%.4f km/h)\n",
           vAterrizaje, vAterrizaje * FACTOR_KMH);
}

/* Una fila de la tabla: valores RK4, valores exactos y errores absolutos. */
static void ImprimirFila(double t, double x, double v, double peso, double beta)
{
    double vExacta = VelocidadAnalitica(t, peso, beta);
    double xExacta = DistanciaAnalitica(t, peso, beta);

    printf("%10.3f%12.6f%12.6f%10.2E%12.4f%12.4f%10.2E\n",
           t, v, vExacta, fabs(v - vExacta), x, xExacta, fabs(x - xExacta));
}

/* Compara RK4 con la solucion analitica desde el salto (t = 0) hasta tFinal,
 * en FILAS_TABLA intervalos iguales. Cada intervalo se recorre con varios
 * pasos RK4, ninguno mayor que el paso usado en la simulacion. HOLGURA_PASOS
 * evita que el redondeo agregue un paso cuando el cociente es entero. */
static void ImprimirTabla(const char *titulo, double peso, double beta, double tFinal)
{
    double intervalo = tFinal / FILAS_TABLA;
    int pasosPorFila = (int)ceil(intervalo / CalcularPaso(peso, beta) - HOLGURA_PASOS);
    double h = intervalo / pasosPorFila;
    double t = 0.0, x = 0.0, v = 0.0;
    int fila, paso;

    printf("\n%s\n", titulo);
    printf("%10s%12s%12s%10s%12s%12s%10s\n",
           "t (s)", "v RK4", "v exacta", "error", "x RK4", "x exacta", "error");
    printf("%10s%12s%12s%10s%12s%12s%10s\n",
           "", "(m/s)", "(m/s)", "", "(m)", "(m)", "");

    ImprimirFila(t, x, v, peso, beta);
    for (fila = 1; fila <= FILAS_TABLA; fila++) {
        for (paso = 1; paso <= pasosPorFila; paso++) {
            PasoRK4(t, h, peso, beta, &x, &v);
            t += h;
        }
        ImprimirFila(t, x, v, peso, beta);
    }
}

/* ------------------------------------------------------------------------- */
/* Programa principal                                                        */
/* ------------------------------------------------------------------------- */

int main(void)
{
    double masaParacaidista, masaEquipo, altura;
    double peso, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicial;

    printf("Caida amortiguada de un paracaidista: RK4 + biseccion\n\n");

    LeerDatos(&masaParacaidista, &masaEquipo, &altura);
    peso = CalcularPeso(masaParacaidista, masaEquipo);
    vCaidaLibre = sqrt(2.0 * G * altura);

    if (vCaidaLibre <= V_OBJETIVO) {
        printf("\nDesde %.4f m se llega al suelo a %.4f km/h aun en caida libre:\n"
               "no hace falta paracaidas para aterrizar a %.1f km/h.\n",
               altura, vCaidaLibre * FACTOR_KMH, V_OBJETIVO * FACTOR_KMH);
    } else {
        beta = BuscarBeta(peso, altura, V_OBJETIVO);
        SimularCaida(peso, beta, altura, &tAterrizaje, &vAterrizaje);
        ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje);

        tInicial = fmin(TAUS_INICIALES * ConstanteTiempo(peso, beta), tAterrizaje);
        ImprimirTabla("RK4 contra solucion analitica: fase inicial (5 tau)",
                      peso, beta, tInicial);
        ImprimirTabla("RK4 contra solucion analitica: caida completa",
                      peso, beta, tAterrizaje);
    }

    return EXIT_SUCCESS;
}
