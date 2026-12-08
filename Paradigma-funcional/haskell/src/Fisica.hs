-- | Modelo físico de la caída amortiguada.
--
-- > (W/g) dv/dt = W - beta*v      v(0) = 0
-- >       dx/dt = v               x(0) = 0
--
-- Unidades: s, m, m/s, N. La constante beta está en kg/s (= N·s/m).
module Fisica
  ( gravedad
  , kmhPorMs
  , velocidadObjetivo
  , pesoTotal
  , velocidadCaidaLibre
  , constanteTiempo
  , aceleracion
  , velocidadExacta
  , distanciaExacta
  ) where

-- | Aceleración de la gravedad (m/s²).
gravedad :: Double
gravedad = 9.81

-- | 1 m/s = 3.6 km/h.
kmhPorMs :: Double
kmhPorMs = 3.6

-- | Velocidad de aterrizaje pedida: 8 km/h, en m/s.
velocidadObjetivo :: Double
velocidadObjetivo = 8 / kmhPorMs

-- | W = (m_p + m_e) · g, en newtons.
pesoTotal :: Double -> Double -> Double
pesoTotal masaParacaidista masaEquipo = (masaParacaidista + masaEquipo) * gravedad

-- | Velocidad al llegar al suelo sin paracaídas: √(2·g·H).
velocidadCaidaLibre :: Double -> Double
velocidadCaidaLibre altura = sqrt (2 * gravedad * altura)

-- | τ = W / (β·g): tiempo en que la velocidad se acerca a W/β.
constanteTiempo :: Double -> Double -> Double
constanteTiempo peso beta = peso / (beta * gravedad)

-- | dv/dt = g − (β·g/W)·v
aceleracion :: Double -> Double -> Double -> Double
aceleracion peso beta v = gravedad - (beta * gravedad / peso) * v

-- | Solución analítica: v(t) = (W/β)·(1 − e^(−t/τ)).
velocidadExacta :: Double -> Double -> Double -> Double
velocidadExacta peso beta t = (peso / beta) * (1 - exp (-t / tau))
  where
    tau = constanteTiempo peso beta

-- | Solución analítica: x(t) = (W/β)·(t + τ·e^(−t/τ) − τ).
distanciaExacta :: Double -> Double -> Double -> Double
distanciaExacta peso beta t = (peso / beta) * (t + tau * exp (-t / tau) - tau)
  where
    tau = constanteTiempo peso beta
