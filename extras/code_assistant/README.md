# Extra — Asistente de programación local en VS Code

## Qué es

Un asistente como los comerciales (chat sobre tu código, edición guiada y **autocompletado** mientras escribes), pero con modelos que se ejecutan en la estación: el código no sale del centro. Usaremos la extensión **[Continue](https://docs.continue.dev/)** de VS Code y dos modelos de código de Qwen (Apache 2.0):

| Para | Modelo | Por qué |
|---|---|---|
| Chat y edición | `Qwen2.5-Coder-7B-Instruct` | Sigue instrucciones y explica código |
| Autocompletado | `Qwen2.5-Coder-1.5B` (**base**) | Pequeño y rápido, entrenado para "rellenar el hueco" entre el código anterior y el posterior al cursor (*fill-in-the-middle*). Los modelos de chat lo hacen mal |

Útil para el profesorado de informática y tecnología, y para seguir mejorando los scripts del módulo 4.

## Lanzarlo

El chat se sirve en tu puerto del curso y el autocompletado en tu puerto + 100 (8100, 8101…). Para tu servidor del curso y lanza:

```bash
bash ~/trabajo/modulo2/stop_vllm.sh
cd ~/edge_ai_training/extras/code_assistant
bash start_coder.sh                 # la primera vez descarga ~18 GB
```

Al terminar, el script genera **`~/continue_config.yaml`** con la IP de la estación y los puertos, y lo muestra en pantalla.

| Para… | Comando |
|---|---|
| Solo autocompletado (el chat, con el servidor que ya tengas: el del curso o [Qwen4](../qwen4/README.md), que se sirve como `qwen-coder`) | `AUTOCOMPLETE_ONLY=1 bash start_coder.sh` |
| Otro modelo de chat | `CHAT_MODEL=Qwen/Qwen2.5-Coder-14B-Instruct bash start_coder.sh` |
| Pararlo | `bash start_coder.sh --stop` |

> [!IMPORTANT]
> Si el cortafuegos de la estación está activo, el puerto de autocompletado no está abierto por defecto. Desde la cuenta de administración: `sudo ufw allow 8100:8103/tcp`.

## Configurar Continue

1. En VS Code: extensiones (`Ctrl+Shift+X`) → busca **Continue** → *Install*.
2. Abre el panel de Continue (icono en la barra lateral) → **engranaje** → abre `config.yaml`.
3. Sustituye su contenido por el de `~/continue_config.yaml` (en la estación: `cat ~/continue_config.yaml`) y guarda. Continue recarga la configuración al guardar.

El fichero usa la **IP de la estación**, así que funciona tanto si VS Code está en tu portátil (con Remote-SSH o sin él) como si trabajas delante de la estación.

## Usarlo

| Acción | Cómo |
|---|---|
| Preguntar sobre el código | Selecciona código → `Ctrl+L` → pregunta en el panel ("¿Qué hace esta función?", "Añade comentarios en español") |
| Editar con instrucciones | Selecciona código → `Ctrl+I` → describe el cambio → acepta o rechaza |
| Autocompletar | Escribe con normalidad: la sugerencia aparece en gris → `Tab` para aceptarla |

Prueba con `ex4_3_json_analyzer.py`: pide que añada un campo nuevo al esquema JSON o que explique el bucle de reintentos.

> [!NOTE]
> Revisa siempre el código propuesto antes de aceptarlo: el asistente se equivoca con la misma seguridad con la que acierta.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| Continue no responde o da error de conexión | Desde el portátil, abre `http://<IP>:<puerto>/v1/models` en el navegador. Si no carga, revisa el cortafuegos (arriba) |
| El autocompletado no sugiere nada | Comprueba el servidor: `curl localhost:8100/v1/models` (tu puerto + 100) y que su modelo tiene el rol `autocomplete` en `config.yaml` |
| *"model ... does not exist"* | El nombre en `model:` debe ser exactamente el que devuelve `/v1/models` |
| Un servidor se detiene al arrancar | El script lista los errores y guarda el registro en `~/coder-<usuario>.log` o `~/autocomplete-<usuario>.log` |

---

[← Volver al índice de extras](../README.md)