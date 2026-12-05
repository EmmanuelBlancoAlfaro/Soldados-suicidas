;;; Simulación de la caída con RK4 y búsqueda de beta por bisección.
;;; Une el modelo físico (fisica) con el método numérico (runge-kutta).
;;; Las repeticiones son recursión de cola ("let con nombre"), que Scheme
;;; ejecuta sin gastar pila.

(define-module (simulacion)
  #:use-module (fisica)
  #:use-module (runge-kutta)
  #:export (tolerancia-beta
            tolerancia-suelo
            pasos-por-escala
            sistema
            calcular-paso
            simular-caida
            buscar-beta
            muestrear))

;; Pasos de RK4 por cada escala de tiempo del salto.
(define pasos-por-escala 20.0)

;; Precisión relativa de la bisección.
(define tolerancia-beta 1e-9)

;; Distancia relativa al suelo con la que termina la simulación.
(define tolerancia-suelo 1e-12)

;; El sistema f(x, v) = (dx/dt . dv/dt) = (v . aceleración).
(define (sistema peso beta)
  (lambda (estado)
    (let ((v (cdr estado)))
      (cons v (aceleracion peso beta v)))))

;; Paso h: 1/20 de la escala de tiempo más corta del salto
;; (τ, o el tiempo de caída libre √(2H/g)).
(define (calcular-paso peso beta altura)
  (let ((t-caida-libre (sqrt (/ (* 2.0 altura) gravedad))))
    (/ (min (constante-tiempo peso beta) t-caida-libre) pasos-por-escala)))

;; Integra desde el reposo hasta tocar el suelo y devuelve el par
;; (tiempo de aterrizaje . velocidad de aterrizaje).
;; El último paso se pasa del suelo: se repite desde el punto anterior con
;; un paso s más corto, corregido con el método de Newton (dx/ds = v)
;; hasta que termina en x = H.
(define (simular-caida peso beta altura)
  (let ((h (calcular-paso peso beta altura))
        (f (sistema peso beta)))
    ;; Newton: corrige s hasta que el paso desde "anterior" termina en el suelo.
    (define (acortar t anterior s estado)
      (let ((x (car estado))
            (v (cdr estado)))
        (if (<= (abs (- x altura)) (* tolerancia-suelo altura))
            (cons (+ t s) v)
            (let ((nuevo (- s (/ (- x altura) v))))
              (acortar t anterior nuevo (paso-rk4 f nuevo anterior))))))
    (let avanzar ((t 0.0) (anterior (cons 0.0 0.0)))
      (let ((siguiente (paso-rk4 f h anterior)))
        (if (< (car siguiente) altura)
            (avanzar (+ t h) siguiente)
            (acortar t anterior h siguiente))))))

;; Beta con el que se aterriza a v-objetivo.
;; La velocidad nunca supera W/β, así que la raíz está en [0, W/v-objetivo].
;; Requiere (velocidad-caida-libre H) > v-objetivo (lo revisa main).
;; Devuelve el último punto medio probado, igual que la versión imperativa.
(define (buscar-beta peso altura v-objetivo)
  (let ((beta-sup (/ peso v-objetivo)))
    (let biseccion ((inf 0.0) (sup beta-sup) (medio (/ beta-sup 2.0)))
      (if (<= (- sup inf) (* tolerancia-beta sup))
          medio
          (let* ((nuevo (/ (+ inf sup) 2.0))
                 (v-aterrizaje (cdr (simular-caida peso nuevo altura))))
            (if (> v-aterrizaje v-objetivo)
                (biseccion nuevo sup nuevo)      ; frena poco
                (biseccion inf nuevo nuevo)))))))  ; frena de más

;; Lista de (t . (x . v)) de 0 a t-final en n intervalos iguales, para la tabla.
;; Cada intervalo se recorre con varios pasos RK4 no mayores que el de la simulación.
(define (muestrear peso beta altura t-final n)
  (let* ((intervalo (/ t-final n))
         (pasos-por-fila (inexact->exact (ceiling (/ intervalo (calcular-paso peso beta altura)))))
         (h (/ intervalo pasos-por-fila))
         (f (sistema peso beta)))
    (define (avanzar-fila estado)
      (let repetir ((pasos-restantes pasos-por-fila) (estado-actual estado))
        (if (= pasos-restantes 0)
            estado-actual
            (repetir (- pasos-restantes 1) (paso-rk4 f h estado-actual)))))
    (let filas ((fila 0) (estado (cons 0.0 0.0)) (acumulado '()))
      (let ((con-fila (cons (cons (* (exact->inexact fila) intervalo) estado) acumulado)))
        (if (= fila n)
            (reverse con-fila)
            (filas (+ fila 1) (avanzar-fila estado) con-fila))))))
