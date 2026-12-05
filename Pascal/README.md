# Versión en Pascal

Implementación del [diseño](../Diagramas/) en Free Pascal. Todo está en
[`paracaidas.pas`](paracaidas.pas).

## Compilar y ejecutar

```sh
fpc -O2 paracaidas.pas
./paracaidas
```

Requiere Free Pascal 3.x (en Windows: instalador oficial o Lazarus).

## Cómo se traduce el diseño

| En el diseño | En Pascal |
|---|---|
| Módulo que devuelve un valor | `function` |
| Módulo sin valor de retorno | `procedure` |
| Parámetro de salida | `var x: Double` |
| `Mientras` / `Para` | `while … do` / `for … to … do` |

- **Constantes `Double(…)`:** sin el tipo, Free Pascal las guarda con 80 bits y los resultados
  cambiarían en los últimos decimales respecto a C y Fortran.
- **`Longint` en los contadores de la tabla:** en Free Pascal `Integer` llega solo a 32 767.
- **`EsNumero` antes de `Val`:** `Val` sola aceptaría también `$10` (hexadecimal) o `1e3`. Con la
  revisión previa, Pascal acepta exactamente lo mismo que C y Fortran.
- **Cortocircuito:** Free Pascal evalúa `and` en cortocircuito, por eso `EsNumero` puede revisar
  `(i <= Length(texto)) and (texto[i] ...)` sin leer fuera del texto.
- **Variables del programa principal** declaradas justo antes del `begin` final: ningún
  subprograma las ve, todo pasa por parámetro.
