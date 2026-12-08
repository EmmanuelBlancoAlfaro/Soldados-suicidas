-- | Programa principal: lee los datos, busca beta y muestra los resultados.
-- Es el único módulo con entrada/salida; los cálculos son funciones puras.
module Main (main) where

import Control.Monad (when)
import Data.Char (isDigit, isSpace)
import Data.List (dropWhileEnd)
import System.Exit (die)
import System.IO (hFlush, isEOF, stdout)
import Text.Printf (printf)

import Fisica
import RungeKutta (Estado)
import Simulacion

-- | Filas de cada tabla y duración de la fase inicial (en τ).
filasTabla :: Int
filasTabla = 20

tausInicio :: Double
tausInicio = 5

-- | Rango de los datos. 100 km es el borde de la atmósfera: arriba no hay aire que frene.
datoMinimo, datoMaximo :: Double
datoMinimo = 0.001
datoMaximo = 100000

-- | ¿Es el texto un decimal simple: [-]dígitos[.dígitos]?
esNumero :: String -> Bool
esNumero texto = not (null enteros) && decimalesValidos
  where
    sinSigno = case texto of
      ('-' : resto) -> resto
      _ -> texto
    (enteros, despues) = span isDigit sinSigno
    decimalesValidos = case despues of
      "" -> True
      ('.' : decimales) -> not (null decimales) && all isDigit decimales
      _ -> False

-- | Convierte una línea en un número dentro de [mínimo, máximo], si se puede.
interpretar :: Double -> Double -> String -> Maybe Double
interpretar minimo maximo linea
  | esNumero texto && valor >= minimo && valor <= maximo = Just valor
  | otherwise = Nothing
  where
    texto = dropWhileEnd isSpace (dropWhile isSpace linea)
    valor = read texto -- solo se evalúa si esNumero texto (evaluación perezosa)

-- | Pide un número entre mínimo y máximo; repite hasta recibir uno válido.
leerReal :: String -> Double -> Double -> IO Double
leerReal mensaje minimo maximo = do
  putStr mensaje
  hFlush stdout
  sinDatos <- isEOF
  if sinDatos
    then die "\nError: no hay mas datos de entrada."
    else do
      linea <- getLine
      case interpretar minimo maximo linea of
        Just numero -> return numero
        Nothing -> do
          putStrLn "  Dato invalido: escriba un numero dentro del rango indicado."
          leerReal mensaje minimo maximo

-- | Líneas del resumen de resultados.
resultados :: Double -> Double -> Double -> Double -> [String]
resultados peso beta tAterrizaje vAterrizaje =
  [ ""
  , "Resultados"
  , printf "  Peso combinado W          : %12.4f N" peso
  , printf "  Constante beta            : %12.4f kg/s" beta
  , printf "  Velocidad limite W/beta   : %12.4f m/s" (peso / beta)
  , printf "  Tiempo de caida           : %12.4f s" tAterrizaje
  , printf "  Velocidad de aterrizaje   : %12.4f m/s (%.4f km/h)"
      vAterrizaje (vAterrizaje * kmhPorMs)
  ]

-- | Una fila: tiempo, v y x por RK4 junto a los valores exactos.
fila :: Double -> Double -> (Double, Estado) -> String
fila peso beta (t, (x, v)) =
  printf "%10.3f%12.6f%12.6f%14.4f%14.4f"
    t v (velocidadExacta peso beta t) x (distanciaExacta peso beta t)

-- | Tabla de 0 a tFinal: RK4 contra la solución analítica.
tabla :: String -> Double -> Double -> Double -> Double -> [String]
tabla titulo peso beta altura tFinal =
  ["", titulo, printf "%10s%12s%12s%14s%14s" "t (s)" "v RK4" "v exacta" "x RK4" "x exacta"]
    ++ map (fila peso beta) (muestrear peso beta altura tFinal filasTabla)

main :: IO ()
main = do
  putStrLn "Caida amortiguada de un paracaidista (Haskell)\n"
  putStrLn "Datos del salto"
  masaParacaidista <- leerReal "  Peso del paracaidista (0.001 a 100000 kg): " datoMinimo datoMaximo
  masaEquipo <- leerReal "  Peso de la impedimenta    (0 a 100000 kg): " 0 datoMaximo
  altura <- leerReal "  Altura de salto       (0.001 a 100000 m) : " datoMinimo datoMaximo

  let peso = pesoTotal masaParacaidista masaEquipo
      vCaidaLibre = velocidadCaidaLibre altura

  if vCaidaLibre <= velocidadObjetivo
    then
      printf "\nEn caida libre se llega a %.4f km/h: no hace falta paracaidas.\n"
        (vCaidaLibre * kmhPorMs)
    else do
      let beta = buscarBeta peso altura velocidadObjetivo
          (tAterrizaje, vAterrizaje) = simularCaida peso beta altura
          tInicio = tausInicio * constanteTiempo peso beta
      mapM_ putStrLn (resultados peso beta tAterrizaje vAterrizaje)
      -- En saltos muy cortos la caída dura menos de 5τ: basta la tabla completa.
      when (tInicio < tAterrizaje) $
        mapM_ putStrLn
          (tabla "Fase inicial (5 tau): RK4 contra solucion exacta" peso beta altura tInicio)
      mapM_ putStrLn
        (tabla "Caida completa: RK4 contra solucion exacta" peso beta altura tAterrizaje)
