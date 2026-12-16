# Extra — Agentes con MCP: herramientas para cualquier aplicación

## Qué es

En el ejercicio 4.5 el agente tenía sus herramientas **escritas dentro del programa**. Si otra aplicación quería usarlas (Open WebUI, el asistente de VS Code…), habría que copiarlas. **MCP** (*Model Context Protocol*) es un estándar abierto para **publicar herramientas una vez** y que cualquier aplicación compatible las descubra y las use.

```mermaid
flowchart LR
    subgraph Apps["Aplicaciones (clientes MCP)"]
        W[💬 Open WebUI]
        P[🐍 mcp_agent.py]
        C[🧑‍💻 Continue]
    end
    subgraph Servers["Servidores MCP"]
        G[📊 Calificaciones<br/>grades_server.py]
        T[🕐 Hora<br/>mcp-server-time]
    end
    W --> G & T
    P --> G
    C -.-> G
    Apps --> L[⚡ vLLM: decide qué herramienta usar]
```

El modelo sigue sin ejecutar nada: **decide** qué herramienta usar y con qué datos, y la aplicación la ejecuta en el servidor MCP. Cada servidor define qué se puede hacer: es la forma de dar acceso a datos o acciones **de forma controlada**.

| Fichero | Qué es |
|---|---|
| `grades_server.py` | Servidor MCP con las herramientas del 4.5 (`list_students`, `student_grades`, `compute_average`) sobre los datos seudonimizados del módulo 4. Fíjate en lo corto que es: el esquema de cada herramienta sale de sus tipos y de su texto de ayuda |
| `mcp_agent.py` | El agente del 4.5, pero **descubre** las herramientas en el servidor MCP en lugar de tenerlas escritas |
| `start_mcp_services.sh` | Lanza los servidores en red para usarlos desde Open WebUI |

## Requisitos

- Tu servidor vLLM del curso en marcha (`start_vllm.sh` ya activa las herramientas).
- La librería `mcp` en el entorno virtual del curso:
  ```bash
  source ~/trabajo/.venv/bin/activate
  pip install "mcp>=2.3"
  ```

## 1. Desde Python

```bash
cd ~/edge_ai_training/extras/mcp
python mcp_agent.py
python mcp_agent.py "¿Qué alumno de 2ºB tiene la media más alta en Inglés?"
```

Verás qué herramientas descubre y cada paso del agente, igual que en el 4.5. Compara los dos ficheros: el bucle es el mismo; lo que cambia es **de dónde salen las herramientas**.

## 2. En Open WebUI

```bash
bash start_mcp_services.sh
```

Lanza dos servidores y muestra cómo añadirlos:

| Servidor | Cómo se conecta | Por qué |
|---|---|---|
| **Calificaciones** (`grades_server.py`) | **MCP** nativo (*Streamable HTTP*), URL `http://host.docker.internal:<tu puerto + 400>/mcp` | Open WebUI habla MCP directamente con servidores en red |
| **Hora** (`mcp-server-time`) | **OpenAPI** a través de **mcpo**, URL `http://host.docker.internal:<tu puerto + 500>` | Muchos servidores MCP solo funcionan como programa local (*stdio*); `mcpo` los "traduce" a una API web |

En Open WebUI: *Panel de administración → Configuración → Integraciones → Herramientas → **+***, añade cada uno con los datos que muestra el script y pulsa *Verificar conexión* y *Guardar*. Después, en un chat: **+ → Herramientas** → actívalos y prueba:

- *"¿Qué notas tiene A-03 en Matemáticas y cuál es su media?"*
- *"¿Qué hora es ahora en Madrid y en Ciudad de México?"*

> [!IMPORTANT]
> Solo la cuenta de administración de cada Open WebUI puede añadir servidores de herramientas. Antes de conectar un servidor MCP de terceros, revisa qué puede hacer: el modelo podrá usarlo en nombre de quien chatea.

## Para seguir

- Hay cientos de servidores MCP publicados (archivos, calendarios, bases de datos, búsqueda web…): [github.com/modelcontextprotocol/servers](https://github.com/modelcontextprotocol/servers).
- Para crear los tuyos: [documentación del SDK de Python](https://py.sdk.modelcontextprotocol.io/). Idea: un servidor que consulte el calendario de exámenes o el inventario del laboratorio del centro.

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| `ModuleNotFoundError: No module named 'mcp'` | `source ~/trabajo/.venv/bin/activate && pip install "mcp>=2.3"` |
| El agente responde sin usar herramientas | El servidor vLLM debe tener herramientas activadas (`start_vllm.sh` lo hace; con `TOOL_PARSER=` vacío no) |
| Open WebUI no verifica la conexión | ¿Está en marcha? `bash start_mcp_services.sh` muestra el estado. La URL debe usar `host.docker.internal`, no `localhost` (la trampa del módulo 3) |
| El servidor de calificaciones se ha parado | `cat ~/mcp-grades.log` y relanza el script |
| Pararlo todo | `bash start_mcp_services.sh --stop` |

---

[← Volver al índice de extras](../README.md)