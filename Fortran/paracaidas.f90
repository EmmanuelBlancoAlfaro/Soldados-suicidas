!-------------------------------------------------------------------------------
! paracaidas.f90
!
! Proyecto Programado 1 - IC4700 Lenguajes de Programacion
! Caida amortiguada de un paracaidista (version en Fortran).
!
! Resuelve el problema de valor inicial
!
!     (W/g) dv/dt = W - beta*v,   v(0) = 0
!           dx/dt = v,            x(0) = 0
!
! con el metodo de Runge-Kutta de cuarto orden, y busca por biseccion el
! valor de beta con el que el paracaidista llega al suelo a 8 km/h.
! La solucion analitica se usa solo como referencia para medir el error.
!
! El diseno sigue los diagramas de Nassi-Shneiderman de ../Diagramas:
! cada modulo hace una sola tarea y se comunica solo por parametros.
! Los subprogramas viven en un modulo (y no como procedimientos internos del
! programa principal) para que no puedan ver las variables del programa.
!
! Compilacion: gfortran -std=f2008 -Wall -Wno-unused-dummy-argument -O2 \
!                       paracaidas.f90 -o paracaidas
!-------------------------------------------------------------------------------

module caida_amortiguada
    use, intrinsic :: iso_fortran_env, only: dp => real64, input_unit, &
                                             output_unit, error_unit
    implicit none
    private

    public :: dp, G, FACTOR_KMH, V_OBJETIVO, TAUS_INICIALES
    public :: LeerDatos, CalcularPeso, ConstanteTiempo, BuscarBeta, &
              SimularCaida, ImprimirResultados, ImprimirTabla

    !---------------------------------------------------------------------------
    ! Constantes del modelo y del metodo
    !---------------------------------------------------------------------------

    real(dp), parameter :: G                = 9.81_dp             ! gravedad (m/s^2)
    real(dp), parameter :: FACTOR_KMH       = 3.6_dp              ! 1 m/s = 3.6 km/h
    real(dp), parameter :: V_OBJETIVO       = 8.0_dp / FACTOR_KMH ! aterrizaje (m/s)
    real(dp), parameter :: TOLERANCIA_BETA  = 1.0e-9_dp           ! ancho relativo de beta
    real(dp), parameter :: TOLERANCIA_SUELO = 1.0e-12_dp          ! dist. relativa al suelo
    real(dp), parameter :: PASO_MAXIMO      = 0.01_dp             ! paso maximo (s)
    real(dp), parameter :: DIVISIONES_TAU   = 20.0_dp             ! pasos por tau
    real(dp), parameter :: TAUS_INICIALES   = 5.0_dp              ! fase inicial
    integer,  parameter :: FILAS_TABLA      = 20                  ! intervalos de tabla
    real(dp), parameter :: HOLGURA_PASOS    = 1.0e-6_dp           ! redondeo del techo
    real(dp), parameter :: VALOR_MINIMO     = 0.001_dp            ! menor dato (kg o m)
    real(dp), parameter :: VALOR_MAXIMO     = 100000.0_dp         ! mayor dato (kg o m)
    integer,  parameter :: LONGITUD_LINEA   = 128                 ! bufer de entrada
    character(len=*), parameter :: DIGITOS = '0123456789'

contains

    !---------------------------------------------------------------------------
    ! Entrada de datos
    !---------------------------------------------------------------------------

    ! Indica si el texto tiene la forma  [signo] digitos [. digitos]
    ! [(e|E) [signo] digitos], con al menos un digito en la mantisa.
    ! El texto termina en un blanco centinela: ningun recorrido lo pasa.
    function EsNumeroDecimal(texto) result(valido)
        character(len=*), intent(in) :: texto
        logical :: valido
        integer :: i, digitosMantisa, digitosExponente

        i = 1
        digitosMantisa = 0
        digitosExponente = 0

        if (index('+-', texto(i:i)) > 0) i = i + 1
        do while (index(DIGITOS, texto(i:i)) > 0)
            i = i + 1
            digitosMantisa = digitosMantisa + 1
        end do
        if (texto(i:i) == '.') then
            i = i + 1
            do while (index(DIGITOS, texto(i:i)) > 0)
                i = i + 1
                digitosMantisa = digitosMantisa + 1
            end do
        end if
        valido = (digitosMantisa > 0)

        if (valido .and. index('eE', texto(i:i)) > 0) then
            i = i + 1
            if (index('+-', texto(i:i)) > 0) i = i + 1
            do while (index(DIGITOS, texto(i:i)) > 0)
                i = i + 1
                digitosExponente = digitosExponente + 1
            end do
            valido = (digitosExponente > 0)
        end if

        valido = valido .and. (i == len(texto))
    end function EsNumeroDecimal

    ! Muestra el mensaje y lee un numero real entre VALOR_MINIMO y VALOR_MAXIMO;
    ! repite hasta que el usuario escriba uno valido. Termina el programa si se
    ! acaba la entrada.
    function LeerReal(mensaje) result(valor)
        character(len=*), intent(in) :: mensaje
        real(dp) :: valor
        character(len=LONGITUD_LINEA) :: linea
        integer :: estado, i
        logical :: valido

        valor = 0.0_dp
        valido = .false.
        do while (.not. valido)
            write(output_unit, '(a)', advance='no') mensaje
            flush(output_unit)

            read(input_unit, '(a)', iostat=estado) linea
            if (estado /= 0) then
                write(output_unit, '(a)') ''
                write(error_unit, '(a)') 'Error: la entrada termino antes de tiempo.'
                stop 1
            end if

            ! Los tabuladores y demas caracteres de control cuentan como blancos.
            do i = 1, len(linea)
                if (iachar(linea(i:i)) < iachar(' ')) linea(i:i) = ' '
            end do
            linea = adjustl(linea)

            valido = .false.
            if (EsNumeroDecimal(trim(linea) // ' ')) then
                read(linea, *, iostat=estado) valor
                valido = (estado == 0) .and. (valor >= VALOR_MINIMO) &
                         .and. (valor <= VALOR_MAXIMO)
            end if
            if (.not. valido) then
                ! f5.3 y no f0.3, que omite el cero inicial (.001).
                write(output_unit, '(a, f5.3, a, i0, a)') &
                    '  Valor invalido: escriba un numero entre ', VALOR_MINIMO, &
                    ' y ', nint(VALOR_MAXIMO), '.'
            end if
        end do
    end function LeerReal

    ! Pide los tres parametros del salto.
    subroutine LeerDatos(masaParacaidista, masaEquipo, altura)
        real(dp), intent(out) :: masaParacaidista, masaEquipo, altura

        write(output_unit, '(a)') 'Datos del salto'
        masaParacaidista = LeerReal('  Masa del paracaidista (kg) : ')
        masaEquipo       = LeerReal('  Masa de la impedimenta (kg): ')
        altura           = LeerReal('  Altura de salto (m)        : ')
    end subroutine LeerDatos

    !---------------------------------------------------------------------------
    ! Modelo fisico
    !---------------------------------------------------------------------------

    ! Peso combinado W = (m_p + m_e) g, en newtons.
    function CalcularPeso(masaParacaidista, masaEquipo) result(peso)
        real(dp), intent(in) :: masaParacaidista, masaEquipo
        real(dp) :: peso

        peso = (masaParacaidista + masaEquipo) * G
    end function CalcularPeso

    ! Constante de tiempo tau = W / (beta g): en unos 5 tau la velocidad
    ! alcanza practicamente la velocidad limite W / beta.
    function ConstanteTiempo(peso, beta) result(tau)
        real(dp), intent(in) :: peso, beta
        real(dp) :: tau

        tau = peso / (beta * G)
    end function ConstanteTiempo

    ! Paso de integracion: una fraccion de la constante de tiempo, para que
    ! RK4 sea estable y preciso, sin pasar de PASO_MAXIMO.
    function CalcularPaso(peso, beta) result(h)
        real(dp), intent(in) :: peso, beta
        real(dp) :: h

        h = min(PASO_MAXIMO, ConstanteTiempo(peso, beta) / DIVISIONES_TAU)
    end function CalcularPaso

    ! f_v(t, v) = g - (beta g / W) v : la ley de Newton despejada para dv/dt.
    ! El sistema es autonomo: f no depende explicitamente de t.
    function DerivadaVelocidad(t, v, peso, beta) result(dv)
        real(dp), intent(in) :: t, v, peso, beta
        real(dp) :: dv

        dv = G - (beta * G / peso) * v
    end function DerivadaVelocidad

    ! f_x(t, v) = v : la distancia es la integral de la velocidad.
    function DerivadaPosicion(t, v) result(dx)
        real(dp), intent(in) :: t, v
        real(dp) :: dx

        dx = v
    end function DerivadaPosicion

    !---------------------------------------------------------------------------
    ! Solucion analitica (forma 1), usada como referencia
    !---------------------------------------------------------------------------

    ! v(t) = (W/beta) (1 - e^(-beta g t / W))
    function VelocidadAnalitica(t, peso, beta) result(v)
        real(dp), intent(in) :: t, peso, beta
        real(dp) :: v

        v = (peso / beta) * (1.0_dp - exp(-beta * G * t / peso))
    end function VelocidadAnalitica

    ! x(t) = (W/beta) (t + tau e^(-t/tau) - tau),  con tau = W / (beta g)
    function DistanciaAnalitica(t, peso, beta) result(x)
        real(dp), intent(in) :: t, peso, beta
        real(dp) :: x
        real(dp) :: tau

        tau = ConstanteTiempo(peso, beta)
        x = (peso / beta) * (t + tau * exp(-t / tau) - tau)
    end function DistanciaAnalitica

    !---------------------------------------------------------------------------
    ! Solucion numerica (forma 2): Runge-Kutta de cuarto orden
    !---------------------------------------------------------------------------

    ! Avanza un paso h del sistema (x, v) desde el instante t.
    ! kNv son los incrementos de la velocidad y kNx los de la posicion.
    subroutine PasoRK4(t, h, peso, beta, x, v)
        real(dp), intent(in)    :: t, h, peso, beta
        real(dp), intent(inout) :: x, v
        real(dp) :: k1v, k1x, k2v, k2x, k3v, k3x, k4v, k4x

        k1v = h * DerivadaVelocidad(t,            v,              peso, beta)
        k1x = h * DerivadaPosicion (t,            v)
        k2v = h * DerivadaVelocidad(t + h/2.0_dp, v + k1v/2.0_dp, peso, beta)
        k2x = h * DerivadaPosicion (t + h/2.0_dp, v + k1v/2.0_dp)
        k3v = h * DerivadaVelocidad(t + h/2.0_dp, v + k2v/2.0_dp, peso, beta)
        k3x = h * DerivadaPosicion (t + h/2.0_dp, v + k2v/2.0_dp)
        k4v = h * DerivadaVelocidad(t + h,        v + k3v,        peso, beta)
        k4x = h * DerivadaPosicion (t + h,        v + k3v)

        x = x + (k1x + 2.0_dp*k2x + 2.0_dp*k3x + k4x) / 6.0_dp
        v = v + (k1v + 2.0_dp*k2v + 2.0_dp*k3v + k4v) / 6.0_dp
    end subroutine PasoRK4

    ! Simula la caida desde el reposo hasta recorrer la altura H y devuelve el
    ! instante y la velocidad del aterrizaje. El ultimo paso termina mas alla
    ! del suelo (x >= H): se repite desde el punto anterior con un paso s mas
    ! corto, que se corrige con el metodo de Newton (dx/ds = v) hasta que el
    ! paso termina en x = H. Como x crece y es convexa, s baja hacia la raiz.
    subroutine SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje)
        real(dp), intent(in)  :: peso, beta, altura
        real(dp), intent(out) :: tAterrizaje, vAterrizaje
        real(dp) :: h, t, x, v, tAnterior, xAnterior, vAnterior, s

        h = CalcularPaso(peso, beta)
        t = 0.0_dp
        x = 0.0_dp
        v = 0.0_dp
        tAnterior = 0.0_dp
        xAnterior = 0.0_dp
        vAnterior = 0.0_dp

        do while (x < altura)
            tAnterior = t
            xAnterior = x
            vAnterior = v
            call PasoRK4(t, h, peso, beta, x, v)
            t = t + h
        end do

        s = h
        do while (abs(x - altura) > TOLERANCIA_SUELO * altura)
            s = s - (x - altura) / v
            x = xAnterior
            v = vAnterior
            call PasoRK4(tAnterior, s, peso, beta, x, v)
        end do

        tAterrizaje = tAnterior + s
        vAterrizaje = v
    end subroutine SimularCaida

    !---------------------------------------------------------------------------
    ! Tecnica computacional: busqueda de beta por biseccion
    !---------------------------------------------------------------------------

    ! Devuelve el beta con el que la velocidad de aterrizaje es vObjetivo.
    ! Esa velocidad decrece al crecer beta y nunca supera la velocidad limite
    ! W/beta (ahi la aceleracion se anula), asi que con beta = W/vObjetivo se
    ! aterriza mas lento que vObjetivo: la raiz esta en [0, W/vObjetivo].
    ! Se biseca ese intervalo hasta que su ancho relativo es menor que
    ! TOLERANCIA_BETA. Requiere que en caida libre se llegue a mas de vObjetivo.
    function BuscarBeta(peso, altura, vObjetivo) result(beta)
        real(dp), intent(in) :: peso, altura, vObjetivo
        real(dp) :: beta
        real(dp) :: betaInf, betaSup, betaMedio, tAterrizaje, vAterrizaje

        betaInf = 0.0_dp
        betaSup = peso / vObjetivo

        ! Conservar la mitad del intervalo donde cambia el signo.
        do while (betaSup - betaInf > TOLERANCIA_BETA * betaSup)
            betaMedio = (betaInf + betaSup) / 2.0_dp
            call SimularCaida(peso, betaMedio, altura, tAterrizaje, vAterrizaje)
            if (vAterrizaje > vObjetivo) then
                betaInf = betaMedio
            else
                betaSup = betaMedio
            end if
        end do

        beta = (betaInf + betaSup) / 2.0_dp
    end function BuscarBeta

    !---------------------------------------------------------------------------
    ! Salida de resultados
    !---------------------------------------------------------------------------

    ! Resumen del salto con el beta encontrado.
    subroutine ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje)
        real(dp), intent(in) :: peso, beta, tAterrizaje, vAterrizaje
        real(dp) :: vLimite

        vLimite = peso / beta

        write(output_unit, '(/a)') 'Resultados'
        write(output_unit, '(a, f12.4, a)') &
            '  Peso combinado W              : ', peso, ' N'
        write(output_unit, '(a, f12.4, a, f0.4, a)') &
            '  Velocidad objetivo            : ', V_OBJETIVO, ' m/s (', &
            V_OBJETIVO * FACTOR_KMH, ' km/h)'
        write(output_unit, '(a, f12.4, a)') &
            '  Constante del paracaidas beta : ', beta, ' N*s/m'
        write(output_unit, '(a, f12.4, a, f0.4, a)') &
            '  Velocidad limite W/beta       : ', vLimite, ' m/s (', &
            vLimite * FACTOR_KMH, ' km/h)'
        write(output_unit, '(a, f12.4, a)') &
            '  Tiempo de caida               : ', tAterrizaje, ' s'
        write(output_unit, '(a, f12.4, a, f0.4, a)') &
            '  Velocidad de aterrizaje (RK4) : ', vAterrizaje, ' m/s (', &
            vAterrizaje * FACTOR_KMH, ' km/h)'
    end subroutine ImprimirResultados

    ! Una fila de la tabla: valores RK4, valores exactos y errores absolutos.
    subroutine ImprimirFila(t, x, v, peso, beta)
        real(dp), intent(in) :: t, x, v, peso, beta
        real(dp) :: vExacta, xExacta

        vExacta = VelocidadAnalitica(t, peso, beta)
        xExacta = DistanciaAnalitica(t, peso, beta)

        write(output_unit, '(f10.3, 2f12.6, es10.2, 2f12.4, es10.2)') &
            t, v, vExacta, abs(v - vExacta), x, xExacta, abs(x - xExacta)
    end subroutine ImprimirFila

    ! Compara RK4 con la solucion analitica desde el salto (t = 0) hasta tFinal,
    ! en FILAS_TABLA intervalos iguales. Cada intervalo se recorre con varios
    ! pasos RK4, ninguno mayor que el paso usado en la simulacion. HOLGURA_PASOS
    ! evita que el redondeo agregue un paso cuando el cociente es entero.
    subroutine ImprimirTabla(titulo, peso, beta, tFinal)
        character(len=*), intent(in) :: titulo
        real(dp), intent(in) :: peso, beta, tFinal
        real(dp) :: intervalo, h, t, x, v
        integer :: pasosPorFila, fila, paso

        intervalo = tFinal / FILAS_TABLA
        pasosPorFila = ceiling(intervalo / CalcularPaso(peso, beta) - HOLGURA_PASOS)
        h = intervalo / pasosPorFila
        t = 0.0_dp
        x = 0.0_dp
        v = 0.0_dp

        write(output_unit, '(/a)') titulo
        write(output_unit, '(a10, 2a12, a10, 2a12, a10)') &
            't (s)', 'v RK4', 'v exacta', 'error', 'x RK4', 'x exacta', 'error'
        write(output_unit, '(a10, 2a12, a10, 2a12, a10)') &
            '', '(m/s)', '(m/s)', '', '(m)', '(m)', ''

        call ImprimirFila(t, x, v, peso, beta)
        do fila = 1, FILAS_TABLA
            do paso = 1, pasosPorFila
                call PasoRK4(t, h, peso, beta, x, v)
                t = t + h
            end do
            call ImprimirFila(t, x, v, peso, beta)
        end do
    end subroutine ImprimirTabla

end module caida_amortiguada

!-------------------------------------------------------------------------------
! Programa principal
!-------------------------------------------------------------------------------

program paracaidas
    use caida_amortiguada
    implicit none

    real(dp) :: masaParacaidista, masaEquipo, altura
    real(dp) :: peso, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicial

    write(*, '(a/)') 'Caida amortiguada de un paracaidista: RK4 + biseccion'

    call LeerDatos(masaParacaidista, masaEquipo, altura)
    peso = CalcularPeso(masaParacaidista, masaEquipo)
    vCaidaLibre = sqrt(2.0_dp * G * altura)

    if (vCaidaLibre <= V_OBJETIVO) then
        ! En esta rama H < 0.26 m y la velocidad es < 8 km/h: caben en f6.4.
        write(*, '(/a, f6.4, a, f6.4, a)') 'Desde ', altura, &
            ' m se llega al suelo a ', vCaidaLibre * FACTOR_KMH, &
            ' km/h aun en caida libre:'
        write(*, '(a, f0.1, a)') 'no hace falta paracaidas para aterrizar a ', &
            V_OBJETIVO * FACTOR_KMH, ' km/h.'
    else
        beta = BuscarBeta(peso, altura, V_OBJETIVO)
        call SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje)
        call ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje)

        tInicial = min(TAUS_INICIALES * ConstanteTiempo(peso, beta), tAterrizaje)
        call ImprimirTabla('RK4 contra solucion analitica: fase inicial (5 tau)', &
                           peso, beta, tInicial)
        call ImprimirTabla('RK4 contra solucion analitica: caida completa', &
                           peso, beta, tAterrizaje)
    end if
end program paracaidas
