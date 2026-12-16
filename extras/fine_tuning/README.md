# Extra — Entrenamiento y ajuste fino (*fine-tuning*) en la ZGX Nano

## Qué es y cuándo merece la pena

En el curso hemos **usado** modelos ya entrenados. Ajustarlos significa **seguir entrenándolos** con ejemplos propios para que aprendan un estilo, un formato o un vocabulario concretos.

| Quieres que el modelo… | Mejor opción | Por qué |
|---|---|---|
| Conozca **información** del centro (normas, proyectos, horarios) | **RAG** (módulo 3 y [extra RAG](../better_rag/README.md)) | Se actualiza subiendo el documento nuevo; el ajuste fino no "memoriza" datos de forma fiable |
| Responda con un **tono o formato** fijo | Primero, **mensaje de sistema** (módulo 4) | Gratis e inmediato; muchas veces es suficiente |
| Haga **siempre igual** una tarea muy concreta (p. ej. corregir con una rúbrica, clasificar incidencias con vuestras categorías) y los dos anteriores no bastan | **Ajuste fino con LoRA** | El modelo aprende el patrón a partir de cientos de ejemplos |
| Entender **cómo aprende** un modelo de lenguaje | **Entrenar uno pequeño desde cero** | Didáctico: un modelo diminuto en minutos (ver más abajo) |

> Entrenar un modelo de lenguaje **grande** desde cero no es realista en ninguna estación: requiere billones de tokens de texto y miles de GPU durante semanas. Lo que sí es realista en la ZGX Nano es **ajustar** modelos abiertos ya entrenados.

## ¿Qué cabe en 128 GB?

Entrenar necesita bastante más memoria que solo usar el modelo (además de los pesos, hay que guardar gradientes y el estado del optimizador). Valores **orientativos**:

| Técnica | Qué se entrena | Memoria aprox. por cada 1.000 millones de parámetros | En la ZGX Nano |
|---|---|---|---|
| Ajuste **completo** (BF16) | Todos los pesos | ~16 GB | Modelos pequeños (hasta ~3-7B) |
| **LoRA** | Unas pocas matrices pequeñas "añadidas" al modelo; el resto queda congelado | ~2-3 GB | Cómodo hasta ~30B |
| **QLoRA** | Como LoRA, con el modelo base cuantizado a 4 bits | ~0,7-1 GB | Hasta ~70B |

Súmale memoria para los ejemplos que se procesan a la vez (depende de su longitud). **LoRA es el punto de partida recomendado**: rápido, con poca memoria, y el resultado es un fichero pequeño (un *adaptador* de decenas o cientos de MB) que se aplica sobre el modelo original.

> [!WARNING]
> Un entrenamiento ocupa la estación durante minutos u horas y mucha memoria: hazlo **sin los servidores del curso en marcha** (`docker ps`, `free -h`).

## El proceso, paso a paso

1. **Define la tarea y cómo medirla.** Por ejemplo: "dado un comentario del alumnado, devolver su categoría según nuestra lista". Reserva un conjunto de ejemplos que **no** se usarán para entrenar, para comparar después.
2. **Prepara los datos**: de cientos a unos pocos miles de ejemplos en formato de conversación (un fichero JSONL, una línea por ejemplo):
   ```json
   {"messages": [{"role": "system", "content": "Clasifica el comentario."}, {"role": "user", "content": "No entiendo las fracciones"}, {"role": "assistant", "content": "dificultad_contenido"}]}
   ```
   Calidad antes que cantidad: ejemplos correctos, variados y coherentes entre sí.
3. **Elige el modelo base** y revisa su **licencia** (como en el módulo 2): con LoRA, un modelo de 3-8B suele bastar para tareas concretas.
4. **Entrena** con una de las herramientas de abajo (todas tienen guía oficial para el chip GB10).
5. **Evalúa** con los ejemplos reservados, comparando el modelo ajustado con el original **y** con el original + un buen mensaje de sistema. Si no mejora claramente, no compensa mantenerlo.
6. **Sírvelo con vLLM**, que puede cargar adaptadores LoRA sobre el modelo base (`--enable-lora --lora-modules mi-adaptador=/ruta/al/adaptador`; ver la [documentación de LoRA en vLLM](https://docs.vllm.ai/en/latest/features/lora.html)). Open WebUI y tus scripts lo usan como cualquier otro modelo.

> [!CAUTION]
> **Datos personales:** un modelo ajustado puede llegar a reproducir fragmentos de sus ejemplos. No entrenes con datos identificables del alumnado; seudonimiza o usa ejemplos inventados, y aplica las mismas normas que con cualquier tratamiento de datos.

## Herramientas y guías oficiales para el GB10

La ZGX Nano usa el mismo chip que la NVIDIA DGX Spark, así que estas guías de NVIDIA funcionan tal cual (adaptando usuario y rutas):

| Guía | Para qué | Nivel |
|---|---|---|
| [**Unsloth**](https://build.nvidia.com/spark/unsloth) · [documentación](https://docs.unsloth.ai/) | LoRA y QLoRA rápidos y con poca memoria, con cuadernos de ejemplo listos para adaptar | Recomendado para empezar |
| [**LLaMA Factory**](https://build.nvidia.com/spark/llama-factory) · [documentación](https://llamafactory.readthedocs.io/) | Ajuste fino con **interfaz web** (sin programar): eliges modelo, datos y parámetros en el navegador | Inicial |
| [**PyTorch fine-tuning**](https://build.nvidia.com/spark/pytorch-fine-tune) | Ajuste con PyTorch y las librerías de Hugging Face, para entender cada paso | Intermedio |
| [**NeMo fine-tuning**](https://build.nvidia.com/spark/nemo-fine-tune) | El marco de NVIDIA para entrenamiento a mayor escala | Avanzado |
| [**VLM fine-tuning**](https://build.nvidia.com/spark/vlm-finetuning) | Ajustar modelos de **visión** (como el del [extra de visión](../vision/README.md)) | Intermedio |
| [**FLUX fine-tuning**](https://build.nvidia.com/spark/flux-finetuning) | Enseñar un estilo o un objeto a un modelo de **imágenes** (DreamBooth + LoRA) | Intermedio |

Documentación de referencia de Hugging Face: [TRL — `SFTTrainer`](https://huggingface.co/docs/trl/sft_trainer) (el entrenador de ajuste supervisado que usan casi todas las herramientas) y [PEFT](https://huggingface.co/docs/peft/index) (LoRA y otras técnicas de ajuste eficiente). Conjuntos de datos abiertos para practicar: [huggingface.co/datasets](https://huggingface.co/datasets).

## Entrenar un modelo pequeño desde cero (para aprender)

[**nanoGPT**](https://github.com/karpathy/nanoGPT) entrena un modelo de lenguaje diminuto (por ejemplo, con las obras de Shakespeare o con cualquier texto vuestro) en pocos minutos en la GPU de la estación. No sirve para producción, pero es la mejor forma de **ver** lo que vimos en la teoría: cómo baja el error durante el entrenamiento y cómo el modelo pasa de escribir letras al azar a producir palabras y frases. Muy útil como proyecto con alumnado de Bachillerato o FP de informática.

---

[← Volver al índice de extras](../README.md)