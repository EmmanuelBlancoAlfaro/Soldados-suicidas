# Versión en C

Implementación del [diseño](../Diagramas/) en C99. Todo está en [`paracaidas.c`](paracaidas.c).

## Compilar y ejecutar

```sh
gcc -std=c99 -Wall -Wextra -O2 paracaidas.c -o paracaidas -lm
./paracaidas
```

- `-std=c99`: se usa `fmin`, que es de C99.
- `-lm`: enlaza la biblioteca matemática (`exp`, `sqrt`, `ceil`, `fmin`).
- En Windows sirve GCC de MSYS2 / MinGW-w64.

## Cómo se traduce el diseño

| En el diseño | En C |
|---|---|
| Módulo que devuelve un valor | `static double Funcion(...)` |
| Parámetro de salida (`x`, `v`, `tAterrizaje`…) | puntero: `double *x`, se escribe con `*x = …` |
| Constante con nombre | `#define G 9.81` |
| `Mientras` / `Para` | `while` / `for` |

- **`static`** en cada función: solo se ven dentro de este archivo.
- **Lectura segura:** `fgets` lee la línea (si es muy larga, se descarta el resto), se quitan los
  espacios y `EsNumero` revisa el formato `[-]dígitos[.dígitos]`. Solo entonces `strtod` la
  convierte y se revisa el rango. Así C acepta exactamente lo mismo que Pascal y Fortran
  (`strtod` sola aceptaría también `0x10`, `1e3` o `inf`).
- **Sin variables globales:** las variables viven en `main` y pasan por parámetro.
