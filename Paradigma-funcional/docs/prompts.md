# Secuencia de prompts

Prompts dados al asistente (Claude Code), en orden, tomados de los originales.

## 1. Desarrollo inicial (2026-11-18)

**Prompt 1: configuración del entorno y enfoque en paradigma funcional**

> Quiero que tomes la instrucciones en el documento .docx que esta en la carpeta, son las
> instrucciones de mi proyecto, y realices el proyecto utilizando buenas prácticas de programación,
> funciones sencillas, entendibles, mantenlo simple pero adecuado. La única diferencia, es que necesito que
> soluciones los problemas pero en el paradigma funcional, especificamente con los lenguajes de
> Scheme y Haskell. Creo que no tengo ningún compilador para ellos, por lo que quizas tengas que
> instalarlos. Haz lo que consideres necesario, desarrolla el proyecto por etapas, con un buen
> readme.md, y un documento de especificacion de la implementacion técnica.
> Quiero que lo vayas desarrollando por etapas y que después de cada etapa te detengas para que yo
> haga commit (quiero que me des un mensaje de commit sencillo y corto) y luego continues con la
> siguiente etapa hasta que yo te de permiso

**Prompts 2 a 10: construcción y pruebas por etapas**

Después de cada etapa se probaba lo implementado, se hacía el commit correspondiente (estructura,
diseño, Haskell en 3 etapas, Scheme en 2 etapas y documentación) y se definía el siguiente paso:

| #   | Prompt                                                                                         |
| --- | ---------------------------------------------------------------------------------------------- |
| 2   | "Listo, ya lo instale" (después de instalar GHC y Guile)                                       |
| 3   | "listo, me parece que todo esta correcto, continua"                                            |
| 4   | "Quiero que lo realices de manera ordenada y utilices comentarios breves y descriptivos"       |
| 5   | "Revisa la funcionalidad del sistema con múltiples pruebas, luego continua"                    |
| 6   | "Listo, continue"                                                                              |
| 7   | "Refactoriza el código del archivo scheme para que tenga una mejor estructura, luego continua" |
| 8   | "Excelente, continua"                                                                          |
| 9   | "Continua"                                                                                     |
| 10  | "Listo, realiza una ultima serie de pruebas"                                                   |

## 2. Revisión y refactorización (2026-12-04)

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

| Antes                                                                              | Después                                                                                    |
| ---------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| Paso fijo `h = 0.05 s`                                                             | `h = min(τ, √(2H/g))/20`, sale de los datos                                                |
| Aterrizaje = primer estado que pasa el suelo (hasta 0.05 s tarde)                  | último paso acortado con Newton: termina en `x = H` (error relativo < 10⁻¹²)               |
| Cualquier número > 0 con `reads` / `string->number` (aceptaban formatos distintos) | `esNumero`: `[-]dígitos[.dígitos]`, mismo rango que el Proyecto 1; impedimenta puede ser 0 |
| β se duplicaba desde 1 antes de bisecar                                            | bisección directa en `[0, W/v_obj]`                                                        |
| Salto de 0.1 m daba `β = 0` y velocidad límite absurda                             | avisa que no hace falta paracaídas                                                         |
| Estado como lista `[x, v]` (con `head`, `!!`, `error`)                             | estado como par `(x, v)`: funciones totales                                                |
| Algoritmo distinto al del Proyecto 1                                               | mismo algoritmo: las 5 versiones dan la misma salida                                       |
| Sin nota técnica, prompts ni función matemática                                    | `docs/nota-tecnica.md`, este archivo y la sección 2 de la especificación                   |
