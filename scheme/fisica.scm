;;; Modelo físico de la caída amortiguada.
;;;
;;;   (W/g) dv/dt = W - beta*v      v(0) = 0
;;;         dx/dt = v               x(0) = 0
;;;
;;; Unidades: s, m, m/s, N. La constante beta está en kg/s (= N·s/m).

(define-module (fisica)
  #:export (gravedad
            kmh-por-ms
            velocidad-objetivo
            peso-total
            velocidad-caida-libre
            constante-tiempo
            aceleracion
            velocidad-exacta
            distancia-exacta))

;; Aceleración de la gravedad (m/s²).
(define gravedad 9.81)

;; 1 m/s = 3.6 km/h.
(define kmh-por-ms 3.6)

;; Velocidad de aterrizaje pedida: 8 km/h, en m/s.
(define velocidad-objetivo (/ 8.0 kmh-por-ms))

;; W = (m_p + m_e) · g, en newtons.
(define (peso-total masa-paracaidista masa-equipo)
  (* (+ masa-paracaidista masa-equipo) gravedad))

;; Velocidad al llegar al suelo sin paracaídas: √(2·g·H).
(define (velocidad-caida-libre altura)
  (sqrt (* 2.0 gravedad altura)))

;; τ = W / (β·g): tiempo en que la velocidad se acerca a W/β.
(define (constante-tiempo peso beta)
  (/ peso (* beta gravedad)))

;; dv/dt = g − (β·g/W)·v
(define (aceleracion peso beta v)
  (- gravedad (* (/ (* beta gravedad) peso) v)))

;; Solución analítica: v(t) = (W/β)·(1 − e^(−t/τ)).
(define (velocidad-exacta peso beta t)
  (let ((tau (constante-tiempo peso beta)))
    (* (/ peso beta) (- 1.0 (exp (/ (- t) tau))))))

;; Solución analítica: x(t) = (W/β)·(t + τ·e^(−t/τ) − τ).
(define (distancia-exacta peso beta t)
  (let ((tau (constante-tiempo peso beta)))
    (* (/ peso beta) (- (+ t (* tau (exp (/ (- t) tau)))) tau))))
