# Nota técnica: asistente de programación

## Asistente usado

| Dato | Valor |
|---|---|
| Asistente | **Claude Code** (Anthropic), en la terminal |
| Modelo | Claude Opus 5.5 (`claude-opus-5-5`) |
| Modalidad | **Suscripción Claude Pro** (no es la versión gratuita) |
| Uso | Escribir, corregir y refactorizar el código en C, Pascal y Fortran; generar los diagramas y la documentación |

Se usó un solo asistente para todo el proyecto, así que no hace falta justificar asistentes
distintos. Claude Code trabaja directamente sobre los archivos del repositorio y puede compilar y
ejecutar los programas, lo que permitió comprobar que las tres versiones dan la misma salida.

## Uso de tokens

Datos tomados de los registros locales de Claude Code (`~/.claude/projects/…/*.jsonl`).

| Sesión | Fecha | Entrada | Salida | Caché (escritura) | Caché (lectura) |
|---|---|---:|---:|---:|---:|
| Desarrollo inicial (C, Pascal, Fortran, diagramas) | oct–nov 2026 | *completar* | *completar* | *completar* | *completar* |
| Revisión y refactorización (ambos proyectos) | 2026-12-04 | 170 | 153 466 | 310 086 | 17 955 163 |

- **Entrada / salida:** tokens del prompt y de la respuesta.
- **Caché:** contexto (archivos, conversación) que se reutiliza entre mensajes; se cobra más barato.
- La sesión de revisión trabajó sobre los dos proyectos (imperativo y funcional) a la vez e
  incluye dos rondas: refactorización y revisión a fondo con `/code-review high`. Los agentes de
  esa revisión automática corren aparte y no aparecen en este registro.
- La fila de desarrollo inicial se debe completar con el historial de la cuenta con la que se
  hizo (en Claude Code: comando `/cost` o `/usage` al final de la sesión).

## Costo

Con suscripción no se paga por token: se paga una cuota fija mensual que incluye el uso.

| Concepto | Monto |
|---|---|
| Claude Pro (1 mes) | US$ 20.00 |
| Tipo de cambio de referencia | ₡ 505 por US$ |
| **Costo del proyecto** | **≈ ₡ 10 100** (un mes de suscripción) |

> El tipo de cambio es de referencia: se debe actualizar con el tipo de cambio de venta del BCCR
> del día en que se pagó la suscripción.
