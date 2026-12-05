# Versión en Fortran

Implementación del [diseño](../Diagramas/) en Fortran 2008. Todo está en
[`paracaidas.f90`](paracaidas.f90).

## Compilar y ejecutar

```sh
gfortran -std=f2008 -Wall -O2 paracaidas.f90 -o paracaidas
./paracaidas
```

## Cómo se traduce el diseño

| En el diseño | En Fortran |
|---|---|
| Módulo que devuelve un valor | `function … result(…)` |
| Módulo sin valor de retorno | `subroutine` (se llama con `call`) |
| Parámetro de entrada / salida | `intent(in)` / `intent(out)` / `intent(inout)` |
| Constante con nombre | `real(dp), parameter :: G = 9.81_dp` |
| `Mientras` / `Para` | `do while` / `do i = 1, n` |

- **Todo en un `module`:** si los subprogramas estuvieran dentro del `program`, podrían ver sus
  variables (*host association*), que es lo mismo que tener globales. En el módulo, todo dato
  entra y sale por parámetros.
- **`private` / `public`:** el módulo solo deja ver lo que usa el programa principal.
- **`implicit none`:** toda variable debe declararse.
- **`real64` (`dp`):** doble precisión, igual que `double` en C.
- **`EsNumero` antes de leer:** la lectura libre `read(linea, *)` aceptaría `80,5` como 80, `2*40`
  como 40 (factor de repetición) y `80 kg` como 80. Con la revisión previa, Fortran acepta
  exactamente lo mismo que C y Pascal.
- **Centinela en `EsNumero`:** Fortran no garantiza evaluar las condiciones en cortocircuito, así
  que el texto se pasa con un blanco al final; ningún recorrido llega a salirse del texto.
