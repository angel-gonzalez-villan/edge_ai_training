# Extra — Qwen4-35B-A3B en FP8

## Qué es

**Qwen4-35B-A3B** es un modelo de tipo **MoE** (*Mixture of Experts*): tiene **35.000 millones** de parámetros en total, pero en cada token solo usa unos **3.000 millones** (la "A3B" del nombre). Por eso cabe la potencia de un modelo grande y responde casi tan rápido como uno pequeño: es justo el caso que vimos en el ejercicio 2.0.

- Pesos en **FP8** (1 byte por parámetro), la precisión en la que la GPU Blackwell es más eficiente.
- Contexto de **128.000 tokens** (unas 200 páginas de texto).
- Separa el **razonamiento** de la respuesta final y sabe usar **herramientas** (como el agente del ejercicio 4.5).
- **Decodificación especulativa MTP**: el modelo propone varios tokens a la vez y los verifica, lo que aumenta los tokens/s.

## Antes de lanzarlo

> [!WARNING]
> Ocupa unos **96 GB** de los 128 GB de la estación (pesos ~56 GB, tablas auxiliares ~19 GB y caché del contexto 12 GB). Es para **una persona** o para **un servicio único del centro**, nunca junto a los servidores del curso. El script se niega a arrancar si hay otros servidores vLLM en marcha o si no hay ~100 GB de memoria disponible.

1. Parad los demás servidores de la estación (cada persona el suyo):
   ```bash
   bash ~/trabajo/modulo2/stop_vllm.sh
   free -h          # columna "available": debe haber unos 100 GB
   ```
2. La primera vez descarga **~40 GB de modelo** y una imagen Docker propia (`vllm/vllm-openai:qwen4`): conviene hacerlo con buena conexión y sin prisa.

## Lanzarlo

```bash
cd ~/edge_ai_training/extras/qwen4
bash start_qwen4.sh
```

El script usa tu puerto del curso (`echo $VLLM_PORT`) o el 8000 si no tienes puesto. El primer arranque puede pasar de 20 minutos (descarga y compilación); los siguientes, unos pocos minutos. Cuando termine verás `✅ Qwen4 listo en http://<IP>:<puerto>/v1`.

| Para… | Comando |
|---|---|
| Ver el registro | `docker logs -f qwen4-$USER` |
| Pararlo y liberar la memoria | `bash start_qwen4.sh --stop` |
| Usar otro puerto | `PORT=8005 bash start_qwen4.sh` |
| Menos contexto y memoria | `MAX_CONTEXT=32768 KV_CACHE=6G bash start_qwen4.sh` |
| Exigir clave de acceso | `API_KEY=MiClave bash start_qwen4.sh` |
| Sin Internet (modelo ya descargado) | `HF_HUB_OFFLINE=1 bash start_qwen4.sh` |

## Usarlo

El servidor responde con dos nombres de modelo, `chat` y `qwen-coder`; da igual cuál uses.

- **Desde la terminal:**
  ```bash
  curl -s localhost:$VLLM_PORT/v1/chat/completions -H "Content-Type: application/json" \
       -d '{"model":"chat","messages":[{"role":"user","content":"Explica qué es un modelo MoE en dos frases"}]}' | python3 -m json.tool
  ```
  En la respuesta, el razonamiento aparece aparte (`reasoning_content`) y la respuesta final en `content`.
- **En Open WebUI:** si usa el mismo puerto que tu servidor del curso, no hay que cambiar nada: elige el modelo `chat` en el selector. Si lo lanzaste en otro puerto, cámbialo en *Panel de administración → Configuración → Conexiones*.
- **Desde Python:** los scripts del módulo 4 funcionan tal cual (toman el modelo de `models.list()`). Prueba el analizador 4.3 o el agente 4.5 y compara con Qwen2.5-7B.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| *"Hay otros servidores vLLM en la estación"* | Pararlos (`stop_vllm.sh`, cada persona el suyo) y relanzar |
| *"Solo hay N GB de memoria disponible"* | `free -h` y `htop`: cerrar procesos de Python; si es caché de disco, `sudo sh -c 'sync; echo 3 > /proc/sys/vm/drop_caches'` |
| La estación deja de responder | Memoria agotada: no subas `--max-num-seqs` ni `--max-num-batched-tokens`. Si no responde por SSH, reinicia el equipo |
| *"unrecognized arguments"* o *"unknown model architecture"* en el registro | La imagen no corresponde a esta versión del modelo: usa `vllm/vllm-openai:qwen4` (o la que indique la ficha del modelo en Hugging Face) con `DOCKER_IMAGE=...` |

---

[← Volver al índice de extras](../README.md)
