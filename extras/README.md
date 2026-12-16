# Apéndice — Extras

Material para seguir explorando la estación después del curso. Cada extra es **independiente** (tiene su propia carpeta, con una guía y sus scripts) y se puede usar sin haber hecho los ejercicios, con cualquier usuario que pueda usar Docker.

| Extra | Qué es | Memoria aprox. |
|---|---|---|
| 🧠 [**Qwen4-35B-A3B en FP8**](qwen4/README.md) | Un modelo mucho mayor que el del curso, rápido gracias a su arquitectura MoE | ~96 GB (estación entera) |
| 👁️ [**Modelos de visión**](vision/README.md) | La IA que "ve": describe fotos, explica gráficos, lee textos escritos a mano | ~38 GB (como un servidor del curso) |
| 🧑‍💻 [**Asistente de programación**](code_assistant/README.md) | Chat sobre tu código y autocompletado en VS Code con la extensión Continue, sin que el código salga del centro | ~48 GB |
| 📚 [**Un RAG mejor**](better_rag/README.md) | Embeddings y *reranking* de más calidad y Docling para PDF, tablas y escaneos en Open WebUI | ~13 GB |
| 🔌 [**Agentes con MCP**](mcp/README.md) | Publicar herramientas una vez y usarlas desde Open WebUI, Python o VS Code | Mínima |
| 🎓 [**Entrenamiento y ajuste fino**](fine_tuning/README.md) | Cuándo merece la pena ajustar un modelo, qué cabe en 128 GB (LoRA, QLoRA) y guías para hacerlo en el GB10 | Variable (la estación entera mientras entrena) |
| 🔗 [**Unir dos estaciones**](two_stations/README.md) | Repartir un modelo entre dos ZGX Nano para servir modelos de más de 128 GB | Dos estaciones enteras |
| 🧭 [**Para seguir aprendiendo**](#para-seguir-aprendiendo) | Comparativas de modelos, guías oficiales de NVIDIA y llm-d | — |

> [!TIP]
> La memoria de la estación es **compartida**: antes de lanzar un extra, mira lo que hay en marcha (`docker ps`, `free -h`) y para lo que no uses. Casi todos los extras usan **tu puerto del curso**, así que Open WebUI y tus scripts los encuentran sin cambiar nada.

```bash
cd ~/edge_ai_training && git pull        # para tener los extras más recientes
```

---

## Para seguir aprendiendo

### Comparar y elegir modelos

Salen modelos nuevos casi cada semana. Para saber cuáles merecen la pena, **[Artificial Analysis — LLM Leaderboard](https://artificialanalysis.ai/leaderboards/models)** compara modelos de OpenAI, Anthropic, Google, Meta, Qwen, Mistral y otros en **calidad** (un índice que combina muchas pruebas), **velocidad**, **precio** y **contexto**.

- Filtra por **modelos de pesos abiertos** (*open weights*): son los que se pueden descargar y ejecutar en la estación.
- La velocidad y el precio que muestra son los de **proveedores en la nube**, no los de la ZGX Nano. Para estimar la velocidad aquí, usa la regla del ejercicio 2.0: **273 GB/s ÷ GB que se leen por token**.
- Antes de desplegar un modelo, comprueba su **tamaño** (¿cabe en 128 GB, y con qué cuantización?) y su **licencia** en la ficha de Hugging Face, como en el módulo 2.

### Guías oficiales de NVIDIA (DGX Spark)

La HP ZGX Nano usa el mismo chip **GB10** que la NVIDIA DGX Spark, así que sus guías paso a paso (*playbooks*) sirven tal cual: **[build.nvidia.com/spark](https://build.nvidia.com/spark)** (código en [github.com/NVIDIA/dgx-spark-playbooks](https://github.com/NVIDIA/dgx-spark-playbooks)). Algunas especialmente útiles después del curso:

| Tema | Guía | Para qué |
|---|---|---|
| Servir modelos | [vLLM](https://build.nvidia.com/spark/vllm) | Lo del módulo 2, con la lista de modelos probados en el GB10, y cómo usar dos estaciones |
| | [Speculative decoding](https://build.nvidia.com/spark/speculative-decoding) · [NVFP4](https://build.nvidia.com/spark/nvfp4-quantization) | Más tokens/s: decodificación especulativa y cuantización a 4 bits propia de Blackwell |
| Chat | [Open WebUI](https://build.nvidia.com/spark/open-webui) | Open WebUI con Ollama (alternativa a vLLM, más sencilla para un solo usuario) |
| Imágenes | [ComfyUI](https://build.nvidia.com/spark/comfy-ui) | Generar imágenes con modelos abiertos (revisa las licencias de cada modelo) |
| Visión | [Multi-modal inference](https://build.nvidia.com/spark/multi-modal-inference) · [Live VLM WebUI](https://build.nvidia.com/spark/live-vlm-webui) | Modelos de visión, también con la cámara en tiempo real |
| Ajuste fino | [Unsloth](https://build.nvidia.com/spark/unsloth) · [LLaMA Factory](https://build.nvidia.com/spark/llama-factory) | Adaptar un modelo a vuestros textos con LoRA (más guías en el extra [Entrenamiento y ajuste fino](fine_tuning/README.md)) |
| Programación | [Vibe coding](https://build.nvidia.com/spark/vibe-coding) | Asistente en VS Code con Continue (con Ollama; nuestro extra usa vLLM) |
| Documentos y agentes | [RAG en AI Workbench](https://build.nvidia.com/spark/rag-ai-workbench) · [Texto a grafo de conocimiento](https://build.nvidia.com/spark/txt2kg) · [Chatbot multiagente](https://build.nvidia.com/spark/multi-agent-chatbot) | RAG y agentes más elaborados |
| Varias estaciones | [Connect two Sparks](https://build.nvidia.com/spark/connect-two-sparks) · [NCCL](https://build.nvidia.com/spark/nccl) | La base de nuestro extra [Unir dos estaciones](two_stations/README.md) |
| Administración | [DGX Dashboard](https://build.nvidia.com/spark/dgx-dashboard) | Panel web para vigilar la estación (GPU, memoria, procesos) |

> Las guías son de NVIDIA para DGX Spark: alguna puede asumir el usuario o la configuración de fábrica de ese equipo. Adáptalas a tu usuario y a tu puerto.

### llm-d: desplegar y escalar modelos en producción

En el curso hemos servido modelos con **un servidor vLLM por estación**. Cuando un servicio crece (muchos usuarios, varios modelos, varias máquinas), aparecen preguntas nuevas: cómo **repartir las peticiones** entre servidores, cómo **reutilizar** el contexto ya procesado, cómo **escalar** según la demanda.

Un proyecto interesante para revisar en el futuro es **[llm-d](https://github.com/llm-d/llm-d)** ([llm-d.ai](https://www.llm-d.ai)): una plataforma de código abierto (Apache 2.0) para desplegar y escalar modelos sobre **Kubernetes** usando vLLM como motor. Entre otras cosas, propone:

- **Enrutado inteligente** de las peticiones: enviar cada una al servidor que mejor puede atenderla (por ejemplo, al que ya tiene en caché ese mismo contexto).
- **Inferencia distribuida**: separar las fases de lectura del prompt (*prefill*) y de generación (*decode*) en servidores distintos para aprovechar mejor el hardware.
- **Guías** de despliegue probadas para distintos aceleradores y escenarios.

De hecho, la configuración del [extra de Qwen4](qwen4/README.md) procede de un despliegue con llm-d en un GB10, adaptada aquí a un script independiente. Es un paso natural si el centro, o varios centros, quieren pasar de una estación a un servicio compartido y escalable.

---

¿Te queda alguna duda una vez terminado el curso? Escríbeme a [angel.gonzalez-villan@hp.com](mailto:angel.gonzalez-villan@hp.com).