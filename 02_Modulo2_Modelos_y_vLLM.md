# Módulo 2 — Modelos abiertos de Hugging Face y servidores de inferencia

**Al terminar este módulo sabrás:** elegir un modelo abierto entendiendo su licencia y su tamaño, ejecutarlo con Python, desplegarlo como **servicio de red** con vLLM, consultarlo con peticiones REST y medir cuántas personas puede atender a la vez.

> 👥 **Compartir la estación:** cada usuario lanza **su propio** servidor vLLM en **su puerto** (`echo $VLLM_PORT`) y con **su contenedor** (`echo $VLLM_CONTAINER`). Los scripts ya lo hacen solos según tu puesto.
> Para no agotar la memoria compartida hay un **máximo de 2 servidores vLLM por estación**. Si sois más, compartid el de un compañero/a (ver Práctica 2.2).

Antes de empezar, en cada terminal nueva:

```bash
cd ~/trabajo && source .venv/bin/activate
```

Y comprueba que los modelos han terminado de descargarse (los lanzamos en el módulo 1):

```bash
bash ~/edge_ai_training/codigo/modulo1/download_models.sh --status
```

Si el de 7B aún está bajando, no pasa nada: la Práctica 2.1 usa el de 1,5B, que es el primero de la lista.

---

## Ejercicio 2.0 — ¿Qué modelo cabe y a qué velocidad? (en papel)

Usa las dos reglas de bolsillo:

> **Memoria de los pesos ≈ parámetros × bytes por parámetro** (BF16 = 2 · FP8 = 1 · FP4 = 0,5)
> **Velocidad máxima para 1 usuario ≈ 273 GB/s ÷ GB que se leen por token**

| Modelo | Parámetros | Memoria BF16 | Memoria FP4 | ¿Cabe en 128 GB en BF16? | tokens/s máx. (BF16) |
|---|---|---|---|---|---|
| Qwen2.5-1.5B | 1,5 B | | | | |
| Qwen2.5-7B | 7,6 B | | | | |
| Mistral Small 24B | 24 B | | | | |
| Llama 3.3 70B | 70 B | | | | |

Preguntas extra:

- Los modelos **MoE** (*Mixture of Experts*) solo usan una parte de sus parámetros en cada token. ¿Por qué podrían ser muy interesantes en esta máquina?
- Si **dos personas** lanzan cada una un Qwen2.5-7B en la misma estación, ¿cuánta memoria ocupan solo los pesos? ¿Y si fueran cuatro?

---

## Paso previo — Iniciar sesión en Hugging Face

```bash
hf auth login        # pega TU token hf_... (no se ve al pegar) y Enter
                     # "Add token as git credential?" -> n
hf auth whoami       # muestra tu usuario de Hugging Face
```

> Tu token se guarda **en tu usuario** (no lo ve tu compañero/a). Los modelos, en cambio, se guardan en una **caché compartida** de la estación (`/srv/ia/hf-cache`): lo que uno descarga, lo aprovechan todos. Al terminar el curso: `hf auth logout`.

---

## Práctica 2.1 — Tu primer modelo con `transformers`

```bash
cd ~/trabajo/modulo2
python ex2_1_transformers.py
```

El script carga **Qwen2.5-1.5B-Instruct** (licencia Apache 2.0) en la GPU y genera una respuesta. Ábrelo y completa los TODO:

| TODO | Qué haces | Qué observar |
|---|---|---|
| 1 | Ver cómo se trocea una frase en **tokens** | ¿Cuántos tokens? ¿Y en inglés? |
| 2 | Escribir tu propia pregunta | Prueba algo de tu materia |
| 3 | Calcular la velocidad (**tokens/s**) | Compárala con la regla de bolsillo |
| 4 ⭐ | Generar con `temperature` 0,2 y 1,2 | ¿Qué cambia? |

Puedes cambiar de modelo sin tocar el código:

```bash
MODEL=Qwen/Qwen2.5-3B-Instruct python ex2_1_transformers.py
```

> 🧠 Cuando el script termina, la memoria se libera. **No dejes scripts colgados**: ocupan memoria que necesitarán los servidores vLLM (el tuyo y el de tu compañero/a).

✅ **Comprobación:** el modelo responde y sabes cuántos tokens/s genera.

---

## Práctica 2.2 — "El servidor que no arranca"

Ahora vamos a desplegar un modelo más grande (**Qwen2.5-7B-Instruct**) como **servicio** con vLLM dentro de un contenedor Docker. Cada usuario lanza el suyo.

### Referencia rápida de Docker

| Comando / opción | Significado |
|---|---|
| `docker run ... imagen comando` | Crear y arrancar un contenedor |
| `-d` / `--name vllm-ana` | En segundo plano / con este nombre (**único** en la estación) |
| `--gpus all` | Dar acceso a la GPU |
| `-p 8001:8000` | Publicar el puerto: `puerto_estación:puerto_contenedor` (el de la izquierda es **el de tu puesto**) |
| `-v carpeta_estación:carpeta_contenedor` | Compartir una carpeta (p. ej. los modelos descargados) |
| `docker ps` | Contenedores en marcha **de todos los usuarios** (mira NAMES y PORTS) |
| `docker logs $VLLM_CONTAINER 2>&1 \| less` | Registro **completo** de **tu** servidor (`/Error` + Enter para buscar, `n` siguiente, `q` salir) |
| `docker logs --tail 150 $VLLM_CONTAINER` | Últimas 150 líneas |
| `docker logs -f $VLLM_CONTAINER` | Registro en directo (`Ctrl+C` para dejar de mirar; el contenedor sigue) |
| `docker rm -f $VLLM_CONTAINER` | Parar y eliminar **tu** contenedor |

> ⚠️ Docker es **común a toda la estación**: `docker ps` muestra también los contenedores de tu compañero/a y **podrías pararlos**. Usa siempre `$VLLM_CONTAINER` / `$WEB_CONTAINER` (los tuyos).

### La misión

El script `ex2_2_start_vllm_broken.sh` tiene **4 errores**. Ejecútalo; lee los mensajes, encuentra un error, corrígelo (con `nano` o VS Code) y vuelve a ejecutar. Así hasta ver **✅ Servidor listo**.

```bash
cd ~/trabajo/modulo2
bash ex2_2_start_vllm_broken.sh
# Si falla, el script muestra los errores encontrados y guarda el registro completo en ~/vllm-<tu_usuario>.log
less ~/$VLLM_CONTAINER.log                  # leerlo entero (/Error para buscar, q para salir)
```

Apunta cada error que encuentres: **síntoma → causa → solución**. Así será más fácil resolverlo si vuelve a aparecer.

> 🔎 **Cómo leer un registro de errores de vLLM:** el **final** del registro suele ser un mensaje genérico (*"Engine core initialization failed. See root cause above"*: "mira la causa más arriba") precedido de muchas líneas de `Traceback` y `File "..."`, que son secundarias. La **causa** está **antes**: busca el **primer** error con tipo (`ValueError`, `RuntimeError`, `OSError`…) y lee la frase completa; en inglés suele decir exactamente qué pasa. El script ya te lista esos errores en orden cuando falla.

> 💡 Cuando se publique la solución, tendrás la versión correcta en `~/edge_ai_training/soluciones/modulo2/start_vllm.sh`. A partir de ahí es la que usaremos para lanzar vLLM (usa automáticamente tu puerto y tu contenedor):
> ```bash
> bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
> ```

✅ **Comprobación:** `docker ps` muestra **tu** contenedor (`vllm-<tu_usuario>`) con `0.0.0.0:<tu_puerto>->8000/tcp` y el script termina con ✅.

> 🧮 **Si sois 3 o 4 en la estación:** el script no deja lanzar un tercer servidor (memoria). Usa el de un compañero/a: `export VLLM_URL=http://localhost:8000/v1` (su puerto) y sigue con los ejercicios.

---

## Práctica 2.3 — Hablar con el servidor por la red: API REST

### Desde la estación

```bash
bash test_api.sh                 # TU servidor
bash test_api.sh localhost 8001  # el de tu compañero/a (si su puesto es el 2)
```

Recorre las rutas principales del servidor: `/health`, `/v1/models`, `/v1/chat/completions`, `/tokenize`, `/metrics` y una respuesta en *streaming*. Lee cada bloque: es exactamente lo que hacen por dentro los chats y las aplicaciones.

### Desde tu portátil

1. **Navegador:** abre `http://192.168.1.101:8000/v1/models` cambiando la IP y **el puerto por el tuyo** (`8000` puesto 1, `8001` puesto 2…). Si ves un texto JSON con el nombre del modelo, **la estación está sirviendo IA en la red**.
2. **PowerShell:** descarga `test_api.ps1` al portátil, desde la web del repositorio (`codigo/modulo2/test_api.ps1` → botón *Download raw file*) o desde VS Code conectado a la estación (clic derecho sobre `~/trabajo/modulo2/test_api.ps1` → *Download...*). Después, en la carpeta donde lo hayas guardado:
   ```powershell
   cd $HOME\Downloads
   powershell -ExecutionPolicy Bypass -File .\test_api.ps1 -Station 192.168.1.101 -Port 8000
   ```

> ⚠️ **En Windows PowerShell, `curl` no es el curl de Linux** (es un alias de `Invoke-WebRequest`) y las comillas del JSON dan problemas. Usa `Invoke-RestMethod` (como hace `test_api.ps1`) o `curl.exe` con el JSON en un fichero:
> ```powershell
> curl.exe -s http://192.168.1.101:8000/v1/chat/completions -H "Content-Type: application/json" -d "@request.json"
> ```

### Reto

Consulta el servidor **de otra estación** (pide su IP y su puerto a otro grupo):

```bash
bash test_api.sh 192.168.1.102 8000
```

---

## Práctica 2.4 — ¿A cuántas personas puede atender?

```bash
python ex2_4_concurrency.py          # 8 peticiones a TU servidor
```

Completa los TODO de `sequential()` y `parallel()` y compara:

| Modo | Tokens totales | Tiempo total | tokens/s totales |
|---|---|---|---|
| Secuencial (8) | | | |
| Paralelo (8) | | | |
| Paralelo (16) | | | |

Mientras se ejecuta, en otra terminal puedes ver las peticiones en curso y en cola de tu servidor:

```bash
watch -n 1 "curl -s localhost:$VLLM_PORT/metrics | grep -E '^vllm:num_requests_(running|waiting)'"
```

**Para reflexionar:** ¿qué significa el resultado para un aula de 25 alumnos usando el chat a la vez? Si tu compañero/a lanza su prueba a la vez que tú, ¿se nota? (la GPU y la memoria son las mismas).

---

## ⭐ Práctica 2.5 — Cambiar de modelo y cuantizar (opcional)

Prueba otras configuraciones en **tu** servidor (cada cambio tarda 3-5 minutos en recargar) y mide con `ex2_4_concurrency.py`:

```bash
# Referencia: 7B en BF16
bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
# 7B cuantizado a FP8 al vuelo
QUANTIZATION=fp8 bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
# Modelo más pequeño
MODEL=Qwen/Qwen2.5-3B-Instruct bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
# Modelo con licencia restringida (gated): usa tu token automáticamente
TOOL_PARSER= MODEL=google/gemma-3-1b-it bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh
```

> Con `QUANTIZATION`, el script arranca vLLM **sin compilar** el modelo (`--enforce-eager`): en esta versión, la compilación con cuantización al vuelo falla por un error conocido de PyTorch. Sin compilar se genera algo más despacio, así que para comparar velocidades **en igualdad de condiciones** lanza también la referencia sin compilar: `ENFORCE_EAGER=1 bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh`.

Haz a todos los modelos **la misma pregunta difícil** (p. ej. un problema de lógica) y compara **velocidad vs. calidad**. Comparar resultados con tu compañero/a ayuda mucho.

> ⚠️ **Al terminar**, tu servidor debe volver a servir `Qwen/Qwen2.5-7B-Instruct` (en BF16 o FP8): lo necesitan los módulos 3 y 4.

---

## Para recordar

- La ficha de cada modelo en Hugging Face indica **licencia**, **tamaño** y **contexto máximo** (`config.json`).
- `transformers`: ideal para **experimentar** en Python. **vLLM**: para **servir** a muchas personas por la red.
- Tu servidor (puerto `$VLLM_PORT`, contenedor `$VLLM_CONTAINER`):
  ```bash
  bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh     # lanzar
  bash ~/trabajo/modulo2/stop_vllm.sh                  # parar
  less ~/$VLLM_CONTAINER.log                           # registro completo tras un fallo
  ```
- La API es **compatible con OpenAI**: `http://<IP>:<tu_puerto>/v1`.
