# Ejercicio 3.3 — Preguntas para la consulta documental (RAG)

Haz **cada pregunta dos veces**:

1. **Sin documentos** (chat normal).
2. **Con documentos** (adjuntando el fichero o usando la colección de conocimiento con `#`).

Anota si la respuesta es correcta (✅), incorrecta (❌) o si el modelo dice que no lo sabe (🤷).

| # | Pregunta | Documento | Sin doc | Con doc |
|---|---|---|---|---|
| 1 | ¿A qué hora empiezan las clases en el IES Valle Verde? | Reglamento | | |
| 2 | ¿Cuántos retrasos injustificados equivalen a una falta leve? | Reglamento | | |
| 3 | ¿Qué formulario se usa para reclamar una calificación y en qué plazo? | Reglamento | | |
| 4 | ¿Con cuánta antelación hay que reservar las estaciones de IA y dónde? | Reglamento | | |
| 5 | ¿Puedo usar un chatbot en la nube para corregir redacciones con el nombre del alumnado? ¿Y en la estación local? | Reglamento | | |
| 6 | ¿Cuál es el presupuesto total del proyecto Raíces 2.0 y cuánto se dedica a sensores? | Proyecto | | |
| 7 | ¿Qué porcentaje de la nota corresponde a la guía de cultivo? | Proyecto | | |
| 8 | ¿Cada cuánto tiempo toman lecturas los sensores? | Proyecto | | |
| 9 | ¿Quién coordina el proyecto y de qué departamento es? | Proyecto | | |
| 10 | ¿Cuántos alumnos tiene matriculados el IES Valle Verde? | Ninguno (sin respuesta) | | |

## Para reflexionar en grupo

- ¿En qué preguntas el modelo **se inventó** la respuesta sin el documento? (alucinación)
- ¿Qué hace el modelo con la pregunta 10, cuya respuesta **no está** en ningún documento?
- Cambia el *system prompt* del chat para que responda **"No consta en los documentos"** cuando no encuentre la información. ¿Mejora?
- ¿Qué tipo de documentos de vuestro centro podrían aprovechar esto? ¿Qué cuidados hay que tener (datos personales, documentos desactualizados...)?
