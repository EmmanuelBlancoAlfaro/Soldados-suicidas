;;; Pruebas de la versión en Scheme, con SRFI-64 (incluida en Guile).
;;; Ejecutar con:  make test-scheme

(use-modules (srfi srfi-64)
             (fisica)
             (runge-kutta)
             (simulacion))

;; Caso del enunciado: 80 kg + 50 kg desde 1500 m.
(define peso-caso (peso-total 80.0 50.0))
(define beta-caso (buscar-beta peso-caso 1500.0 velocidad-objetivo))

;; Velocidad de aterrizaje en km/h para un salto dado.
(define (aterrizaje-kmh peso beta altura)
  (* (cdr (simular-caida peso beta altura)) kmh-por-ms))

;; Velocidad de aterrizaje (km/h) con el beta que encuentra el programa.
(define (kmh-con-beta-buscado mp me altura)
  (let ((peso (peso-total mp me)))
    (aterrizaje-kmh peso (buscar-beta peso altura velocidad-objetivo) altura)))

;; ¿Coincide RK4 con la solución exacta en todas las muestras?
(define (coincide-con-exacta? peso beta muestras)
  (or (null? muestras)
      (let ((t (car (car muestras)))
            (x (cadr (car muestras)))
            (v (cddr (car muestras))))
        (and (< (abs (- v (velocidad-exacta peso beta t))) 1e-6)
             (< (abs (- x (distancia-exacta peso beta t))) 1e-6)
             (coincide-con-exacta? peso beta (cdr muestras))))))

(test-begin "paracaidista")

(test-group "fisica"
  (test-approximate "peso-total 80 50 = 1275.3 N" 1275.3 peso-caso 1e-9)
  (test-approximate "8 km/h = 2.2222 m/s" 2.2222 velocidad-objetivo 1e-4)
  (test-equal "en reposo la aceleracion es g" gravedad (aceleracion peso-caso 500.0 0.0))
  (test-approximate "a la velocidad limite W/beta la aceleracion es 0"
    0.0 (aceleracion peso-caso 500.0 (/ peso-caso 500.0)) 1e-9)
  (test-approximate "v exacta en t = 0 es 0" 0.0 (velocidad-exacta peso-caso 500.0 0.0) 1e-12)
  (test-approximate "x exacta en t = 0 es 0" 0.0 (distancia-exacta peso-caso 500.0 0.0) 1e-12)
  (test-approximate "v exacta tiende a W/beta"
    (/ peso-caso 500.0) (velocidad-exacta peso-caso 500.0 100.0) 1e-9)
  (test-assert "caida libre desde 0.1 m: menos de 8 km/h"
    (< (velocidad-caida-libre 0.1) velocidad-objetivo))
  (test-assert "caida libre desde 1500 m: mas de 8 km/h"
    (> (velocidad-caida-libre 1500.0) velocidad-objetivo)))

(test-group "runge-kutta"
  (test-equal "sumar" (cons 4 6) (sumar (cons 1 2) (cons 3 4)))
  (test-equal "escalar" (cons 2 4) (escalar 2 (cons 1 2)))
  ;; Con y' = y, y(0) = 1 y h = 0.1, un paso RK4 da 1.10517083333...
  (test-approximate "paso-rk4 con y' = y da el valor conocido"
    1.1051708333333333 (car (paso-rk4 (lambda (w) w) 0.1 (cons 1.0 1.0))) 1e-12))

(test-group "simulacion"
  (test-approximate "paso = tau/20 en un salto alto"
    (/ (constante-tiempo peso-caso 500.0) 20) (calcular-paso peso-caso 500.0 1500.0) 1e-12)
  (test-approximate "paso = caida libre/20 con beta muy pequeno"
    (/ (sqrt (/ (* 2 1500.0) gravedad)) 20) (calcular-paso peso-caso 0.001 1500.0) 1e-12)
  (test-assert "RK4 coincide con la solucion exacta (error < 1e-6)"
    (coincide-con-exacta? peso-caso 500.0 (muestrear peso-caso 500.0 1500.0 20.0 20)))
  (test-approximate "el aterrizaje ocurre justo en x = H (1500 m)"
    1500.0
    (distancia-exacta peso-caso 500.0 (car (simular-caida peso-caso 500.0 1500.0)))
    1e-6)
  (test-approximate "el aterrizaje ocurre justo en x = H (0.3 m, aun acelerando)"
    0.3
    (distancia-exacta peso-caso 10.0 (car (simular-caida peso-caso 10.0 0.3)))
    1e-9)
  (test-assert "mas beta, aterrizaje mas lento"
    (> (aterrizaje-kmh peso-caso 100.0 1500.0) (aterrizaje-kmh peso-caso 500.0 1500.0)))
  (test-approximate "beta del enunciado = 573.885 kg/s" 573.885 beta-caso 1e-3)
  (test-approximate "con ese beta se aterriza a 8 km/h"
    8.0 (aterrizaje-kmh peso-caso beta-caso 1500.0) 1e-4)
  (test-approximate "60 + 20 kg desde 800 m: 8 km/h" 8.0 (kmh-con-beta-buscado 60.0 20.0 800.0) 1e-4)
  (test-approximate "salto corto (5 m): 8 km/h" 8.0 (kmh-con-beta-buscado 80.0 50.0 5.0) 1e-4)
  (test-approximate "salto muy corto (0.5 m): 8 km/h" 8.0 (kmh-con-beta-buscado 80.0 50.0 0.5) 1e-4)
  (test-approximate "beta para 0.5 m = 390.1307 (valor de la solucion exacta)"
    390.1307 (buscar-beta peso-caso 0.5 velocidad-objetivo) 1e-3))

;; Se guarda el número de fallas antes de cerrar la suite, para terminar
;; con código de error si alguna prueba falló.
(define fallas (test-runner-fail-count (test-runner-current)))
(test-end "paracaidista")
(exit (if (= fallas 0) 0 1))
