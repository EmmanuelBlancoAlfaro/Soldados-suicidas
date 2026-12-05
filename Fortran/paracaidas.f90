!-------------------------------------------------------------------------------
! paracaidas.f90 - Caida amortiguada de un paracaidista (version en Fortran)
! IC4700 Lenguajes de Programacion - Proyecto Programado 1
!
! Modelo:   (W/g) dv/dt = W - beta*v      v(0) = 0
!                 dx/dt = v               x(0) = 0
!
! Se resuelve con Runge-Kutta de cuarto orden (RK4) y se busca por
! biseccion el beta con el que se aterriza a 8 km/h.
! Cada subprograma corresponde a un diagrama de Nassi-Shneiderman (../Diagramas).
! Los subprogramas estan en un modulo para que no vean las variables del
! programa principal: todo dato entra y sale por parametros.
!
! Compilar: gfortran -std=f2008 -Wall -O2 paracaidas.f90 -o paracaidas
!-------------------------------------------------------------------------------

module caida_amortiguada
    use, intrinsic :: iso_fortran_env, only: dp => real64
    implicit none
    private
    public :: dp, G, KMH_POR_MS, V_OBJETIVO_KMH, TAUS_INICIO
    public :: LeerDatos, CalcularPeso, ConstanteTiempo, VelocidadCaidaLibre, BuscarBeta, &
              SimularCaida, ImprimirResultados, ImprimirTabla

    !---------------------------------------------------------------------------
    ! Constantes
    !---------------------------------------------------------------------------
    real(dp), parameter :: G                = 9.81_dp   ! gravedad (m/s^2)
    real(dp), parameter :: KMH_POR_MS       = 3.6_dp    ! 1 m/s = 3.6 km/h
    real(dp), parameter :: V_OBJETIVO_KMH   = 8.0_dp    ! aterrizaje pedido (km/h)
    real(dp), parameter :: PASOS_POR_ESCALA = 20.0_dp   ! pasos RK4 por escala de tiempo
    real(dp), parameter :: TOLERANCIA_BETA  = 1.0e-9_dp ! precision relativa de biseccion
    real(dp), parameter :: TOLERANCIA_SUELO = 1.0e-12_dp ! distancia relativa al suelo
    real(dp), parameter :: DATO_MINIMO      = 0.001_dp  ! menor masa (kg) o altura (m)
    real(dp), parameter :: DATO_MAXIMO      = 100000.0_dp ! 100 km: borde de la atmosfera
    integer,  parameter :: FILAS_TABLA      = 20        ! filas de cada tabla
    real(dp), parameter :: TAUS_INICIO      = 5.0_dp    ! fase inicial, en tau

contains

    !---------------------------------------------------------------------------
    ! Entrada de datos
    !---------------------------------------------------------------------------

    ! Indica si el texto es un decimal simple: [-]digitos[.digitos]
    ! El texto termina en un blanco centinela: Fortran no garantiza evaluar
    ! las condiciones en cortocircuito, asi que ningun recorrido debe pasarse.
    function EsNumero(texto) result(valido)
        character(len=*), intent(in) :: texto
        logical :: valido
        integer :: i, enteros, decimales

        i = 1
        enteros = 0
        decimales = 1
        if (texto(i:i) == '-') i = i + 1
        do while (index('0123456789', texto(i:i)) > 0)
            i = i + 1
            enteros = enteros + 1
        end do
        if (texto(i:i) == '.') then
            i = i + 1
            decimales = 0
            do while (index('0123456789', texto(i:i)) > 0)
                i = i + 1
                decimales = decimales + 1
            end do
        end if
        valido = (enteros > 0) .and. (decimales > 0) .and. (i == len(texto))
    end function EsNumero

    ! Pide un numero entre minimo y maximo; repite hasta recibir uno valido.
    function LeerReal(mensaje, minimo, maximo) result(valor)
        character(len=*), intent(in) :: mensaje
        real(dp), intent(in) :: minimo, maximo
        real(dp) :: valor
        character(len=128) :: linea
        integer :: estado, i
        logical :: valido

        valor = 0.0_dp
        valido = .false.
        do while (.not. valido)
            write(*, '(a)', advance='no') mensaje
            read(*, '(a)', iostat=estado) linea
            if (estado /= 0) then
                write(*, '(/a)') 'Error: no hay mas datos de entrada.'
                stop 1
            end if
            ! Tabuladores y otros caracteres de control cuentan como blancos.
            do i = 1, len(linea)
                if (iachar(linea(i:i)) < iachar(' ')) linea(i:i) = ' '
            end do
            linea = adjustl(linea)

            valido = EsNumero(trim(linea) // ' ')
            if (valido) then
                read(linea, *) valor
                valido = (valor >= minimo) .and. (valor <= maximo)
            end if
            if (.not. valido) write(*, '(a)') &
                '  Dato invalido: escriba un numero dentro del rango indicado.'
        end do
    end function LeerReal

    ! Pide los tres parametros del salto.
    subroutine LeerDatos(masaParacaidista, masaEquipo, altura)
        real(dp), intent(out) :: masaParacaidista, masaEquipo, altura

        write(*, '(a)') 'Datos del salto'
        masaParacaidista = LeerReal('  Peso del paracaidista (0.001 a 100000 kg): ', &
                                    DATO_MINIMO, DATO_MAXIMO)
        masaEquipo       = LeerReal('  Peso de la impedimenta    (0 a 100000 kg): ', &
                                    0.0_dp, DATO_MAXIMO)
        altura           = LeerReal('  Altura de salto       (0.001 a 100000 m) : ', &
                                    DATO_MINIMO, DATO_MAXIMO)
    end subroutine LeerDatos

    !---------------------------------------------------------------------------
    ! Modelo fisico
    !---------------------------------------------------------------------------

    ! W = (m_p + m_e) * g, en newtons.
    function CalcularPeso(masaParacaidista, masaEquipo) result(peso)
        real(dp), intent(in) :: masaParacaidista, masaEquipo
        real(dp) :: peso

        peso = (masaParacaidista + masaEquipo) * G
    end function CalcularPeso

    ! tau = W / (beta g): tiempo en que la velocidad se acerca a W/beta.
    function ConstanteTiempo(peso, beta) result(tau)
        real(dp), intent(in) :: peso, beta
        real(dp) :: tau

        tau = peso / (beta * G)
    end function ConstanteTiempo

    ! Velocidad al llegar al suelo sin paracaidas: sqrt(2 g H).
    function VelocidadCaidaLibre(altura) result(v)
        real(dp), intent(in) :: altura
        real(dp) :: v

        v = sqrt(2.0_dp * G * altura)
    end function VelocidadCaidaLibre

    ! dv/dt = g - (beta g / W) v
    function Aceleracion(v, peso, beta) result(a)
        real(dp), intent(in) :: v, peso, beta
        real(dp) :: a

        a = G - (beta * G / peso) * v
    end function Aceleracion

    !---------------------------------------------------------------------------
    ! Solucion analitica (solo como referencia para medir el error)
    !---------------------------------------------------------------------------

    ! v(t) = (W/beta) (1 - e^(-t/tau))
    function VelocidadExacta(t, peso, beta) result(v)
        real(dp), intent(in) :: t, peso, beta
        real(dp) :: v, tau

        tau = ConstanteTiempo(peso, beta)
        v = (peso / beta) * (1.0_dp - exp(-t / tau))
    end function VelocidadExacta

    ! x(t) = (W/beta) (t + tau e^(-t/tau) - tau)
    function DistanciaExacta(t, peso, beta) result(x)
        real(dp), intent(in) :: t, peso, beta
        real(dp) :: x, tau

        tau = ConstanteTiempo(peso, beta)
        x = (peso / beta) * (t + tau * exp(-t / tau) - tau)
    end function DistanciaExacta

    !---------------------------------------------------------------------------
    ! Solucion numerica: Runge-Kutta de cuarto orden
    !---------------------------------------------------------------------------

    ! Paso h: 1/20 de la escala de tiempo mas corta del salto
    ! (tau, o el tiempo de caida libre sqrt(2H/g)).
    function CalcularPaso(peso, beta, altura) result(h)
        real(dp), intent(in) :: peso, beta, altura
        real(dp) :: h, tCaidaLibre

        tCaidaLibre = sqrt(2.0_dp * altura / G)
        h = min(ConstanteTiempo(peso, beta), tCaidaLibre) / PASOS_POR_ESCALA
    end function CalcularPaso

    ! Un paso RK4 del sistema dx/dt = v, dv/dt = Aceleracion(v).
    ! Los incrementos k1v, ..., k4v corresponden a la velocidad y
    ! k1x, ..., k4x, a la posicion.
    subroutine PasoRK4(h, peso, beta, x, v)
        real(dp), intent(in)    :: h, peso, beta
        real(dp), intent(inout) :: x, v
        real(dp) :: k1v, k1x, k2v, k2x, k3v, k3x, k4v, k4x

        k1v = h * Aceleracion(v,              peso, beta)
        k1x = h * v
        k2v = h * Aceleracion(v + k1v / 2.0_dp, peso, beta)
        k2x = h * (v + k1v / 2.0_dp)
        k3v = h * Aceleracion(v + k2v / 2.0_dp, peso, beta)
        k3x = h * (v + k2v / 2.0_dp)
        k4v = h * Aceleracion(v + k3v,        peso, beta)
        k4x = h * (v + k3v)

        x = x + (k1x + 2.0_dp * k2x + 2.0_dp * k3x + k4x) / 6.0_dp
        v = v + (k1v + 2.0_dp * k2v + 2.0_dp * k3v + k4v) / 6.0_dp
    end subroutine PasoRK4

    ! Integra desde el reposo hasta tocar el suelo (x = H).
    ! El ultimo paso se pasa del suelo: se repite desde el punto anterior con
    ! un paso s mas corto, corregido con el metodo de Newton (dx/ds = v)
    ! hasta que termina en x = H.
    subroutine SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje)
        real(dp), intent(in)  :: peso, beta, altura
        real(dp), intent(out) :: tAterrizaje, vAterrizaje
        real(dp) :: h, t, x, v, xAnterior, vAnterior, s

        h = CalcularPaso(peso, beta, altura)
        t = 0.0_dp
        x = 0.0_dp
        v = 0.0_dp
        xAnterior = 0.0_dp
        vAnterior = 0.0_dp

        do while (x < altura)
            xAnterior = x
            vAnterior = v
            call PasoRK4(h, peso, beta, x, v)
            t = t + h
        end do

        s = h
        do while (abs(x - altura) > TOLERANCIA_SUELO * altura)
            s = s - (x - altura) / v
            x = xAnterior
            v = vAnterior
            call PasoRK4(s, peso, beta, x, v)
        end do

        tAterrizaje = t - h + s
        vAterrizaje = v
    end subroutine SimularCaida

    !---------------------------------------------------------------------------
    ! Busqueda de beta por biseccion
    !---------------------------------------------------------------------------

    ! Beta con el que se aterriza a vObjetivo.
    ! La velocidad nunca supera W/beta, asi que la raiz esta en [0, W/vObjetivo].
    ! Requiere VelocidadCaidaLibre(H) > vObjetivo (lo revisa el programa principal).
    function BuscarBeta(peso, altura, vObjetivo) result(betaMedio)
        real(dp), intent(in) :: peso, altura, vObjetivo
        real(dp) :: betaMedio
        real(dp) :: betaInf, betaSup, tAterrizaje, vAterrizaje

        betaInf = 0.0_dp
        betaSup = peso / vObjetivo
        betaMedio = betaSup / 2.0_dp

        do while (betaSup - betaInf > TOLERANCIA_BETA * betaSup)
            betaMedio = (betaInf + betaSup) / 2.0_dp
            call SimularCaida(peso, betaMedio, altura, tAterrizaje, vAterrizaje)
            if (vAterrizaje > vObjetivo) then
                betaInf = betaMedio     ! frena poco: hace falta mas beta
            else
                betaSup = betaMedio     ! frena de mas: hace falta menos
            end if
        end do
    end function BuscarBeta

    !---------------------------------------------------------------------------
    ! Salida de resultados
    !---------------------------------------------------------------------------

    subroutine ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje)
        real(dp), intent(in) :: peso, beta, tAterrizaje, vAterrizaje

        write(*, '(/a)') 'Resultados'
        write(*, '(a, f12.4, a)') '  Peso combinado W          : ', peso, ' N'
        write(*, '(a, f12.4, a)') '  Constante beta            : ', beta, ' kg/s'
        write(*, '(a, f12.4, a)') '  Velocidad limite W/beta   : ', peso / beta, ' m/s'
        write(*, '(a, f12.4, a)') '  Tiempo de caida           : ', tAterrizaje, ' s'
        write(*, '(a, f12.4, a, f0.4, a)') '  Velocidad de aterrizaje   : ', &
            vAterrizaje, ' m/s (', vAterrizaje * KMH_POR_MS, ' km/h)'
    end subroutine ImprimirResultados

    ! Una fila: tiempo, v y x por RK4 junto a los valores exactos.
    subroutine ImprimirFila(t, x, v, peso, beta)
        real(dp), intent(in) :: t, x, v, peso, beta

        write(*, '(f10.3, 2f12.6, 2f14.4)') t, v, VelocidadExacta(t, peso, beta), &
            x, DistanciaExacta(t, peso, beta)
    end subroutine ImprimirFila

    ! Tabla de 0 a tFinal: RK4 contra la solucion analitica.
    subroutine ImprimirTabla(titulo, peso, beta, altura, tFinal)
        character(len=*), intent(in) :: titulo
        real(dp), intent(in) :: peso, beta, altura, tFinal
        real(dp) :: intervalo, h, t, x, v
        integer :: pasosPorFila, fila, paso

        intervalo = tFinal / FILAS_TABLA
        pasosPorFila = ceiling(intervalo / CalcularPaso(peso, beta, altura))
        h = intervalo / pasosPorFila
        t = 0.0_dp
        x = 0.0_dp
        v = 0.0_dp

        write(*, '(/a)') titulo
        write(*, '(a10, 2a12, 2a14)') 't (s)', 'v RK4', 'v exacta', 'x RK4', 'x exacta'
        call ImprimirFila(t, x, v, peso, beta)
        do fila = 1, FILAS_TABLA
            do paso = 1, pasosPorFila
                call PasoRK4(h, peso, beta, x, v)
            end do
            t = fila * intervalo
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
    real(dp) :: peso, vObjetivo, vCaidaLibre, beta, tAterrizaje, vAterrizaje, tInicio

    write(*, '(a/)') 'Caida amortiguada de un paracaidista (Fortran)'
    call LeerDatos(masaParacaidista, masaEquipo, altura)

    peso = CalcularPeso(masaParacaidista, masaEquipo)
    vObjetivo = V_OBJETIVO_KMH / KMH_POR_MS
    vCaidaLibre = VelocidadCaidaLibre(altura)

    if (vCaidaLibre <= vObjetivo) then
        ! Aqui la velocidad es menor que 8 km/h: cabe en f6.4.
        write(*, '(/a, f6.4, a)') 'En caida libre se llega a ', &
            vCaidaLibre * KMH_POR_MS, ' km/h: no hace falta paracaidas.'
    else
        beta = BuscarBeta(peso, altura, vObjetivo)
        call SimularCaida(peso, beta, altura, tAterrizaje, vAterrizaje)
        call ImprimirResultados(peso, beta, tAterrizaje, vAterrizaje)

        tInicio = TAUS_INICIO * ConstanteTiempo(peso, beta)
        if (tInicio < tAterrizaje) then
            call ImprimirTabla('Fase inicial (5 tau): RK4 contra solucion exacta', &
                               peso, beta, altura, tInicio)
        end if
        call ImprimirTabla('Caida completa: RK4 contra solucion exacta', &
                           peso, beta, altura, tAterrizaje)
    end if
end program paracaidas
