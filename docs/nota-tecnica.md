# Nota técnica: asistente de programación

## Asistente usado

| Dato      | Valor                                                                                                        |
| --------- | ------------------------------------------------------------------------------------------------------------ |
| Asistente | **Claude Code** (Anthropic), en la terminal                                                                  |
| Modelo    | Claude Opus 5.5 (`claude-opus-5-5`)                                                                          |
| Modalidad | **Suscripción Claude Pro** (no es la versión gratuita)                                                       |
| Uso       | Escribir, corregir y refactorizar el código en C, Pascal y Fortran; generar los diagramas y la documentación |

Se usó un solo asistente para todo el proyecto, así que no hace falta justificar asistentes
distintos. Claude Code trabaja directamente sobre los archivos del repositorio y puede compilar y
ejecutar los programas, lo que permitió comprobar que las tres versiones dan la misma salida.

## Uso de tokens

Datos tomados de los registros locales de Claude Code (`~/.claude/projects/…/*.jsonl`).

| Sesión                                             | Fecha        |      Entrada |       Salida | Caché (escritura) | Caché (lectura) |
| -------------------------------------------------- | ------------ | -----------: | -----------: | ----------------: | --------------: |
| Desarrollo inicial (C, Pascal, Fortran, diagramas) | octubre 2026 | sin registro | sin registro |      sin registro |    sin registro |
| Revisión y refactorización (ambos proyectos)       | 2026-12-04   |          170 |      153 466 |           310 086 |      17 955 163 |

- **Entrada / salida:** tokens del prompt y de la respuesta.
- **Caché:** contexto (archivos, conversación) que se reutiliza entre mensajes; se cobra más barato.
- La sesión de revisión trabajó sobre los dos proyectos (imperativo y funcional) a la vez e
  incluye dos rondas: refactorización y una segunda revisión a fondo. Los subagentes que el
  asistente usó en esa segunda revisión corren aparte y sus tokens no aparecen en este registro.
- **Desarrollo inicial: sin registro.** Los registros locales de esa sesión ya no se conservan,
  por la misma razón por la que no se tienen sus prompts (ver la nota de la sección 1 en
  [`prompts.md`](prompts.md)). Esto no cambia el costo: con suscripción se paga una cuota fija
  mensual, no por token.

## Costo

Con suscripción no se paga por token: se paga una cuota fija mensual que incluye el uso.

| Concepto                                               | Monto                                                  |
| ------------------------------------------------------ | ------------------------------------------------------ |
| Claude Pro (1 mes)                                     | US$ 20.00                                              |
| Tipo de cambio de venta (BCCR, 4 de diciembre de 2026) | ₡ 444.44 por US$                                       |
| **Costo del proyecto**                                 | **₡ 8 888.80** (20.00 × 444.44, un mes de suscripción) |

> Se usa el tipo de cambio de referencia de venta del Banco Central de Costa Rica publicado el
> viernes 4 de diciembre de 2026, el último disponible al preparar esta nota (sábado 5).
