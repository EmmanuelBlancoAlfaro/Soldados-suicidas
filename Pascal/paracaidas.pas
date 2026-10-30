{
  paracaidas.pas

  Proyecto Programado 1 - IC4700 Lenguajes de Programacion
  Caida amortiguada de un paracaidista (version en Pascal).

  Resuelve el problema de valor inicial

      (W/g) dv/dt = W - beta*v,   v(0) = 0
            dx/dt = v,            x(0) = 0

  con el metodo de Runge-Kutta de cuarto orden, y busca por biseccion el
  valor de beta con el que el paracaidista llega al suelo a 8 km/h.
  La solucion analitica se usa solo como referencia para medir el error.

  El diseno sigue los diagramas de Nassi-Shneiderman de ../Diagramas:
  cada modulo hace una sola tarea y se comunica solo por parametros.

  Compilacion: fpc -O2 paracaidas.pas
}
program Paracaidas;

uses
  Math, SysUtils;

{ ------------------------------------------------------------------------- }
{ Constantes del modelo y del metodo                                        }
{ ------------------------------------------------------------------------- }

{ Las constantes reales se declaran Double: sin el tipo, Free Pascal las
  guarda como Extended (80 bits) y las expresiones que las usan se evaluan
  con esa precision, distinta de la de C y Fortran. }
const
  G                = Double(9.81);             { gravedad (m/s^2)          }
  FACTOR_KMH       = Double(3.6);              { 1 m/s = 3.6 km/h          }
  V_OBJETIVO       = Double(8.0 / FACTOR_KMH); { aterrizaje (m/s)          }
  TOLERANCIA_BETA  = Double(1.0E-9);           { ancho relativo de beta    }
  TOLERANCIA_SUELO = Double(1.0E-12);          { distancia rel. al suelo   }
  PASO_MAXIMO      = Double(0.01);             { paso maximo (s)           }
  DIVISIONES_TAU   = Double(20.0);             { pasos por tau             }
  TAUS_INICIALES   = Double(5.0);              { duracion de fase inicial  }
  FILAS_TABLA      = 20;                       { intervalos de la tabla    }
  HOLGURA_PASOS    = Double(1.0E-6);           { margen de redondeo, techo }
  VALOR_MINIMO     = Double(0.001);            { menor dato (kg o m)       }
  VALOR_MAXIMO     = Double(100000.0);         { mayor dato (kg o m)       }

{ ------------------------------------------------------------------------- }
{ Entrada de datos                                                          }
{ ------------------------------------------------------------------------- }

{ Indica si el texto tiene la forma  [signo] digitos [. digitos]
  [(e|E) [signo] digitos], con al menos un digito en la mantisa.
  El texto termina en un espacio centinela: ningun recorrido lo pasa. }
function EsNumeroDecimal(const texto: AnsiString): Boolean;
var
  i, digitosMantisa, digitosExponente: Longint;
  valido: Boolean;
begin
  i := 1;
  digitosMantisa := 0;
  digitosExponente := 0;

  if texto[i] in ['+', '-'] then
    i := i + 1;
  while texto[i] in ['0'..'9'] do
  begin
    i := i + 1;
    digitosMantisa := digitosMantisa + 1;
  end;
  if texto[i] = '.' then
  begin
    i := i + 1;
    while texto[i] in ['0'..'9'] do
    begin
      i := i + 1;
      digitosMantisa := digitosMantisa + 1;
    end;
  end;
  valido := digitosMantisa > 0;

  if valido and (texto[i] in ['e', 'E']) then
  begin
    i := i + 1;
    if texto[i] in ['+', '-'] then
      i := i + 1;
    while texto[i] in ['0'..'9'] do
    begin
      i := i + 1;
      digitosExponente := digitosExponente + 1;
    end;
    valido := digitosExponente > 0;
  end;

  EsNumeroDecimal := valido and (i = Length(texto));
end;

{ Muestra el mensaje y lee un numero real entre VALOR_MINIMO y VALOR_MAXIMO;
  repite hasta que el usuario escriba uno valido. Termina el programa si se
  acaba la entrada. }
function LeerReal(const mensaje: string): Double;
var
  linea, texto: AnsiString;
  valor: Double;
  codigo: Integer;
  valido: Boolean;
begin
  valor := 0.0;
  repeat
    Write(mensaje);

    if EOF(Input) then
    begin
      WriteLn;
      WriteLn(StdErr, 'Error: la entrada termino antes de tiempo.');
      Halt(1);
    end;

    ReadLn(linea);
    texto := Trim(linea);

    valido := False;
    if EsNumeroDecimal(texto + ' ') then
    begin
      Val(texto, valor, codigo);
      valido := (codigo = 0) and (valor >= VALOR_MINIMO)
                and (valor <= VALOR_MAXIMO);
    end;
    if not valido then
      WriteLn('  Valor invalido: escriba un numero entre ', VALOR_MINIMO:0:3,
              ' y ', VALOR_MAXIMO:0:0, '.');
  until valido;

  LeerReal := valor;
end;

{ Pide los tres parametros del salto. }
procedure LeerDatos(var masaParacaidista, masaEquipo, altura: Double);
begin
  WriteLn('Datos del salto');
  masaParacaidista := LeerReal('  Masa del paracaidista (kg) : ');
  masaEquipo       := LeerReal('  Masa de la impedimenta (kg): ');
  altura           := LeerReal('  Altura de salto (m)        : ');
end;

{ ------------------------------------------------------------------------- }
{ Modelo fisico                                                             }
{ ------------------------------------------------------------------------- }

{ Peso combinado W = (m_p + m_e) g, en newtons. }
function CalcularPeso(masaParacaidista, masaEquipo: Double): Double;
begin
  CalcularPeso := (masaParacaidista + masaEquipo) * G;
end;

{ Constante de tiempo tau = W / (beta g): en unos 5 tau la velocidad
  alcanza practicamente la velocidad limite W / beta. }
function ConstanteTiempo(peso, beta: Double): Double;
begin
  ConstanteTiempo := peso / (beta * G);
end;

{ Paso de integracion: una fraccion de la constante de tiempo, para que
  RK4 sea estable y preciso, sin pasar de PASO_MAXIMO. }
function CalcularPaso(peso, beta: Double): Double;
begin
  CalcularPaso := Min(PASO_MAXIMO, ConstanteTiempo(peso, beta) / DIVISIONES_TAU);
end;

{ f_v(t, v) = g - (beta g / W) v : la ley de Newton despejada para dv/dt.
  El sistema es autonomo: f no depende explicitamente de t. }
function DerivadaVelocidad(t, v, peso, beta: Double): Double;
begin
  DerivadaVelocidad := G - (beta * G / peso) * v;
end;

{ f_x(t, v) = v : la distancia es la integral de la velocidad. }
function DerivadaPosicion(t, v: Double): Double;
begin
  DerivadaPosicion := v;
end;

{ ------------------------------------------------------------------------- }
{ Solucion analitica (forma 1), usada como referencia                       }
{ ------------------------------------------------------------------------- }

{ Exp devuelve Extended en Free Pascal: su resultado se guarda en un Double
  para que el resto de la expresion se calcule en doble precision, como en
  C y Fortran. }

{ v(t) = (W/beta) (1 - e^(-beta g t / W)) }
function VelocidadAnalitica(t, peso, beta: Double): Double;
var
  exponencial: Double;
begin
  exponencial := Exp(-beta * G * t / peso);
  VelocidadAnalitica := (peso / beta) * (1.0 - exponencial);
end;

{ x(t) = (W/beta) (t + tau e^(-t/tau) - tau),  con tau = W / (beta g) }
function DistanciaAnalitica(t, peso, beta: Double): Double;
var
  tau, exponencial: Double;
begin
  tau := ConstanteTiempo(peso, beta);
  exponencial := Exp(-t / tau);
  DistanciaAnalitica := (peso / beta) * (t + tau * exponencial - tau);
end;

{ ------------------------------------------------------------------------- }
{ Solucion numerica (forma 2): Runge-Kutta de cuarto orden                  }
{ ------------------------------------------------------------------------- }

{ Avanza un paso h del sistema (x, v) desde el instante t.
  kNv son los incrementos de la velocidad y kNx los de la posicion. }
procedure PasoRK4(t, h, peso, beta: Double; var x, v: Double);
var
  k1v, k1x, k2v, k2x, k3v, k3x, k4v, k4x: Double;
begin
  k1v := h * DerivadaVelocidad(t,           v,             peso, beta);
  k1x := h * DerivadaPosicion (t,           v);
  k2v := h * DerivadaVelocidad(t + h / 2.0, v + k1v / 2.0, peso, beta);
  k2x := h * DerivadaPosicion (t + h / 2.0, v + k1v / 2.0);
  k3v := h * DerivadaVelocidad(t + h / 2.0, v + k2v / 2.0, peso, beta);
  k3x := h * DerivadaPosicion (t + h / 2.0, v + k2v / 2.0);
  k4v := h * DerivadaVelocidad(t + h,       v + k3v,       peso, beta);
  k4x := h * DerivadaPosicion (t + h,       v + k3v);

  x := x + (k1x + 2.0 * k2x + 2.0 * k3x + k4x) / 6.0;
  v := v + (k1v + 2.0 * k2v + 2.0 * k3v + k4v) / 6.0;
end;

{ Simula la caida desde el reposo hasta recorrer la altura H y devuelve el
  instante y la velocidad del aterrizaje. El ultimo paso termina mas alla
  del suelo (x >= H): se repite desde el punto anterior con un paso s mas
  corto, que se corrige con el metodo de Newton (dx/ds = v) hasta que el
  paso termina en x = H. Como x crece y es convexa, s baja hacia la raiz. }
procedure SimularCaida(peso, beta, altura: Double;
                       var tAterrizaje, vAterrizaje: Double);
var
  h, t, x, v, tAnterior, xAnterior, vAnterior, s: Double;
begin
  h := CalcularPaso(peso, beta);
  t := 0.0;
  x := 0.0;
  v := 0.0;
  tAnterior := 0.0;
  xAnterior := 0.0;
  vAnterior := 0.0;

  while x < altura do
  begin
    tAnterior := t;
    xAnterior := x;
    vAnterior := v;
    PasoRK4(t, h, peso, beta, x, v);
    t := t + h;
  end;

  s := h;
  while Abs(x - altura) > TOLERANCIA_SUELO * altura do
  begin
    s := s - (x - altura) / v;
    x := xAnterior;
    v := vAnterior;
    PasoRK4(tAnterior, s, peso, beta, x, v);
  end;

  tAterrizaje := tAnterior + s;
  vAterrizaje := v;
end;

{ ------------------------------------------------------------------------- }
{ Tecnica computacional: busqueda de beta por biseccion                     }
{ ------------------------------------------------------------------------- }

{ Devuelve el beta con el que la velocidad de aterrizaje es vObjetivo.
  Esa velocidad decrece al crecer beta y nunca supera la velocidad limite
  W/beta (ahi la aceleracion se anula), asi que con beta = W/vObjetivo se
  aterriza mas lento que vObjetivo: la raiz esta en [0, W/vObjetivo].
  Se biseca ese intervalo hasta que su ancho relativo es menor que
  TOLERANCIA_BETA. Requiere que en caida libre se llegue a mas de vObjetivo. }
function BuscarBeta(peso, altura, vObjetivo: Double): Double;
var
  betaInf, betaSup, betaMedio, tAterrizaje, vAterrizaje: Double;
begin
  betaInf := 0.0;
  betaSup := peso / vObjetivo;

  { Conservar la mitad del intervalo donde cambia el signo. }
  while betaSup - betaInf > TOLERANCIA_BETA * betaSup do
  begin
    betaMedio := (betaInf + betaSup) / 2.0;
    SimularCaida(peso, betaMedio, altura, tAterrizaje, vAterrizaje);
    if vAterrizaje > vObjetivo then
      betaInf := betaMedio
    else
      betaSup := betaMedio;
  end;

  BuscarBeta := (betaInf + betaSup) / 2.0;
end;

{ ------------------------------------------------------------------------- }
{ Salida de resultados                                                      }
{ ------------------------------------------------------------------------- }

{ Resumen del salto con el beta encontrado. }
procedure ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje: Double);
var
  vLimite: Double;
begin
  vLimite := peso / beta;

  WriteLn;
  WriteLn('Resultados');
  WriteLn('  Peso combinado W              : ', peso:12:4, ' N');
  WriteLn('  Velocidad objetivo            : ', V_OBJETIVO:12:4, ' m/s (',
          (V_OBJETIVO * FACTOR_KMH):0:4, ' km/h)');
  WriteLn('  Constante del paracaidas beta : ', beta:12:4, ' N*s/m');
  WriteLn('  Velocidad limite W/beta       : ', vLimite:12:4, ' m/s (',
          (vLimite * FACTOR_KMH):0:4, ' km/h)');
  WriteLn('  Tiempo de caida               : ', tAterrizaje:12:4, ' s');
  WriteLn('  Velocidad de aterrizaje (RK4) : ', vAterrizaje:12:4, ' m/s (',
          (vAterrizaje * FACTOR_KMH):0:4, ' km/h)');
end;

{ Una fila de la tabla: valores RK4, valores exactos y errores absolutos. }
procedure ImprimirFila(t, x, v, peso, beta: Double);
var
  vExacta, xExacta: Double;
begin
  vExacta := VelocidadAnalitica(t, peso, beta);
  xExacta := DistanciaAnalitica(t, peso, beta);

  WriteLn(t:10:3, v:12:6, vExacta:12:6,
          FloatToStrF(Abs(v - vExacta), ffExponent, 3, 2):10,
          x:12:4, xExacta:12:4,
          FloatToStrF(Abs(x - xExacta), ffExponent, 3, 2):10);
end;

{ Compara RK4 con la solucion analitica desde el salto (t = 0) hasta tFinal,
  en FILAS_TABLA intervalos iguales. Cada intervalo se recorre con varios
  pasos RK4, ninguno mayor que el paso usado en la simulacion. HOLGURA_PASOS
  evita que el redondeo agregue un paso cuando el cociente es entero.
  Los contadores son Longint porque en el modo por defecto de Free Pascal
  Integer es de 16 bits (hasta 32767): una caida larga necesita mas pasos. }
procedure ImprimirTabla(const titulo: string; peso, beta, tFinal: Double);
var
  intervalo, h, t, x, v: Double;
  pasosPorFila, fila, paso: Longint;
begin
  intervalo := tFinal / FILAS_TABLA;
  pasosPorFila := Ceil(intervalo / CalcularPaso(peso, beta) - HOLGURA_PASOS);
  h := intervalo / pasosPorFila;
  t := 0.0;
  x := 0.0;
  v := 0.0;

  WriteLn;
  WriteLn(titulo);
  WriteLn('t (s)':10, 'v RK4':12, 'v exacta':12, 'error':10,
          'x RK4':12, 'x exacta':12, 'error':10);
  WriteLn('':10, '(m/s)':12, '(m/s)':12, '':10, '(m)':12, '(m)':12, '':10);

  ImprimirFila(t, x, v, peso, beta);
  for fila := 1 to FILAS_TABLA do
  begin
    for paso := 1 to pasosPorFila do
    begin
      PasoRK4(t, h, peso, beta, x, v);
      t := t + h;
    end;
    ImprimirFila(t, x, v, peso, beta);
  end;
end;

{ ------------------------------------------------------------------------- }
{ Programa principal                                                        }
{ ------------------------------------------------------------------------- }

var
  masaParacaidista, masaEquipo, altura: Double;
  peso, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicial: Double;

begin
  { Aritmetica IEEE, como en C y Fortran: un desborde da +Inf en lugar de
    detener el programa con una excepcion (por ejemplo, al leer 1e400). }
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow,
                    exUnderflow, exPrecision]);

  WriteLn('Caida amortiguada de un paracaidista: RK4 + biseccion');
  WriteLn;

  LeerDatos(masaParacaidista, masaEquipo, altura);
  peso := CalcularPeso(masaParacaidista, masaEquipo);
  vCaidaLibre := Sqrt(2.0 * G * altura);

  if vCaidaLibre <= V_OBJETIVO then
  begin
    WriteLn;
    WriteLn('Desde ', altura:0:4, ' m se llega al suelo a ',
            (vCaidaLibre * FACTOR_KMH):0:4, ' km/h aun en caida libre:');
    WriteLn('no hace falta paracaidas para aterrizar a ',
            (V_OBJETIVO * FACTOR_KMH):0:1, ' km/h.');
  end
  else
  begin
    beta := BuscarBeta(peso, altura, V_OBJETIVO);
    SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje);
    ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje);

    tInicial := Min(TAUS_INICIALES * ConstanteTiempo(peso, beta), tAterrizaje);
    ImprimirTabla('RK4 contra solucion analitica: fase inicial (5 tau)',
                  peso, beta, tInicial);
    ImprimirTabla('RK4 contra solucion analitica: caida completa',
                  peso, beta, tAterrizaje);
  end;
end.
