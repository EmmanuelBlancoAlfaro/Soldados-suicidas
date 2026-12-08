# Secuencia de prompts

Prompts dados al asistente (Claude Code), en orden. La sección 1 es una reconstrucción aproximada
(ver la nota al inicio de esa sección).

## 1. Desarrollo inicial (octubre de 2026)

> **Nota sobre esta sección.** Los prompts originales de la etapa de desarrollo inicial no se
> conservaron. Cuando se trabajó esa etapa, el equipo contaba con la descripción general del
> proyecto, pero no con las condiciones de entrega completas, entre ellas el requisito de
> documentar la secuencia de prompts; por eso no se guardó una copia en ese momento. Los
> registros locales del asistente tampoco conservan ya esa sesión (porque fue hace mucho tiempo), por lo que no fue posible
> recuperarlos.
>
> A continuación se presenta una **reconstrucción aproximada** de los temas que se le pidieron al
> asistente en esa etapa, en el orden en que se trabajaron. No es una transcripción literal: la
> redacción es aproximada y refleja lo que el equipo recuerda haber solicitado.

**Prompt 1: entender el problema y organizar el proyecto**

> We have a project for our programming languages class about the "soldados suicidas" problem—basically
> calculating the parachute resistance needed so a person lands safely given their weight, gear
> weight, and jump height, and showing how the fall behaves. We have to do it using the imperative
> paradigm in three languages (Pascal, C and Fortran). Before coding, explain how the problem works and suggest a clean,
> modular file structure using good programming practices so the code stays easy to understand.

**Prompt 2: implementar las tres versiones, validaciones y tablas**

> Okay, let's implement the solution in the three imperative languages following that structure.
> Keep the code clean and not overly complicated. Make sure to validate all user inputs properly
> so weird formats or out-of-range values don't break anything, and print clear tables showing
> the fall (both the initial part and the full jump) along with a comparison of how fast they'd
> hit the ground without a parachute.

**Prompt 3: probar distintos casos y arreglar detalles**

> We tested the programs with very short jumps, normal jumps, and super high altitudes. Help us
> double-check that the results make sense across those cases and fix any formatting or alignment
> issues in the tables.

**Prompt 4: diagramas y README**

> Now that all three versions work, help us generate the flow and design diagrams for the project
> and write a detailed `README.md` explaining the methods you used to solve the problem, how the
> files are organized in each language, and how to compile and run them.

### 2. Revisión y refactorización (2026-12-04)

**Prompt 11: revisión contra el enunciado**

> I want you to take a look at the projects soldados-suicidas and soldados-suicidas-paradigma-funcional.
> Both are basically the same project, but using different programming paradigms. I want you to check,
> correct, fix, and refactor everything that needs to be change in order for both project to
> accomplish what is ask for in the document of the project @Proyecto_2026-2-1.pdf. I want you to
> qualify to x/100, give me a calification, and fix errors using
> the specifications, such as high binding and low coupling (Read the pdf with the
> instructions). Use simple coding and programming, dont overcomplicate things, use simple and
> straighforward documentation, dont give gigantic paragraph of documentation, make it look clean,
> structured nice programming files.
> Modify both projects.

**Prompt 12: respuestas a las preguntas del asistente**

> - Ritmo: hacer todo y entregar un solo reporte.
> - Asistente: Claude Code, plan Pro, para ambos proyectos.
> - Simplificación: "No quiero que simplifiques los programas endureciendo las restricciones,
>   alambrando el código, o algo por el estilo. Solo quiero que implementes una programación
>   estructurada de manera que favorezca la sencillez del código, y que implementes un código más
>   limpio y entendible, no que hagas que el código esté alambrado, sea incapaz de cumplir en
>   ciertas situaciones, ni que tenga valores fijados desde el inicio."

**Prompt 13: segunda revisión**

> Please check again, both of them but with high mode activated.

El asistente hizo una segunda revisión a fondo de los dos proyectos y preguntó dos decisiones.

**Prompt 14: respuestas a las preguntas del asistente**

> - Rango de los datos: dominio físico (altura de 0.001 a 100 000 m, porque 100 km es el borde de
>   la atmósfera; paracaidista de 0.001 a 100 000 kg; impedimenta de 0 a 100 000 kg).
> - Formato de los números: decimal simple, `[-]dígitos[.dígitos]`, igual en todas las versiones.

### Qué cambió con estos prompts

| Antes                                                                | Después                                                                 |
| -------------------------------------------------------------------- | ----------------------------------------------------------------------- |
| Validador con exponente (`EsNumeroDecimal`, ~40 líneas por lenguaje) | `EsNumero`, más corto: `[-]dígitos[.dígitos]`, igual en las 3 versiones |
| Todos los datos entre 0.001 y 100 000                                | Mismo rango, pero la impedimenta puede ser 0 (saltar sin equipo)        |
| `h = min(0.01, τ/20)` (tope fijo de 0.01 s)                          | `h = min(τ, √(2H/g))/20` (sale de los datos)                            |
| Dos tablas siempre, aunque fueran iguales                            | La tabla inicial solo si la caída dura más de 5τ                        |
| Cálculo de `√(2gH)` dentro del programa principal                    | Módulo `VelocidadCaidaLibre`                                            |
| README de 400 líneas                                                 | Documentación corta                                                     |
| Sin nota técnica ni prompts                                          | `docs/nota-tecnica.md` y este archivo                                   |

En la segunda revisión se detectó que reemplazar el ciclo de Newton por un solo paso proporcional
daba un β con error de 10⁻⁴ en saltos cortos (390.0817 en vez de 390.1307 para 0.5 m); se restauró
Newton. También se detectó que sin límites algunos datos colgaban el programa (alturas enormes,
masas de 10⁻³²⁰ kg); por eso se volvió al rango físico.
