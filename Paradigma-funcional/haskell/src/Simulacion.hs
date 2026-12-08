{-# LANGUAGE BangPatterns #-}

-- | Simulación de la caída con RK4 y búsqueda de beta por bisección.
-- Une el modelo físico (Fisica) con el método numérico (RungeKutta).
module Simulacion
  ( toleranciaBeta
  , toleranciaSuelo
  , pasosPorEscala
  , sistema
  , calcularPaso
  , simularCaida
  , buscarBeta
  , muestrear
  ) where

import Fisica
import RungeKutta (Estado, pasoRK4)

-- | Pasos de RK4 por cada escala de tiempo del salto.
pasosPorEscala :: Double
pasosPorEscala = 20

-- | Precisión relativa de la bisección.
toleranciaBeta :: Double
toleranciaBeta = 1e-9

-- | Distancia relativa al suelo con la que termina la simulación.
toleranciaSuelo :: Double
toleranciaSuelo = 1e-12

-- | El sistema f(x, v) = (dx/dt, dv/dt) = (v, aceleración).
sistema :: Double -> Double -> Estado -> Estado
sistema peso beta (_, v) = (v, aceleracion peso beta v)

-- | Paso h: 1/20 de la escala de tiempo más corta del salto
-- (τ, o el tiempo de caída libre √(2H/g)).
calcularPaso :: Double -> Double -> Double -> Double
calcularPaso peso beta altura =
  min (constanteTiempo peso beta) tCaidaLibre / pasosPorEscala
  where
    tCaidaLibre = sqrt (2 * altura / gravedad)

-- | Integra desde el reposo hasta tocar el suelo y devuelve
-- (tiempo de aterrizaje, velocidad de aterrizaje).
-- El último paso se pasa del suelo: se repite desde el punto anterior con
-- un paso s más corto, corregido con el método de Newton (dx/ds = v)
-- hasta que termina en x = H.
simularCaida :: Double -> Double -> Double -> (Double, Double)
simularCaida peso beta altura = avanzar 0 (0, 0)
  where
    h = calcularPaso peso beta altura
    paso = pasoRK4 (sistema peso beta)

    -- El "!" evalúa t en cada vuelta (evita acumular sumas pendientes).
    avanzar !t anterior
      | x < altura = avanzar (t + h) siguiente
      | otherwise = acortar t anterior h siguiente
      where
        siguiente@(x, _) = paso h anterior

    -- Newton: corrige s hasta que el paso desde "anterior" termina en el suelo.
    acortar t anterior s (x, v)
      | abs (x - altura) <= toleranciaSuelo * altura = (t + s, v)
      | otherwise = acortar t anterior nuevo (paso nuevo anterior)
      where
        nuevo = s - (x - altura) / v

-- | Beta con el que se aterriza a vObjetivo.
-- La velocidad nunca supera W/β, así que la raíz está en [0, W/vObjetivo].
-- Requiere velocidadCaidaLibre H > vObjetivo (lo revisa Main).
-- Devuelve el último punto medio probado, igual que la versión imperativa.
buscarBeta :: Double -> Double -> Double -> Double
buscarBeta peso altura vObjetivo = biseccion 0 betaSup (betaSup / 2)
  where
    betaSup = peso / vObjetivo
    biseccion betaInf sup medio
      | sup - betaInf <= toleranciaBeta * sup = medio
      | vAterrizaje > vObjetivo = biseccion nuevo sup nuevo     -- frena poco
      | otherwise = biseccion betaInf nuevo nuevo               -- frena de más
      where
        nuevo = (betaInf + sup) / 2
        (_, vAterrizaje) = simularCaida peso nuevo altura

-- | Estados (t, (x, v)) de 0 a tFinal en n intervalos iguales, para la tabla.
-- Cada intervalo se recorre con varios pasos RK4 no mayores que el de la simulación.
muestrear :: Double -> Double -> Double -> Double -> Int -> [(Double, Estado)]
muestrear peso beta altura tFinal n = zip tiempos (take (n + 1) (iterate avanzarFila (0, 0)))
  where
    intervalo = tFinal / fromIntegral n
    pasosPorFila = ceiling (intervalo / calcularPaso peso beta altura) :: Int
    h = intervalo / fromIntegral pasosPorFila
    avanzarFila estado = iterate (pasoRK4 (sistema peso beta) h) estado !! pasosPorFila
    tiempos = [fromIntegral fila * intervalo | fila <- [0 .. n]]
