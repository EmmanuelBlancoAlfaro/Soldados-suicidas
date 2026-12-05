-- | Pruebas de la versión en Haskell (sin bibliotecas externas).
-- Cada prueba es un nombre y un Bool. Ejecutar con:  make test-haskell
module Main (main) where

import System.Exit (exitFailure, exitSuccess)

import Fisica
import RungeKutta
import Simulacion

type Prueba = (String, Bool)

-- | ¿Son iguales dos números, con la tolerancia dada?
casiIgual :: Double -> Double -> Double -> Bool
casiIgual tolerancia esperado obtenido = abs (esperado - obtenido) < tolerancia

-- | Caso del enunciado: 80 kg + 50 kg desde 1500 m.
pesoCaso :: Double
pesoCaso = pesoTotal 80 50

betaCaso :: Double
betaCaso = buscarBeta pesoCaso 1500 velocidadObjetivo

-- | Velocidad de aterrizaje en km/h para un salto dado.
aterrizajeKmh :: Double -> Double -> Double -> Double
aterrizajeKmh peso beta altura = snd (simularCaida peso beta altura) * kmhPorMs

-- | Velocidad de aterrizaje (km/h) con el beta que encuentra el programa.
kmhConBetaBuscado :: Double -> Double -> Double -> Double
kmhConBetaBuscado mp me altura = aterrizajeKmh peso (buscarBeta peso altura velocidadObjetivo) altura
  where
    peso = pesoTotal mp me

pruebasFisica :: [Prueba]
pruebasFisica =
  [ ("pesoTotal 80 50 = 1275.3 N", casiIgual 1e-9 1275.3 pesoCaso)
  , ("8 km/h = 2.2222 m/s", casiIgual 1e-4 2.2222 velocidadObjetivo)
  , ("en reposo la aceleracion es g", aceleracion pesoCaso 500 0 == gravedad)
  , ("a la velocidad limite W/beta la aceleracion es 0",
      casiIgual 1e-9 0 (aceleracion pesoCaso 500 (pesoCaso / 500)))
  , ("v exacta en t = 0 es 0", velocidadExacta pesoCaso 500 0 == 0)
  , ("x exacta en t = 0 es 0", casiIgual 1e-12 0 (distanciaExacta pesoCaso 500 0))
  , ("v exacta tiende a W/beta", casiIgual 1e-9 (pesoCaso / 500) (velocidadExacta pesoCaso 500 100))
  , ("caida libre desde 0.1 m: menos de 8 km/h", velocidadCaidaLibre 0.1 < velocidadObjetivo)
  , ("caida libre desde 1500 m: mas de 8 km/h", velocidadCaidaLibre 1500 > velocidadObjetivo)
  ]

pruebasRungeKutta :: [Prueba]
pruebasRungeKutta =
  [ ("sumar", sumar (1, 2) (3, 4) == (4, 6))
  , ("escalar", escalar 2 (1, 2) == (2, 4))
    -- Con y' = y, y(0) = 1 y h = 0.1, un paso RK4 da 1.10517083333...
  , ("pasoRK4 con y' = y da el valor conocido",
      casiIgual 1e-12 1.1051708333333333 (fst (pasoRK4 id 0.1 (1, 1))))
  ]

pruebasSimulacion :: [Prueba]
pruebasSimulacion =
  [ ("paso = tau/20 en un salto alto",
      casiIgual 1e-12 (constanteTiempo pesoCaso 500 / 20) (calcularPaso pesoCaso 500 1500))
  , ("paso = caida libre/20 con beta muy pequeno",
      casiIgual 1e-12 (sqrt (2 * 1500 / gravedad) / 20) (calcularPaso pesoCaso 0.001 1500))
  , ("RK4 coincide con la solucion exacta (error < 1e-6)",
      all (\(t, (x, v)) -> casiIgual 1e-6 (velocidadExacta pesoCaso 500 t) v
                        && casiIgual 1e-6 (distanciaExacta pesoCaso 500 t) x)
          (muestrear pesoCaso 500 1500 20 20))
  , ("el aterrizaje ocurre justo en x = H (1500 m)",
      casiIgual 1e-6 1500 (distanciaExacta pesoCaso 500 (fst (simularCaida pesoCaso 500 1500))))
  , ("el aterrizaje ocurre justo en x = H (0.3 m, aun acelerando)",
      casiIgual 1e-9 0.3 (distanciaExacta pesoCaso 10 (fst (simularCaida pesoCaso 10 0.3))))
  , ("mas beta, aterrizaje mas lento", aterrizajeKmh pesoCaso 100 1500 > aterrizajeKmh pesoCaso 500 1500)
  , ("beta del enunciado = 573.885 kg/s", casiIgual 1e-3 573.885 betaCaso)
  , ("con ese beta se aterriza a 8 km/h", casiIgual 1e-4 8 (aterrizajeKmh pesoCaso betaCaso 1500))
  , ("60 + 20 kg desde 800 m: 8 km/h", casiIgual 1e-4 8 (kmhConBetaBuscado 60 20 800))
  , ("salto corto (5 m): 8 km/h", casiIgual 1e-4 8 (kmhConBetaBuscado 80 50 5))
  , ("salto muy corto (0.5 m): 8 km/h", casiIgual 1e-4 8 (kmhConBetaBuscado 80 50 0.5))
  , ("beta para 0.5 m = 390.1307 (valor de la solucion exacta)",
      casiIgual 1e-3 390.1307 (buscarBeta pesoCaso 0.5 velocidadObjetivo))
  ]

mostrar :: Prueba -> IO ()
mostrar (nombre, paso) = putStrLn ((if paso then "[OK]    " else "[FALLA] ") ++ nombre)

main :: IO ()
main = do
  let pruebas = pruebasFisica ++ pruebasRungeKutta ++ pruebasSimulacion
      fallidas = length (filter (not . snd) pruebas)
  mapM_ mostrar pruebas
  putStrLn ("\n" ++ show (length pruebas - fallidas) ++ " de " ++ show (length pruebas) ++ " pruebas pasaron.")
  if fallidas == 0 then exitSuccess else exitFailure
