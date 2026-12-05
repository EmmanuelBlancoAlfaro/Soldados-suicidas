-- | Runge-Kutta de cuarto orden para un sistema de dos ecuaciones
-- y' = f(y), con y = (x, v).
--
-- No sabe nada de paracaidistas: recibe la función f como parámetro
-- (función de orden superior), así que sirve para cualquier sistema así.
module RungeKutta
  ( Estado
  , sumar
  , escalar
  , pasoRK4
  ) where

-- | Estado del sistema: (distancia, velocidad).
type Estado = (Double, Double)

-- | Suma de dos estados, componente por componente.
sumar :: Estado -> Estado -> Estado
sumar (a, b) (c, d) = (a + c, b + d)

-- | Multiplica las dos componentes por un número.
escalar :: Double -> Estado -> Estado
escalar k (a, b) = (k * a, k * b)

-- | Un paso de tamaño h ([Burden85], p. 248):
--
-- > k1 = h·f(w)
-- > k2 = h·f(w + k1/2)
-- > k3 = h·f(w + k2/2)
-- > k4 = h·f(w + k3)
-- > w' = w + (k1 + 2·k2 + 2·k3 + k4)/6
pasoRK4 :: (Estado -> Estado) -> Double -> Estado -> Estado
pasoRK4 f h w = sumar w (combinar k1 k2 k3 k4)
  where
    k1 = escalar h (f w)
    k2 = escalar h (f (sumar w (escalar 0.5 k1)))
    k3 = escalar h (f (sumar w (escalar 0.5 k2)))
    k4 = escalar h (f (sumar w k3))
    combinar (a1, b1) (a2, b2) (a3, b3) (a4, b4) =
      ((a1 + 2 * a2 + 2 * a3 + a4) / 6, (b1 + 2 * b2 + 2 * b3 + b4) / 6)
