# Ejercicio 3.2 — Parámetros de generación (respuestas)

**1. ¿Qué `temperature` para corregir un test? ¿Y para generar ideas?**
Para tareas exactas (corregir un test, extraer datos, clasificar): **0 – 0,2**, porque queremos siempre la respuesta más probable. Para una lluvia de ideas o textos creativos: **0,8 – 1,2**, para obtener variedad.

**2. ¿Por qué la prueba F termina a medias? ¿Qué campo lo indica?**
Porque alcanza el límite de `max_tokens` (40): el modelo no "decide" terminar, se le corta. La API lo indica con `finish_reason: "length"` (cuando termina por sí solo, es `"stop"`).

**3. ¿Qué diferencia hay entre bajar `temperature` y bajar `top_p`?**
- `temperature` **cambia la forma** de la distribución de probabilidad de todos los tokens: baja = se concentra en los más probables; alta = se reparte y aparecen opciones raras.
- `top_p` **descarta** los tokens poco probables: solo considera los más probables hasta sumar esa probabilidad (con 0,5, la mitad superior de la masa de probabilidad).

Por eso la prueba E (temperatura 1,5 con `top_p` 0,5) es más coherente que la D: la temperatura alta da variedad, pero `top_p` impide elegir palabras disparatadas.

**Pruebas B y C (temperatura 0, repetidas):** salen prácticamente idénticas. Puede haber diferencias mínimas por cómo la GPU procesa las peticiones en lote, pero el comportamiento es casi determinista.