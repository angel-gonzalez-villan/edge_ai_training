"""
EXTRA — Servidor MCP con las calificaciones SEUDONIMIZADAS del módulo 4.

Son las mismas herramientas del agente del ejercicio 4.5, pero publicadas con el
protocolo MCP: cualquier aplicación compatible (Open WebUI, Continue, mcp_agent.py...)
puede descubrirlas y usarlas sin copiar el código.

Uso (con el entorno virtual del curso activo y `pip install mcp`):
    python grades_server.py            # modo stdio: lo arranca mcp_agent.py por su cuenta
    python grades_server.py --http     # modo red (Streamable HTTP) para Open WebUI:
                                       # http://<estación>:<MCP_PORT>/mcp  (MCP_PORT = tu puerto + 400)
"""
import csv
import os
import sys
from pathlib import Path

from mcp.server import MCPServer

# En el repositorio del curso: extras/mcp/ -> codigo/modulo4/data/
DEFAULT_CSV = Path(__file__).resolve().parents[2] / "codigo" / "modulo4" / "data" / "pseudonymized_grades.csv"
GRADES_PATH = Path(os.environ.get("GRADES_CSV", DEFAULT_CSV))
with open(GRADES_PATH, encoding="utf-8", newline="") as f:
    GRADES = list(csv.DictReader(f))

mcp = MCPServer(
    "Calificaciones del curso",
    instructions="Calificaciones seudonimizadas (códigos A-01...). No hay nombres reales.",
)


# El tipo de cada parámetro y el texto de ayuda (docstring) SON la descripción que recibe el
# modelo: MCP genera el esquema JSON a partir de ellos (en el 4.5 lo escribíamos a mano).
@mcp.tool()
def list_students(group: str | None = None) -> list[dict]:
    """Devuelve los códigos del alumnado y su grupo. Se puede filtrar por grupo (p. ej. '2ºA')."""
    codes = {(g["code"], g["group"]) for g in GRADES if group is None or g["group"] == group}
    return [{"code": c, "group": grp} for c, grp in sorted(codes)]


@mcp.tool()
def student_grades(code: str, subject: str | None = None) -> list[dict]:
    """Devuelve las notas de un alumno/a (asignatura, trimestre, nota) a partir de su código, p. ej. 'A-03'.
    Se puede filtrar por asignatura (p. ej. 'Matemáticas')."""
    return [
        {"subject": g["subject"], "term": int(g["term"]), "grade": float(g["grade"])}
        for g in GRADES
        if g["code"] == code and (subject is None or g["subject"].lower() == subject.lower())
    ]


@mcp.tool()
def compute_average(numbers: list[float]) -> float | None:
    """Calcula la media aritmética de una lista de números. Úsala siempre para hacer medias."""
    if not numbers:
        return None
    return round(sum(numbers) / len(numbers), 2)


if __name__ == "__main__":
    if "--http" in sys.argv:
        port = int(os.environ.get("MCP_PORT", int(os.environ.get("VLLM_PORT", 8000)) + 400))
        print(f"Servidor MCP en http://0.0.0.0:{port}/mcp  (Ctrl+C para parar)", file=sys.stderr)
        mcp.run("streamable-http", host="0.0.0.0", port=port)
    else:
        mcp.run()