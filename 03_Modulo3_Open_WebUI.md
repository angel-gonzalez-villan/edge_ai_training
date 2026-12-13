# Módulo 3 — Interfaz gráfica de chat local con Open WebUI

**Al terminar este módulo sabrás:** desplegar un chat web (tipo ChatGPT) conectado al modelo de la estación, dar acceso a otras personas de la red, ajustar los parámetros de generación y hacer preguntas sobre documentos propios (RAG).

> 👥 **Compartir la estación:** cada usuario lanza **su propio** Open WebUI en **su puerto web** (`echo $WEB_PORT` → 3000, 3001…), con **sus propios datos** (cuentas, chats, documentos) y conectado a **su** vLLM (`$VLLM_PORT`). Si compartís usuario (un portátil), tendréis uno para la pareja.

---

## Antes de empezar: ¿sigue vivo tu vLLM?

```bash
echo $SEAT $VLLM_PORT $WEB_PORT              # tu puesto y tus puertos
docker ps                                          # debe aparecer vllm-<tu_usuario>
curl -s localhost:$VLLM_PORT/v1/models | python3 -m json.tool
```

Si no aparece: `bash ~/edge_ai_training/soluciones/modulo2/start_vllm.sh` (3-5 min).
(Si en tu estación sois 3-4 y usas el vLLM de otra persona, ver la nota del Paso 1.)

---

## Cómo encaja todo

```
 Tu portátil (navegador)                          Estación ZGX Nano
 ┌──────────────┐  http://IP:<tu WEB_PORT>  ┌──────────────────────────────┐
 │  Navegador   │ ──────────────────────────▶ │ Contenedor open-webui-<tú>   │
 └──────────────┘                             │        │                     │
                                              │        │ ¿URL de vLLM?       │
                                              │        ▼                     │
                                              │ Contenedor vllm-<tú>         │
                                              │ (tu VLLM_PORT) + modelo    │
                                              └──────────────────────────────┘
   El compañero/a tiene lo mismo en sus puertos (p. ej. 3001 → 8001)
```

> 🧩 **Pista importante:** dentro de un contenedor, `localhost` es **el propio contenedor**. Para llegar a la estación desde dentro de un contenedor existe el nombre especial `host.docker.internal`.

---

## Práctica 3.1 — Lanzar tu Open WebUI

### Paso 1: completar y ejecutar el script

```bash
cd ~/trabajo/modulo3
nano ex3_1_start_openwebui.sh       # o ábrelo en VS Code
```

Completa los **3 huecos** `____` (lee los comentarios del script; para el hueco 3 consulta `echo $WEB_PORT`) y ejecútalo:

```bash
bash ex3_1_start_openwebui.sh
```

La primera vez tarda unos minutos: prepara su base de datos y carga el modelo para la búsqueda en documentos (*embeddings*). Ese modelo lo descarga `download_models.sh` una sola vez por estación y Open WebUI lo toma de la caché compartida; si aún no ha terminado, Open WebUI lo descarga al arrancar y tarda más. El script te va informando: **no lo relances mientras arranca**.

> Si usas el vLLM de otra persona (estaciones con 3-4 usuarios), lanza con su puerto: `VLLM_PORT=8000 bash ex3_1_start_openwebui.sh` (tu Open WebUI seguirá en **tu** `WEB_PORT`).

> ❌ Si el script dice que **el puerto ya está en uso**, es que has puesto el puerto de otra persona (o compartís puesto). Revisa el hueco 3.

### Paso 2: tu cuenta de administración

1. Abre en tu portátil `http://192.168.1.101:<tu WEB_PORT>` (p. ej. `:3000` en el puesto 1, `:3001` en el puesto 2).
2. Crea la cuenta. **La primera cuenta que se crea es la de administración** de **tu** Open WebUI.
3. Anota el correo y la contraseña (¡si se pierde, hay que borrarlo todo!).

### Paso 3: alta de usuarios

Para practicar la gestión de usuarios, **regístrate en el Open WebUI de tu compañero/a** y él/ella en el tuyo:

1. Abre `http://192.168.1.101:<WEB_PORT de tu compañero/a>` y regístrate.
2. Verás *"Activación de cuenta pendiente"*.
3. Su administrador/a (tu compañero/a) entra en **Panel de administración → Usuarios** y cambia tu rol de `pending` a `user`. Tú haces lo mismo con su cuenta en tu Open WebUI.

> Si compartís portátil y usuario: uno crea la cuenta de administración y el otro se registra desde el mismo navegador en una **ventana privada**.

### Paso 4: primera conversación

Selecciona el modelo **Qwen/Qwen2.5-7B-Instruct** arriba a la izquierda y saluda.

> ❓ **¿No aparece ningún modelo?** Revisa el hueco 1 del script. Diagnóstico:
> ```bash
> docker exec $WEB_CONTAINER curl -s http://localhost:$VLLM_PORT/v1/models
> docker exec $WEB_CONTAINER curl -s http://host.docker.internal:$VLLM_PORT/v1/models
> ```
> ¿Cuál de las dos funciona? ¿Por qué?
>
> ⚠️ Open WebUI **guarda la configuración de conexión la primera vez que arranca**. Si corriges el script y lo relanzas, puede que siga sin funcionar. Corrige la URL en **Panel de administración → Configuración → Conexiones** (la API de OpenAI), o borra tus datos y empieza de cero con `bash stop_openwebui.sh --delete`.

✅ **Comprobación:** chateas con el modelo **desde tu propio portátil** en tu Open WebUI, y tienes cuenta activa en el de tu compañero/a.

---

## Práctica 3.2 — Parámetros de generación

Abre [codigo/modulo3/ej3_2_registro_parametros.md](codigo/modulo3/ej3_2_registro_parametros.md) y sigue la tabla de experimentos.

- Los parámetros están en el panel **Controls**: icono de controles (deslizadores) junto al nombre del modelo, en la caja del mensaje → **Advanced Params** → **Add parameter** (＋) para añadir `Temperature`, `Top P` y `Max Tokens` (ver el detalle en el ejercicio).
- Cambia **un solo parámetro cada vez** y usa **un chat nuevo** en cada prueba.
- En el mismo panel está el **System Prompt** (instrucciones de sistema): pruébalo también.

---

## Práctica 3.3 — Preguntar a tus documentos: RAG

**RAG** (*Retrieval-Augmented Generation*): el sistema busca los fragmentos del documento más relacionados con tu pregunta y se los pasa al modelo junto a la pregunta. El modelo **no aprende** el documento: lo **lee** cada vez.

### Paso 1: consigue los documentos de ejemplo

Son dos documentos **ficticios** (así sabemos que el modelo no los conoce de antemano):

- `reglamento_IES_Valle_Verde.md` — normas de un instituto inventado
- `proyecto_huerto_Raices.md` — proyecto interdisciplinar inventado

Para subirlos a Open WebUI tienen que estar en tu portátil (en Markdown; Open WebUI acepta ese formato y también PDF, Word o texto). Descárgalos de una de estas formas:

- Desde la web del repositorio: `codigo/modulo3/documentos/` → abre cada fichero → botón *Download raw file*.
- Desde VS Code conectado a la estación: `~/trabajo/modulo3/documentos/` → clic derecho → *Download...*
- Con `scp`, desde PowerShell en el portátil:

```powershell
scp <tu_usuario>@192.168.1.101:~/trabajo/modulo3/documentos/* .
```

### Paso 2: pregunta SIN documentos

En un chat nuevo, haz las preguntas de [codigo/modulo3/ej3_3_preguntas_rag.md](codigo/modulo3/ej3_3_preguntas_rag.md) y anota los resultados en la columna "Sin doc".

### Paso 3: pregunta CON documentos

Elige una de las dos formas:

- **Rápida:** en el chat, pulsa `+` (o el clip) → sube el documento → pregunta.
- **Reutilizable (recomendada):** **Espacio de trabajo → Conocimiento → +** → crea la colección *"Documentos del centro"* → sube los dos ficheros. En un chat nuevo escribe `#`, elige la colección y pregunta.

Rellena la columna "Con doc".

### Paso 4: que no se invente nada

Abre el **System Prompt** del chat (panel de controles) y escribe:

> Responde únicamente con la información de los documentos proporcionados. Si la respuesta no aparece en ellos, responde exactamente: "No consta en los documentos".

Repite la pregunta 10 (la que no tiene respuesta en los documentos). ¿Mejora?

---

## ⭐ Práctica 3.4 — Crear un asistente personalizado

1. **Espacio de trabajo → Modelos → +** (crear modelo).
2. Nombre: por ejemplo *"Asistente de circulares"* o un asistente para tu materia.
3. Modelo base: `Qwen/Qwen2.5-7B-Instruct`.
4. *System prompt*: instrucciones de rol, tono y formato. Ejemplo:
   > Redactas circulares para las familias del IES Valle Verde. Tono cordial y claro, máximo 150 palabras, incluye la fecha y termina con la firma "La Dirección".
5. (Opcional) Asocia la colección de conocimiento *"Documentos del centro"*.
6. Guarda, selecciónalo en un chat nuevo y pruébalo.
7. **Compártelo**: dale visibilidad para los usuarios de tu Open WebUI y pide a tu compañero/a que lo pruebe con su cuenta.
8. **Visita otra estación**: abre `http://<IP_de_otra_estación>:<su puerto web>`, regístrate y pide que te activen.

---

## Para reflexionar (cierre del módulo)

- ¿Qué tres usos le darías mañana en tu centro?
- ¿Qué **no** harías nunca con esta herramienta? (datos personales, decisiones sin revisión humana…)
- ¿Qué documentos de tu centro podrían cargarse? ¿Quién los mantendría actualizados?
- En el centro, ¿tendría sentido **un único** Open WebUI para todo el claustro en lugar de uno por persona? ¿Qué ventajas tendría?

## Para recordar

- Tu Open WebUI: `http://<IP>:$WEB_PORT`. La **primera cuenta es la de administración**.
- Desde un contenedor, la estación es `host.docker.internal`, **no** `localhost`.
- Tus datos de Open WebUI viven en el volumen `open-webui-<tu_usuario>`: sobreviven a reinicios.
- Parar: `bash stop_openwebui.sh` · Borrar tus datos: `bash stop_openwebui.sh --delete` (solo los tuyos).
