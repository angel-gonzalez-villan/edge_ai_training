# Extra — Modelos de visión: la IA que "ve" imágenes

## Qué es

Un modelo de **visión y lenguaje** (VLM) recibe imágenes además de texto: puede describir una foto, explicar un gráfico, leer una tabla escaneada o transcribir un texto escrito a mano. Usaremos **Qwen2.5-VL-7B-Instruct** (licencia Apache 2.0), que funciona con la misma imagen de vLLM del curso y cabe junto a otro servidor (`GPU_MEM=0.3`).

Ideas para el aula: describir imágenes para alumnado con discapacidad visual, explicar gráficos de un libro de texto, digitalizar ejercicios manuscritos o comprobar si una infografía es comprensible.

> [!CAUTION]
> Las fotos del alumnado o de sus trabajos son **datos personales**. Aunque el modelo sea local, aplica las mismas normas que con el texto: solo lo necesario y, si es posible, sin caras ni nombres.

## Lanzarlo

El modelo se sirve en tu puerto del curso: así Open WebUI y tus scripts lo encuentran sin cambiar nada. Primero para tu servidor del curso:

```bash
bash ~/trabajo/modulo2/stop_vllm.sh
cd ~/edge_ai_training/extras/vision
bash start_vision.sh                 # la primera vez descarga ~16 GB
```

| Para… | Comando |
|---|---|
| Probar un modelo más reciente | `MODEL=Qwen/Qwen3-VL-8B-Instruct bash start_vision.sh` |
| Más imágenes por mensaje | `MAX_IMAGES=8 bash start_vision.sh` |
| Usar otro puerto (y mantener tu servidor del curso) | `PORT=8005 bash start_vision.sh` |
| Pararlo | `bash start_vision.sh --stop` (y después, si quieres, `start_vllm.sh` para volver al modelo del curso) |

## Usarlo

**En Open WebUI**

1. Recarga la página: aparece el modelo `Qwen/Qwen2.5-VL-7B-Instruct`.
2. Activa la capacidad de visión (solo la primera vez): *Panel de administración → Configuración → Modelos* → abre el modelo → en **Capacidades** marca **Visión** → *Guardar*.
3. En un chat nuevo, adjunta una imagen con **+** y pregunta.

**Desde Python** (con el entorno virtual del curso activo):

```bash
cd ~/edge_ai_training/extras/vision
python describe_image.py foto.jpg
python describe_image.py grafico.png "Explica este gráfico para alumnado de 2º de ESO"
```

El script envía la imagen **dentro del mensaje**, codificada en base64, junto a la pregunta. Fíjate en los tokens de entrada que muestra al final: una imagen ocupa cientos o miles de tokens, por eso el contexto (`MAX_CONTEXT`) importa.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| Open WebUI no deja adjuntar imágenes o el modelo responde que no ve nada | Activa **Visión** en las capacidades del modelo (paso 2) |
| *"... exceeds the maximum ... max_model_len"* al enviar una foto grande | Reduce la imagen o relanza con `MAX_CONTEXT=32768` |
| El puerto está en uso | Para tu servidor del curso (`stop_vllm.sh`) o usa `PORT=8005` |
| El contenedor se detiene al arrancar | El script lista los errores y guarda el registro completo en `~/vision-<usuario>.log` |

---

[← Volver al índice de extras](../README.md)