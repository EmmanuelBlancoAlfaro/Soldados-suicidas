;;; Runge-Kutta de cuarto orden para un sistema de dos ecuaciones
;;; y' = f(y), con y = (x . v).
;;;
;;; No sabe nada de paracaidistas: recibe la función f como parámetro
;;; (función de orden superior), así que sirve para cualquier sistema así.
;;; Un estado es un par (distancia . velocidad).

(define-module (runge-kutta)
  #:export (sumar
            escalar
            paso-rk4))

;; Suma de dos estados, componente por componente.
(define (sumar a b)
  (cons (+ (car a) (car b))
        (+ (cdr a) (cdr b))))

;; Multiplica las dos componentes por un número.
(define (escalar k a)
  (cons (* k (car a))
        (* k (cdr a))))

;; Combina los cuatro incrementos: (k1 + 2·k2 + 2·k3 + k4) / 6.
(define (combinar k1 k2 k3 k4)
  (define (media a1 a2 a3 a4)
    (/ (+ a1 (* 2.0 a2) (* 2.0 a3) a4) 6.0))
  (cons (media (car k1) (car k2) (car k3) (car k4))
        (media (cdr k1) (cdr k2) (cdr k3) (cdr k4))))

;; Un paso de tamaño h ([Burden85], p. 248):
;;   k1 = h·f(w)
;;   k2 = h·f(w + k1/2)
;;   k3 = h·f(w + k2/2)
;;   k4 = h·f(w + k3)
;;   w' = w + (k1 + 2·k2 + 2·k3 + k4)/6
(define (paso-rk4 f h w)
  (let* ((k1 (escalar h (f w)))
         (k2 (escalar h (f (sumar w (escalar 0.5 k1)))))
         (k3 (escalar h (f (sumar w (escalar 0.5 k2)))))
         (k4 (escalar h (f (sumar w k3)))))
    (sumar w (combinar k1 k2 k3 k4))))
