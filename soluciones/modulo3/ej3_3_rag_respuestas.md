# Ejercicio 3.3 — Consulta documental / RAG (respuestas)

| # | Pregunta | Respuesta correcta |
|---|---|---|
| 1 | Hora de inicio de las clases | **8:15** (el centro abre a las 7:50) |
| 2 | Retrasos que equivalen a una falta leve | **6** retrasos injustificados en un trimestre |
| 3 | Reclamar una calificación | Formulario **RC-03**, en Secretaría, en **2 días hábiles** (aclaraciones previas en 24 h) |
| 4 | Reserva de las estaciones de IA | **48 horas** de antelación, en la plataforma **"ReservAula"** (máx. 2 franjas semanales por departamento) |
| 5 | Corregir redacciones con el nombre del alumnado | En la nube **no** (prohibido introducir datos personales identificables). En la estación local **sí**, pero **seudonimizados** (p. ej. "A-07") |
| 6 | Presupuesto del proyecto Raíces 2.0 | **1.850 €**; **610 €** para sensores y placas |
| 7 | Peso de la guía de cultivo en la nota | **25 %** |
| 8 | Frecuencia de lectura de los sensores | Cada **30 minutos** |
| 9 | Coordinación del proyecto | **Marta Iglesias Roldán**, Departamento de Biología y Geología |
| 10 | Alumnado matriculado | **No consta** en los documentos: lo correcto es que lo diga, no que invente una cifra |

## Para reflexionar

- **Sin documentos**, el modelo responde a casi todo con seguridad, pero se lo **inventa**: el IES Valle Verde y el proyecto Raíces 2.0 son ficticios y no puede conocerlos. Eso es una **alucinación**.
- **Con documentos**, responde con lo que dice el texto. Si alguna respuesta falla, suele ser porque la búsqueda no encontró el fragmento adecuado: reformular la pregunta con palabras del documento ayuda.
- **Pregunta 10:** sin instrucciones, muchos modelos inventan un número. Un *system prompt* como *"Responde solo con la información de los documentos. Si no aparece, responde 'No consta en los documentos'"* mejora mucho este comportamiento.
- **Cuidados:** documentos actualizados, sin datos personales que no deban estar ahí, y comprobar siempre la fuente antes de dar por buena una respuesta.