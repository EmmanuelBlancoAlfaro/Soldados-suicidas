# Secuencia de prompts

Prompts dados al asistente (Claude Code), en orden. Se copian tal como se escribieron.

## 1. Desarrollo inicial

> *Completar con los prompts de la sesión en la que se crearon los programas y los diagramas
> (historial de la cuenta con la que se trabajó).*

## 2. Revisión y refactorización (2026-12-04)

**Prompt 1: revisión contra el enunciado**

> I want you to take a look at the projects soldados-suicidas and soldados-suicidas-paradigma-funcional.
> Both are basically the same project, but using different programming paradigms. I want you to check,
> correct, fix, and refactor everything that needs to be change in order for both project to
> accomplish what is ask for in the document of the project @Proyecto_2026-2-1.pdf. I want you to
> qualify to x/100, give me a calification, and fix absolutely everything in order to be complete,
> with the specifications, such as high binding and low coupling (Read the pdf with the
> instructions). Use simple coding and programming, dont overcomplicate things, use simple and
> straighforward documentation, dont give gigantic paragraph of documentation, make it look clean,
> structured nice programming files. Also, make it somewhat simple but nicely done, so I can have an
> easier time learning how everything works for the project-defense.
> Modify both projects.

**Prompt 2: respuestas a las preguntas del asistente**

> - Ritmo: hacer todo y entregar un solo reporte.
> - Asistente: Claude Code, plan Pro, para ambos proyectos.
> - Simplificación: "No quiero que simplifiques los programas endureciendo las restricciones,
>   alambrando el código, o algo por el estilo. Solo quiero que implementes una programación
>   estructurada de manera que favorezca la sencillez del código, y que implementes un código más
>   limpio y entendible, no que hagas que el código esté alambrado, sea incapaz de cumplir en
>   ciertas situaciones, ni que tenga valores fijados desde el inicio."

**Prompt 3: segunda revisión**

> Please check again, both of them but with high mode activated, I want to make sure I get a 100/100

El asistente corrió una revisión de código a fondo (`/code-review high`) sobre los dos proyectos
y preguntó dos decisiones.

**Prompt 4: respuestas a las preguntas del asistente**

> - Rango de los datos: dominio físico (altura de 0.001 a 100 000 m, porque 100 km es el borde de
>   la atmósfera; paracaidista de 0.001 a 100 000 kg; impedimenta de 0 a 100 000 kg).
> - Formato de los números: decimal simple, `[-]dígitos[.dígitos]`, igual en todas las versiones.

### Qué cambió con estos prompts

| Antes | Después |
|---|---|
| Validador con exponente (`EsNumeroDecimal`, ~40 líneas por lenguaje) | `EsNumero`, más corto: `[-]dígitos[.dígitos]`, igual en las 3 versiones |
| Todos los datos entre 0.001 y 100 000 | Mismo rango, pero la impedimenta puede ser 0 (saltar sin equipo) |
| `h = min(0.01, τ/20)` (tope fijo de 0.01 s) | `h = min(τ, √(2H/g))/20` (sale de los datos) |
| Dos tablas siempre, aunque fueran iguales | La tabla inicial solo si la caída dura más de 5τ |
| Cálculo de `√(2gH)` dentro del programa principal | Módulo `VelocidadCaidaLibre` |
| README de 400 líneas | Documentación corta |
| Sin nota técnica ni prompts | `docs/nota-tecnica.md` y este archivo |

En la segunda revisión se detectó que reemplazar el ciclo de Newton por un solo paso proporcional
daba un β con error de 10⁻⁴ en saltos cortos (390.0817 en vez de 390.1307 para 0.5 m); se restauró
Newton. También se detectó que sin límites algunos datos colgaban el programa (alturas enormes,
masas de 10⁻³²⁰ kg); por eso se volvió al rango físico.
