{
  paracaidas.pas - Caida amortiguada de un paracaidista (version en Pascal)
  IC4700 Lenguajes de Programacion - Proyecto Programado 1

  Modelo:   (W/g) dv/dt = W - beta*v      v(0) = 0
                  dx/dt = v               x(0) = 0

  Se resuelve con Runge-Kutta de cuarto orden (RK4) y se busca por
  biseccion el beta con el que se aterriza a 8 km/h.
  Cada subprograma corresponde a un diagrama de Nassi-Shneiderman (../Diagramas).

  Compilar: fpc -O2 paracaidas.pas
}
program Paracaidas;

uses
  Math, SysUtils;

{ Los string son ShortString (hasta 255 caracteres). }

{ ---------------------------------------------------------------- }
{ Constantes                                                       }
{ Se fuerzan a Double para calcular con la misma precision que C.  }
{ ---------------------------------------------------------------- }

const
  G                = Double(9.81);   { gravedad (m/s^2)                      }
  KMH_POR_MS       = Double(3.6);    { 1 m/s = 3.6 km/h                      }
  V_OBJETIVO_KMH   = Double(8.0);    { velocidad de aterrizaje pedida (km/h) }
  PASOS_POR_ESCALA = Double(20.0);   { pasos RK4 por escala de tiempo        }
  TOLERANCIA_BETA  = Double(1.0E-9); { precision relativa de la biseccion    }
  TOLERANCIA_SUELO = Double(1.0E-12);{ distancia relativa al suelo           }
  DATO_MINIMO      = Double(0.001);  { menor masa (kg) o altura (m)          }
  DATO_MAXIMO      = Double(100000); { mayor dato: 100 km es el borde de la  }
                                     { atmosfera; arriba no hay aire         }
  FILAS_TABLA      = 20;             { filas de cada tabla de resultados     }
  TAUS_INICIO      = Double(5.0);    { duracion de la fase inicial, en tau   }

{ ---------------------------------------------------------------- }
{ Entrada de datos                                                 }
{ ---------------------------------------------------------------- }

{ Indica si el texto es un decimal simple: [-]digitos[.digitos]
  (Free Pascal evalua "and" en cortocircuito: no se lee fuera del texto). }
function EsNumero(const texto: string): Boolean;
var
  i, enteros, decimales: Integer;
begin
  i := 1;
  enteros := 0;
  decimales := 1;
  if (i <= Length(texto)) and (texto[i] = '-') then
    i := i + 1;
  while (i <= Length(texto)) and (texto[i] in ['0'..'9']) do
  begin
    i := i + 1;
    enteros := enteros + 1;
  end;
  if (i <= Length(texto)) and (texto[i] = '.') then
  begin
    i := i + 1;
    decimales := 0;
    while (i <= Length(texto)) and (texto[i] in ['0'..'9']) do
    begin
      i := i + 1;
      decimales := decimales + 1;
    end;
  end;
  EsNumero := (enteros > 0) and (decimales > 0) and (i > Length(texto));
end;

{ Pide un numero entre minimo y maximo; repite hasta recibir uno valido. }
function LeerReal(const mensaje: string; minimo, maximo: Double): Double;
var
  texto: string;
  valor: Double;
  codigo: Integer;
  valido: Boolean;
begin
  valor := 0.0;
  valido := False;
  while not valido do
  begin
    Write(mensaje);
    if EOF(Input) then
    begin
      WriteLn(StdErr, 'Error: no hay mas datos de entrada.');
      Halt(1);
    end;
    ReadLn(texto);
    texto := Trim(texto);
    valido := EsNumero(texto);
    if valido then
    begin
      Val(texto, valor, codigo);
      valido := (codigo = 0) and (valor >= minimo) and (valor <= maximo);
    end;
    if not valido then
      WriteLn('  Dato invalido: escriba un numero dentro del rango indicado.');
  end;
  LeerReal := valor;
end;

{ Pide los tres parametros del salto. }
procedure LeerDatos(var masaParacaidista, masaEquipo, altura: Double);
begin
  WriteLn('Datos del salto');
  masaParacaidista := LeerReal('  Peso del paracaidista (0.001 a 100000 kg): ',
                               DATO_MINIMO, DATO_MAXIMO);
  masaEquipo       := LeerReal('  Peso de la impedimenta    (0 a 100000 kg): ',
                               0.0, DATO_MAXIMO);
  altura           := LeerReal('  Altura de salto       (0.001 a 100000 m) : ',
                               DATO_MINIMO, DATO_MAXIMO);
end;

{ ---------------------------------------------------------------- }
{ Modelo fisico                                                    }
{ ---------------------------------------------------------------- }

{ W = (m_p + m_e) * g, en newtons. }
function CalcularPeso(masaParacaidista, masaEquipo: Double): Double;
begin
  CalcularPeso := (masaParacaidista + masaEquipo) * G;
end;

{ tau = W / (beta g): tiempo en que la velocidad se acerca a W/beta. }
function ConstanteTiempo(peso, beta: Double): Double;
begin
  ConstanteTiempo := peso / (beta * G);
end;

{ Velocidad al llegar al suelo sin paracaidas: sqrt(2 g H). }
function VelocidadCaidaLibre(altura: Double): Double;
begin
  VelocidadCaidaLibre := Sqrt(2.0 * G * altura);
end;

{ dv/dt = g - (beta g / W) v }
function Aceleracion(v, peso, beta: Double): Double;
begin
  Aceleracion := G - (beta * G / peso) * v;
end;

{ ---------------------------------------------------------------- }
{ Solucion analitica (solo como referencia para medir el error)    }
{ ---------------------------------------------------------------- }

{ v(t) = (W/beta) (1 - e^(-t/tau)) }
function VelocidadExacta(t, peso, beta: Double): Double;
var
  tau, e: Double;
begin
  tau := ConstanteTiempo(peso, beta);
  e := Exp(-t / tau);
  VelocidadExacta := (peso / beta) * (1.0 - e);
end;

{ x(t) = (W/beta) (t + tau e^(-t/tau) - tau) }
function DistanciaExacta(t, peso, beta: Double): Double;
var
  tau, e: Double;
begin
  tau := ConstanteTiempo(peso, beta);
  e := Exp(-t / tau);
  DistanciaExacta := (peso / beta) * (t + tau * e - tau);
end;

{ ---------------------------------------------------------------- }
{ Solucion numerica: Runge-Kutta de cuarto orden                   }
{ ---------------------------------------------------------------- }

{ Paso h: 1/20 de la escala de tiempo mas corta del salto
  (tau, o el tiempo de caida libre sqrt(2H/g)). }
function CalcularPaso(peso, beta, altura: Double): Double;
var
  tCaidaLibre: Double;
begin
  tCaidaLibre := Sqrt(2.0 * altura / G);
  CalcularPaso := Min(ConstanteTiempo(peso, beta), tCaidaLibre) / PASOS_POR_ESCALA;
end;

{ Un paso RK4 del sistema dx/dt = v, dv/dt = Aceleracion(v).
  Los incrementos k1v, ..., k4v corresponden a la velocidad y
  k1x, ..., k4x, a la posicion. }
procedure PasoRK4(h, peso, beta: Double; var x, v: Double);
var
  k1v, k1x, k2v, k2x, k3v, k3x, k4v, k4x: Double;
begin
  k1v := h * Aceleracion(v,             peso, beta);
  k1x := h * v;
  k2v := h * Aceleracion(v + k1v / 2.0, peso, beta);
  k2x := h * (v + k1v / 2.0);
  k3v := h * Aceleracion(v + k2v / 2.0, peso, beta);
  k3x := h * (v + k2v / 2.0);
  k4v := h * Aceleracion(v + k3v,       peso, beta);
  k4x := h * (v + k3v);

  x := x + (k1x + 2.0 * k2x + 2.0 * k3x + k4x) / 6.0;
  v := v + (k1v + 2.0 * k2v + 2.0 * k3v + k4v) / 6.0;
end;

{ Integra desde el reposo hasta tocar el suelo (x = H).
  El ultimo paso se pasa del suelo: se repite desde el punto anterior con
  un paso s mas corto, corregido con el metodo de Newton (dx/ds = v)
  hasta que termina en x = H. }
procedure SimularCaida(peso, beta, altura: Double;
                       var tAterrizaje, vAterrizaje: Double);
var
  h, t, x, v, xAnterior, vAnterior, s: Double;
begin
  h := CalcularPaso(peso, beta, altura);
  t := 0.0;
  x := 0.0;
  v := 0.0;
  xAnterior := 0.0;
  vAnterior := 0.0;

  while x < altura do
  begin
    xAnterior := x;
    vAnterior := v;
    PasoRK4(h, peso, beta, x, v);
    t := t + h;
  end;

  s := h;
  while Abs(x - altura) > TOLERANCIA_SUELO * altura do
  begin
    s := s - (x - altura) / v;
    x := xAnterior;
    v := vAnterior;
    PasoRK4(s, peso, beta, x, v);
  end;

  tAterrizaje := t - h + s;
  vAterrizaje := v;
end;

{ ---------------------------------------------------------------- }
{ Busqueda de beta por biseccion                                   }
{ ---------------------------------------------------------------- }

{ Beta con el que se aterriza a vObjetivo.
  La velocidad nunca supera W/beta, asi que la raiz esta en [0, W/vObjetivo].
  Requiere VelocidadCaidaLibre(H) > vObjetivo (lo revisa el programa principal). }
function BuscarBeta(peso, altura, vObjetivo: Double): Double;
var
  betaInf, betaSup, betaMedio, tAterrizaje, vAterrizaje: Double;
begin
  betaInf := 0.0;
  betaSup := peso / vObjetivo;
  betaMedio := betaSup / 2.0;

  while betaSup - betaInf > TOLERANCIA_BETA * betaSup do
  begin
    betaMedio := (betaInf + betaSup) / 2.0;
    SimularCaida(peso, betaMedio, altura, tAterrizaje, vAterrizaje);
    if vAterrizaje > vObjetivo then
      betaInf := betaMedio    { frena poco: hace falta mas beta }
    else
      betaSup := betaMedio;   { frena de mas: hace falta menos  }
  end;
  BuscarBeta := betaMedio;
end;

{ ---------------------------------------------------------------- }
{ Salida de resultados                                             }
{ ---------------------------------------------------------------- }

procedure ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje: Double);
begin
  WriteLn;
  WriteLn('Resultados');
  WriteLn('  Peso combinado W          : ', peso:12:4, ' N');
  WriteLn('  Constante beta            : ', beta:12:4, ' kg/s');
  WriteLn('  Velocidad limite W/beta   : ', (peso / beta):12:4, ' m/s');
  WriteLn('  Tiempo de caida           : ', tAterrizaje:12:4, ' s');
  WriteLn('  Velocidad de aterrizaje   : ', vAterrizaje:12:4, ' m/s (',
          (vAterrizaje * KMH_POR_MS):0:4, ' km/h)');
end;

{ Una fila: tiempo, v y x por RK4 junto a los valores exactos. }
procedure ImprimirFila(t, x, v, peso, beta: Double);
begin
  WriteLn(t:10:3, v:12:6, VelocidadExacta(t, peso, beta):12:6,
          x:14:4, DistanciaExacta(t, peso, beta):14:4);
end;

{ Tabla de 0 a tFinal: RK4 contra la solucion analitica.
  Los contadores son Longint: en Free Pascal, Integer llega solo a 32767. }
procedure ImprimirTabla(const titulo: string; peso, beta, altura, tFinal: Double);
var
  intervalo, h, t, x, v: Double;
  pasosPorFila, fila, paso: Longint;
begin
  intervalo := tFinal / FILAS_TABLA;
  pasosPorFila := Ceil(intervalo / CalcularPaso(peso, beta, altura));
  h := intervalo / pasosPorFila;
  t := 0.0;
  x := 0.0;
  v := 0.0;

  WriteLn;
  WriteLn(titulo);
  WriteLn('t (s)':10, 'v RK4':12, 'v exacta':12, 'x RK4':14, 'x exacta':14);
  ImprimirFila(t, x, v, peso, beta);
  for fila := 1 to FILAS_TABLA do
  begin
    for paso := 1 to pasosPorFila do
      PasoRK4(h, peso, beta, x, v);
    t := fila * intervalo;
    ImprimirFila(t, x, v, peso, beta);
  end;
end;

{ ---------------------------------------------------------------- }
{ Programa principal                                               }
{ ---------------------------------------------------------------- }

var
  masaParacaidista, masaEquipo, altura: Double;
  peso, vObjetivo, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicio: Double;

begin
  WriteLn('Caida amortiguada de un paracaidista (Pascal)');
  WriteLn;
  LeerDatos(masaParacaidista, masaEquipo, altura);

  peso := CalcularPeso(masaParacaidista, masaEquipo);
  vObjetivo := V_OBJETIVO_KMH / KMH_POR_MS;
  vCaidaLibre := VelocidadCaidaLibre(altura);

  if vCaidaLibre <= vObjetivo then
  begin
    WriteLn;
    WriteLn('En caida libre se llega a ', (vCaidaLibre * KMH_POR_MS):0:4,
            ' km/h: no hace falta paracaidas.');
  end
  else
  begin
    beta := BuscarBeta(peso, altura, vObjetivo);
    SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje);
    ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje);

    tInicio := TAUS_INICIO * ConstanteTiempo(peso, beta);
    if tInicio < tAterrizaje then
      ImprimirTabla('Fase inicial (5 tau): RK4 contra solucion exacta',
                    peso, beta, altura, tInicio);
    ImprimirTabla('Caida completa: RK4 contra solucion exacta',
                  peso, beta, altura, tAterrizaje);
  end;
end.
