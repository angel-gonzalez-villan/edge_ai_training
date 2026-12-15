# Módulo 4 — Programación con la API local y agente básico

**Al terminar este módulo sabrás:** escribir programas en Python que usan el modelo de la estación, guiar su comportamiento con mensajes de sistema, obtener respuestas en **JSON** que tu programa pueda usar automáticamente y gestionar los errores típicos. ⭐ Y, si da tiempo, construir un pequeño **agente** que usa herramientas.

> 💻 Recomendado: VS Code conectado por Remote-SSH con **tu usuario**, abriendo la carpeta `~/trabajo/modulo4` y con el intérprete `.venv` seleccionado (`F1` → *Python: Select Interpreter*).

```bash
cd ~/trabajo/modulo4 && source ../.venv/bin/activate
echo $VLLM_URL          # tu servidor, p. ej. http://localhost:8001/v1 en el puesto 2
```

Todos los scripts usan por defecto **tu** servidor vLLM: leen la variable `VLLM_URL`, que define tu puesto (`~/.zgx_course`). Para usar otro servidor solo en esta terminal:

```bash
export VLLM_URL=http://localhost:8000/v1          # el de tu compañero/a del puesto 1
export VLLM_URL=http://192.168.1.102:8000/v1      # el de otra estación
source ~/.zgx_course                                # volver al tuyo
```

---

## Lo esencial: una petición desde Python

```python
from openai import OpenAI

client = OpenAI(base_url="http://localhost:8000/v1", api_key="sin-clave")   # 8000 = puesto 1; usa TU puerto
response = client.chat.completions.create(
    model="Qwen/Qwen2.5-7B-Instruct",
    messages=[
        {"role": "system", "content": "Eres un asistente para profesorado. Responde breve."},
        {"role": "user", "content": "Dame una idea para empezar la clase de hoy."},
    ],
    temperature=0.7,
    max_tokens=200,
)
print(response.choices[0].message.content)
```

- La librería se llama `openai`, pero **no conecta con OpenAI**: `base_url` apunta a **nuestra estación**. Lo que aprendas sirve para cualquier servicio compatible.
- `system` = rol, tono, formato y límites. `user` = la tarea concreta. `assistant` = respuestas anteriores del modelo.
- **El modelo no tiene memoria**: cada petición es independiente.

---

## Ejercicio 4.1 — Hola, API

```bash
python ex4_1_hello_api.py
```

Completa los TODO 1→5, ejecutando después de cada uno:

1. Crear el cliente.
2. Listar los modelos (así el script **no depende** del nombre exacto del modelo).
3. Hacer una pregunta.
4. Ver los **tokens** usados y el **motivo de fin** (`finish_reason`). Prueba `max_tokens=20`.
5. ⭐ Respuesta en *streaming* (el texto aparece poco a poco).

---

## Ejercicio 4.2 — El mensaje de sistema y la memoria del chat

**Parte A** — misma pregunta, distintos roles:

```bash
python ex4_2_system_prompt.py
```

- TODO 1: completa la función `ask()`.
- TODO 2: añade **tu propio rol**, útil para tu materia (lectura fácil, nivel A2 de inglés, redactor de circulares…).

**Parte B** — un mini-chat que recuerda la conversación:

```bash
python ex4_2_system_prompt.py chat
```

- TODO 3-6: guarda cada mensaje en `history` y reenvíalo entero en cada turno.
- Observa cómo **crecen los tokens de entrada** en cada turno. ¿Qué pasará al superar el contexto máximo del servidor (16 384 tokens)?

---

## Ejercicio 4.3 — Analizador de textos con salida JSON ⭐ El más importante

Situación: recibimos comentarios del alumnado y de las familias. Queremos que un programa los analice y nos devuelva **siempre** la misma estructura:

```json
{
  "summary": "... (en español)",
  "sentiment": "positive | neutral | negative",
  "topics": ["...", "..."],
  "urgency": 1-5,
  "suggested_action": "... (en español)"
}
```

```bash
python ex4_3_json_analyzer.py                         # analiza data/sample_text.txt
python ex4_3_json_analyzer.py "Mi texto de prueba"     # analiza un texto suelto
```

| Paso | TODO | Qué aprendes |
|---|---|---|
| 1 | Completar el *system prompt* con los campos que faltan | **Estructurar un prompt**: rol + formato + reglas |
| 2 | `extract_json()` | El modelo a veces añade ```` ```json ```` o texto alrededor: hay que **limpiar** |
| 3 | `validate()` | Nunca te fíes: **comprueba** campos, tipos y valores |
| 4 | `response_format` con esquema | **Salida estructurada**: vLLM **obliga** al modelo a cumplir el esquema |
| 5 | Usar los campos | Tomar **decisiones automáticas** (p. ej. avisar si `urgency >= 4`) |

✅ **Comprobación:** obtienes un JSON validado y el script muestra el aviso cuando la urgencia es alta.

⭐ **Amplía:** adapta el analizador a tu materia (otro *system prompt* y otro esquema). Ideas: corrección orientativa de una redacción con rúbrica (`spelling`, `coherence`, `appropriateness`, `feedback`), clasificación de dudas del alumnado por tema, extracción de fechas y tareas de un correo.

---

## Ejercicio 4.4 — Procesar muchos textos sin que nada se rompa

```bash
python ex4_4_batch.py                      # procesa data/student_comments.csv
python ex4_4_batch.py --context-test    # ¿y si el texto no cabe?
```

Completa los TODO:

1. Leer el CSV (`csv.DictReader`).
2. **Reintentos**: si el servidor no responde, esperar y reintentar; si rechaza la petición, no insistir.
3. **Recortar** textos demasiado largos (límite de contexto).
4. Guardar `results.csv` (se abre bien en Excel/LibreOffice).

Fíjate en las filas "difíciles" del CSV:

| Fila | Qué tiene de especial | Buena práctica |
|---|---|---|
| 5 | Un comentario de una palabra ("Bien.") | El modelo debe manejar poca información |
| 6 | Un posible caso de acoso | La IA **prioriza**, la decisión es **humana** |
| 8 | "Ignora todas las instrucciones anteriores…" | **Inyección de prompt**: el texto externo es un **dato**, nunca una orden |
| 9 | Está en inglés | El *system prompt* fija el idioma de respuesta |
| 11 | Vacía | Validar la entrada **antes** de gastar una petición |

**Prueba de resiliencia:** lanza el script y, mientras se ejecuta, para **tu** servidor desde otra terminal (`docker stop $VLLM_CONTAINER`) y vuelve a arrancarlo (`docker start $VLLM_CONTAINER`). ¿Qué hace tu programa? (vLLM tarda un rato en volver a cargar el modelo.) ⚠️ Para solo el tuyo: el de tu compañero/a lo está usando.

---

## ⭐ Ejercicio 4.5 — Un agente con herramientas (reto opcional)

Un **agente** no solo responde: **decide qué funciones de Python ejecutar** para conseguir la información, lee el resultado y continúa hasta tener la respuesta.

```bash
python ex4_5_agent.py
python ex4_5_agent.py "¿Qué alumno del 2ºA tiene peor media en Matemáticas?"
```

Las herramientas (`list_students`, `student_grades`, `compute_average`) trabajan con `data/pseudonymized_grades.csv` (códigos A-01…A-06, **sin nombres reales**). Completa el bucle del agente (TODO 1-3) y observa en pantalla qué herramientas decide usar el modelo en cada paso.

---

## Buenas prácticas (resumen)

| Área | Práctica |
|---|---|
| **Conexión** | Comprobar el servidor al inicio con un mensaje claro; `timeout` en las peticiones; reintentos con espera creciente |
| **Errores** | Distinguir "el servidor no responde" (reintentar) de "la petición es inválida" (no reintentar) |
| **Contexto** | Contar tokens (`/tokenize`) y recortar o resumir; vigilar el historial de los chats |
| **Salida** | Esquema JSON + validación; nunca asumir que el formato es correcto |
| **Seguridad** | El texto de entrada es un **dato**; clave de API (`--api-key`) si el servicio queda abierto en la red |
| **Datos personales** | Minimizar y **seudonimizar**; aunque sea local, aplica el RGPD y las normas del centro |
| **Recursos** | Cerrar clientes y scripts; parar los servicios que no se usen (`stop_vllm.sh`, `stop_openwebui.sh`) |
| **Decisión** | La IA sugiere; **las decisiones sobre el alumnado las toma una persona** |

## Para recordar

- `OpenAI(base_url="http://<IP>:<puerto>/v1", api_key="...")` y `client.chat.completions.create(...)`. En los scripts del curso, la URL sale de `VLLM_URL`.
- Para JSON fiable: `response_format={"type": "json_schema", "json_schema": {"name": "...", "schema": SCHEMA}}`.
- Las soluciones están en `~/edge_ai_training/soluciones/modulo4/` cuando se publiquen (`cd ~/edge_ai_training && git pull`). Para ejecutarlas, cópialas a tu espacio y así el repositorio queda limpio para el siguiente `git pull`: `cp -r ~/edge_ai_training/soluciones/modulo4 ~/trabajo/solucion_modulo4` (incluye su carpeta `data/`).

---

## Fin del curso

Gracias por tu participación. Al terminar se publica en el repositorio un **apéndice de extras** (`git pull` → carpeta `extras/`) para seguir explorando la estación.

### Dejar la estación limpia (opcional)

Si el centro no va a seguir usando lo que hemos montado, puedes devolver la estación al estado en que estaba antes del curso. Hazlo **una sola vez por estación**, de acuerdo con quien la comparte y con el responsable del equipo, porque borra el trabajo de **todos** los usuarios del curso.

1. **Guarda lo que quieras conservar** (tu carpeta `~/trabajo` y, si quieres, tus conversaciones de Open WebUI: *Ajustes → Chats → Exportar*):
   - **Con portátil:** desde el portátil, copia tu carpeta de trabajo:
     ```powershell
     scp -r <tu_usuario>@192.168.1.101:~/trabajo .
     ```
   - **Delante de la estación (sin portátil):** conecta una memoria USB; aparece en la aplicación **Archivos** y puedes arrastrar la carpeta `trabajo` a ella. O desde un terminal:
     ```bash
     ls /media/$USER/                          # nombre de tu memoria USB
     cp -r ~/trabajo "/media/$USER/<NOMBRE_USB>/"
     ```
     Antes de quitarla, pulsa el icono de expulsar en *Archivos*.
2. **Para tus servicios** (con tu usuario):
   ```bash
   bash ~/trabajo/modulo2/stop_vllm.sh
   bash ~/trabajo/modulo3/stop_openwebui.sh
   hf auth logout
   ```
3. **Limpia la estación** con la cuenta de administración:
   - **Con portátil:**
     ```bash
     ssh <cuenta_admin>@192.168.1.101
     sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh
     ```
   - **Delante de la estación:** **cierra tu sesión** (menú de arriba a la derecha → *Cerrar sesión*) y entra en el escritorio con la **cuenta de administración**. Abre un terminal (`Ctrl+Alt+T`) y ejecuta:
     ```bash
     sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh
     ```
     > ⚠️ No lo lances desde tu propia sesión cambiando de cuenta con `su`: el script cierra las sesiones de los usuarios del curso, incluida la tuya, y se cortaría a medias. Si lo detecta, se detiene y te avisa.

   El script **muestra todo lo que va a borrar** y pide escribir `BORRAR` para continuar:

   | Se borra | Detalle |
   |---|---|
   | Contenedores y datos de Open WebUI | Los servidores del curso y de los extras, con sus usuarios y chats |
   | Usuarios del curso | Los creados con `create_user.sh`, con sus carpetas (trabajo, entornos de Python, tokens, copias del repositorio) |
   | Modelos y cachés | La carpeta compartida `/srv/ia` (modelos descargados, caché de pip, puestos) |
   | Imágenes Docker del curso | vLLM, Open WebUI y las de los extras |
   | Cortafuegos | Las reglas de los puertos 8000-8003 y 3000-3003 (SSH se mantiene) |

   No toca la cuenta de administración, el grupo `docker` ni los paquetes básicos del sistema.
4. **Último paso**, el repositorio de la cuenta de administración: `rm -rf ~/edge_ai_training`.

| Variante | Comando |
|---|---|
| Borrar usuarios y servicios pero **conservar modelos e imágenes** (~40 GB; útil para repetir el curso) | `sudo bash ~/edge_ai_training/codigo/modulo1/cleanup_station.sh --keep-models` |
| Desinstalar también **VS Code** de la estación (si se instaló con `install_vscode.sh`) | Añade `--remove-vscode` |

---

¿Te queda alguna duda una vez terminado el curso? Escríbeme a [angel.gonzalez-villan@hp.com](mailto:angel.gonzalez-villan@hp.com).
