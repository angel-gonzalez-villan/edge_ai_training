# Ejercicio 3.2 — Registro de experimentos con parámetros de generación

Usa **siempre la misma pregunta** y cambia **un solo parámetro cada vez**.
En Open WebUI los parámetros están en el panel de **Controles del chat** (icono de ajustes ⚙️ / "Controls", arriba a la derecha del chat) → *Parámetros avanzados*.

**Pregunta de prueba sugerida:**
> Escribe el inicio de un cuento para alumnado de 1º de Primaria sobre un robot que aprende a sembrar tomates.

| Prueba | temperature | top_p | max_tokens | ¿Qué observo? (longitud, creatividad, coherencia, repeticiones) |
|---|---|---|---|---|
| A (referencia) | 0.7 | 1.0 | 300 | |
| B | 0.0 | 1.0 | 300 | |
| C (repite B) | 0.0 | 1.0 | 300 | ¿Sale exactamente igual que B? |
| D | 1.5 | 1.0 | 300 | |
| E | 1.5 | 0.5 | 300 | |
| F | 0.7 | 1.0 | 40 | ¿Qué pasa con el final del texto? |

## Preguntas para el grupo

1. ¿Qué valor de `temperature` usaríais para **corregir un examen tipo test**? ¿Y para **generar ideas** de actividades?
2. ¿Por qué la prueba F termina "a medias"? ¿Qué campo de la API lo indica? (pista: `finish_reason`)
3. ¿Qué diferencia hay entre bajar `temperature` y bajar `top_p`?

## Resumen rápido

| Parámetro | Qué controla | Valores típicos |
|---|---|---|
| `temperature` | Aleatoriedad. 0 = casi determinista; >1 = muy creativo/caótico | 0–0.3 tareas exactas · 0.7 uso general · 1.0+ lluvia de ideas |
| `top_p` | Solo considera los tokens más probables hasta sumar esa probabilidad | 0.9–1.0 |
| `max_tokens` | Longitud máxima de la **respuesta** (no incluye la pregunta) | Según tarea |
| *System prompt* | Rol, tono, formato y límites del asistente | Ver Módulo 4 |
