;;; Programa principal: lee los datos, busca beta y muestra los resultados.
;;; Es la única parte con entrada/salida; los cálculos son funciones puras.
;;;
;;; Ejecutar:  guile -L scheme scheme/main.scm   (o make run-scheme)

(use-modules (ice-9 format)      ; format: números con decimales
             (ice-9 rdelim)      ; read-line: leer una línea
             (ice-9 regex)       ; string-match: revisar el formato del número
             (fisica)
             (simulacion))

;; Filas de cada tabla y duración de la fase inicial (en τ).
(define filas-tabla 20)
(define taus-inicio 5.0)

;; Rango de los datos. 100 km es el borde de la atmósfera: arriba no hay aire que frene.
(define dato-minimo 0.001)
(define dato-maximo 100000.0)

;; ¿Es el texto un decimal simple: [-]dígitos[.dígitos]?
(define (es-numero? texto)
  (string-match "^-?[0-9]+(\\.[0-9]+)?$" texto))

;; Convierte una línea en un número dentro de [mínimo, máximo], o #f.
(define (interpretar minimo maximo linea)
  (let ((texto (string-trim-both linea)))
    (and (es-numero? texto)
         (let ((valor (exact->inexact (string->number texto))))
           (and (>= valor minimo) (<= valor maximo) valor)))))

;; Pide un número entre mínimo y máximo; repite hasta recibir uno válido.
(define (leer-real mensaje minimo maximo)
  (display mensaje)
  (force-output)
  (let ((linea (read-line)))
    (cond ((eof-object? linea)
           (display "\nError: no hay mas datos de entrada.\n" (current-error-port))
           (exit 1))
          ((interpretar minimo maximo linea) => (lambda (numero) numero))
          (else
           (display "  Dato invalido: escriba un numero dentro del rango indicado.\n")
           (leer-real mensaje minimo maximo)))))

;; Líneas del resumen de resultados.
(define (resultados peso beta t-aterrizaje v-aterrizaje)
  (list ""
        "Resultados"
        (format #f "  Peso combinado W          : ~12,4f N" peso)
        (format #f "  Constante beta            : ~12,4f kg/s" beta)
        (format #f "  Velocidad limite W/beta   : ~12,4f m/s" (/ peso beta))
        (format #f "  Tiempo de caida           : ~12,4f s" t-aterrizaje)
        (format #f "  Velocidad de aterrizaje   : ~12,4f m/s (~,4f km/h)"
                v-aterrizaje (* v-aterrizaje kmh-por-ms))))

;; Una fila: tiempo, v y x por RK4 junto a los valores exactos.
(define (fila peso beta muestra)
  (let ((t (car muestra))
        (x (cadr muestra))
        (v (cddr muestra)))
    (format #f "~10,3f~12,6f~12,6f~14,4f~14,4f"
            t v (velocidad-exacta peso beta t) x (distancia-exacta peso beta t))))

;; Tabla de 0 a t-final: RK4 contra la solución analítica.
(define (tabla titulo peso beta altura t-final)
  (append
   (list "" titulo
         (format #f "~10@a~12@a~12@a~14@a~14@a" "t (s)" "v RK4" "v exacta" "x RK4" "x exacta"))
   (map (lambda (muestra) (fila peso beta muestra))
        (muestrear peso beta altura t-final filas-tabla))))

;; Imprime una lista de líneas.
(define (mostrar lineas)
  (for-each (lambda (linea) (display linea) (newline)) lineas))

(define (main)
  (display "Caida amortiguada de un paracaidista (Scheme)\n\n")
  (display "Datos del salto\n")
  (let* ((masa-paracaidista (leer-real "  Peso del paracaidista (0.001 a 100000 kg): "
                                       dato-minimo dato-maximo))
         (masa-equipo (leer-real "  Peso de la impedimenta    (0 a 100000 kg): "
                                 0.0 dato-maximo))
         (altura (leer-real "  Altura de salto       (0.001 a 100000 m) : "
                            dato-minimo dato-maximo))
         (peso (peso-total masa-paracaidista masa-equipo))
         (v-caida-libre (velocidad-caida-libre altura)))
    (if (<= v-caida-libre velocidad-objetivo)
        (format #t "\nEn caida libre se llega a ~,4f km/h: no hace falta paracaidas.\n"
                (* v-caida-libre kmh-por-ms))
        (let* ((beta (buscar-beta peso altura velocidad-objetivo))
               (aterrizaje (simular-caida peso beta altura))
               (t-aterrizaje (car aterrizaje))
               (v-aterrizaje (cdr aterrizaje))
               (t-inicio (* taus-inicio (constante-tiempo peso beta))))
          (mostrar (resultados peso beta t-aterrizaje v-aterrizaje))
          ;; En saltos muy cortos la caída dura menos de 5τ: basta la tabla completa.
          (when (< t-inicio t-aterrizaje)
            (mostrar (tabla "Fase inicial (5 tau): RK4 contra solucion exacta"
                            peso beta altura t-inicio)))
          (mostrar (tabla "Caida completa: RK4 contra solucion exacta"
                          peso beta altura t-aterrizaje))))))

(main)
