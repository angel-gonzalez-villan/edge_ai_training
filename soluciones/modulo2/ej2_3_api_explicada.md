# Práctica 2.3 — La API REST, explicada (solución)

`test_api.sh` hace siete peticiones a tu servidor. Aquí tienes qué significa cada respuesta y el comando `curl` "limpio", para usarlo fuera del script (sustituye `8000` por tu puerto: `echo $VLLM_PORT`).

## 1. `GET /health` — ¿está vivo?

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8000/health
```

Devuelve **200** (sin texto) cuando el modelo está cargado y listo. Mientras arranca, la conexión falla. Es lo que usan los scripts del curso para saber cuándo esperar.

## 2. `GET /v1/models` — ¿qué modelo sirve?

```bash
curl -s http://localhost:8000/v1/models | python3 -m json.tool
```

```json
{ "object": "list",
  "data": [ { "id": "Qwen/Qwen2.5-7B-Instruct", "object": "model", "max_model_len": 16384, ... } ] }
```

- `id` es el nombre exacto que hay que poner en el campo `"model"` de las peticiones.
- `max_model_len` es el contexto máximo con el que lanzamos el servidor (`--max-model-len`).

## 3. `POST /v1/chat/completions` — una conversación

```bash
curl -s http://localhost:8000/v1/chat/completions -H "Content-Type: application/json" -d '{
  "model": "Qwen/Qwen2.5-7B-Instruct",
  "messages": [
    {"role": "system", "content": "Eres un profesor de matemáticas. Responde en una sola frase."},
    {"role": "user", "content": "¿Cuánto es 12 x 17 y cómo lo calculo de cabeza?"}],
  "max_tokens": 120, "temperature": 0.2 }' | python3 -m json.tool
```

Las partes importantes de la respuesta:

| Campo | Qué es |
|---|---|
| `choices[0].message.content` | **El texto de la respuesta** |
| `choices[0].finish_reason` | `stop` = terminó por sí solo · `length` = se cortó al llegar a `max_tokens` |
| `usage.prompt_tokens` | Tokens de entrada (mensaje de sistema + pregunta + marcas de la plantilla de chat) |
| `usage.completion_tokens` | Tokens generados |

Es **la misma petición** que hacen Open WebUI (módulo 3) y la librería `openai` de Python (módulo 4): cambia quién la escribe, no el formato.

## 4. Solo el texto

El script extrae `choices[0].message.content` con Python. Es lo que haremos en el módulo 4 con `response.choices[0].message.content`.

## 5. `POST /tokenize` — cuántos tokens ocupa un texto

```bash
curl -s http://localhost:8000/tokenize -H "Content-Type: application/json" \
     -d '{"model": "Qwen/Qwen2.5-7B-Instruct", "prompt": "La inteligencia artificial local protege los datos del alumnado."}'
```

Devuelve los `tokens` (números) y su número (`count`): unos 12-15 para esa frase. Es una ruta **propia de vLLM** (no existe en la API de OpenAI); en el ejercicio 4.4 la usamos para recortar textos que no caben en el contexto.

## 6. `GET /metrics` — cómo va el servidor

```bash
curl -s http://localhost:8000/metrics | grep -E '^vllm:num_requests_(running|waiting)'
```

| Métrica | Qué indica |
|---|---|
| `vllm:num_requests_running` | Peticiones que se están generando **ahora** |
| `vllm:num_requests_waiting` | Peticiones **en cola** (si sube y no baja, el servidor no da abasto) |
| `vllm:prompt_tokens_total` · `vllm:generation_tokens_total` | Tokens leídos y generados desde que arrancó |

Las veremos moverse en la práctica 2.4 (concurrencia).

## 7. *Streaming* — la respuesta token a token

Con `"stream": true` la respuesta llega en trozos (`data: {...}`), cada uno con uno o pocos tokens en `choices[0].delta.content`, y termina con `data: [DONE]`. Es lo que hace que en un chat el texto "se vaya escribiendo": el usuario empieza a leer sin esperar a la respuesta completa.

## Desde el portátil

- **Navegador** → `http://<IP>:<tu puerto>/v1/models`: si ves el JSON, la estación sirve IA **en la red del centro**.
- **PowerShell** → `test_api.ps1` hace lo mismo con `Invoke-RestMethod`. Recuerda: en Windows PowerShell `curl` **no** es curl (es `Invoke-WebRequest`); usa `curl.exe` con el JSON en un fichero (`-d "@request.json"`).

## Reto: el servidor de otra estación

```bash
bash test_api.sh 192.168.1.102 8000
```

Funciona igual que con el tuyo: cualquier equipo de la red puede usar el modelo si conoce la IP y el puerto. Por eso, si el servicio se queda abierto en el centro, conviene **exigir una clave** (`API_KEY=... bash start_vllm.sh`; las peticiones llevan entonces la cabecera `Authorization: Bearer <clave>`).

| Si falla… | Causa probable |
|---|---|
| `Connection refused` | El servidor no está en marcha en ese puerto (¿IP o puerto equivocados?) |
| Se queda esperando y da *timeout* | La red o el cortafuegos bloquean el puerto |
| `401 Unauthorized` | Ese servidor se lanzó con clave: hay que enviarla (`API_KEY=... bash test_api.sh ...`) |
| `404` con *"model does not exist"* | El nombre en `"model"` no coincide con el de `/v1/models` |