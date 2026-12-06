# Nota técnica: asistente de programación

## Asistente usado

| Dato | Valor |
|---|---|
| Asistente | **Claude Code** (Anthropic), en la terminal |
| Modelo | Claude Opus 5.5 (`claude-opus-5-5`) |
| Modalidad | **Suscripción Claude Pro** (no es la versión gratuita) |
| Uso | Escribir el código en Haskell y Scheme, las pruebas y la documentación; luego revisarlo y refactorizarlo |

Se usó un solo asistente, así que no hace falta justificar asistentes distintos. Claude Code
trabaja sobre los archivos del repositorio y puede compilar, ejecutar y probar los programas, lo
que permitió verificar que Haskell y Scheme dan la misma salida que la versión en C.

## Uso de tokens

Datos tomados de los registros locales de Claude Code (`~/.claude/projects/…/*.jsonl`).

| Sesión | Fecha | Respuestas | Entrada | Salida | Caché (escritura) | Caché (lectura) |
|---|---|---:|---:|---:|---:|---:|
| Desarrollo inicial | 2026-11-18 | 52 | 124 | 94 904 | 135 820 | 5 408 748 |
| Revisión y refactorización (ambos proyectos) | 2026-12-04 | 85 | 170 | 153 466 | 310 086 | 17 955 163 |
| **Total** | | **137** | **294** | **248 370** | **445 906** | **23 363 911** |

- **Entrada / salida:** tokens del prompt y de la respuesta.
- **Caché:** contexto (archivos, conversación) que se reutiliza entre mensajes; se cobra más barato.
- La sesión de revisión trabajó sobre los dos proyectos (imperativo y funcional) a la vez e
  incluye dos rondas: refactorización y una segunda revisión a fondo. Los subagentes que el
  asistente usó en esa segunda revisión corren aparte y sus tokens no aparecen en este registro.

## Costo

Con suscripción no se paga por token: se paga una cuota fija mensual que incluye el uso.

| Concepto | Monto |
|---|---|
| Claude Pro (1 mes) | US$ 20.00 |
| Tipo de cambio de venta (BCCR, 4 de diciembre de 2026) | ₡ 444.44 por US$ |
| **Costo del proyecto** | **₡ 8 888.80** (20.00 × 444.44, un mes de suscripción) |

> Se usa el tipo de cambio de referencia de venta del Banco Central de Costa Rica publicado el
> viernes 4 de diciembre de 2026, el último disponible al preparar esta nota (sábado 5).
