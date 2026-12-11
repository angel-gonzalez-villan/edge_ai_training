"""
Ejercicio 4.5 (RETO OPCIONAL) - Un agente básico con herramientas  (VERSIÓN INICIAL)

¿Qué es un "agente"? Un programa en el que el modelo no solo responde, sino que
DECIDE qué herramientas (funciones de Python) hay que ejecutar para responder,
lee el resultado y continúa hasta tener la respuesta final.

    Pregunta -> Modelo: "necesito student_grades('A-03')" -> Python ejecuta la función
             -> Modelo recibe el resultado -> "necesito compute_average([...])" -> ...
             -> Modelo: respuesta final

Requisito: vLLM lanzado con  --enable-auto-tool-choice --tool-call-parser hermes
(el script start_vllm.sh ya lo incluye para los modelos Qwen).

Datos: data/pseudonymized_grades.csv  (códigos A-01..A-06, sin nombres reales)

Ejecuta:
   python ex4_5_agent.py
   python ex4_5_agent.py "¿Quién tiene la mejor nota de Inglés en el 2º trimestre del grupo 2ºB?"
"""

import csv
import json
import os
import sys
from pathlib import Path

from openai import OpenAI

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")
client = OpenAI(base_url=URL, api_key=API_KEY)
model = client.models.list().data[0].id

GRADES_PATH = Path(__file__).parent / "data" / "pseudonymized_grades.csv"
with open(GRADES_PATH, encoding="utf-8", newline="") as f:
    GRADES = list(csv.DictReader(f))


# ----------------------------------------------------------------------------
# 1. Las herramientas: funciones normales de Python (YA HECHAS)
# ----------------------------------------------------------------------------
def list_students(group=None):
    codes = {(g["code"], g["group"]) for g in GRADES if group is None or g["group"] == group}
    return [{"code": c, "group": grp} for c, grp in sorted(codes)]


def student_grades(code, subject=None):
    return [
        {"subject": g["subject"], "term": int(g["term"]), "grade": float(g["grade"])}
        for g in GRADES
        if g["code"] == code and (subject is None or g["subject"].lower() == subject.lower())
    ]


def compute_average(numbers):
    if not numbers:
        return None
    return round(sum(numbers) / len(numbers), 2)


FUNCTIONS = {"list_students": list_students, "student_grades": student_grades, "compute_average": compute_average}

# ----------------------------------------------------------------------------
# 2. La descripción de las herramientas para el modelo (formato JSON Schema) (YA HECHA)
#    El modelo NO ve el código: solo el nombre, la descripción y los parámetros.
# ----------------------------------------------------------------------------
TOOLS = [
    {"type": "function", "function": {
        "name": "list_students",
        "description": "Devuelve los códigos del alumnado y su grupo. Se puede filtrar por grupo (p. ej. '2ºA').",
        "parameters": {"type": "object", "properties": {
            "group": {"type": "string", "description": "Grupo, por ejemplo '2ºA' o '2ºB'. Opcional."}}},
    }},
    {"type": "function", "function": {
        "name": "student_grades",
        "description": "Devuelve las notas de un alumno/a (por asignatura y trimestre) a partir de su código.",
        "parameters": {"type": "object", "properties": {
            "code": {"type": "string", "description": "Código del alumno/a, por ejemplo 'A-03'."},
            "subject": {"type": "string", "description": "Asignatura para filtrar (p. ej. 'Matemáticas'). Opcional."}},
            "required": ["code"]},
    }},
    {"type": "function", "function": {
        "name": "compute_average",
        "description": "Calcula la media aritmética de una lista de números. Úsala siempre para hacer medias.",
        "parameters": {"type": "object", "properties": {
            "numbers": {"type": "array", "items": {"type": "number"}}},
            "required": ["numbers"]},
    }},
]

SYSTEM_PROMPT = ("Eres un asistente para el profesorado que consulta calificaciones SEUDONIMIZADAS. "
                 "Usa las herramientas para obtener los datos; no inventes notas. Responde en español y de forma breve.")


def run_tool(name, arguments):
    """Ejecuta la función de Python correspondiente y devuelve su resultado."""
    function = FUNCTIONS.get(name)
    if function is None:
        return {"error": f"Herramienta desconocida: {name}"}
    try:
        return function(**arguments)
    except TypeError as error:
        return {"error": f"Argumentos no válidos: {error}"}


# ----------------------------------------------------------------------------
# 3. El bucle del agente (A COMPLETAR)
# ----------------------------------------------------------------------------
def agent(question, max_steps=6):
    messages = [{"role": "system", "content": SYSTEM_PROMPT}, {"role": "user", "content": question}]

    for step in range(1, max_steps + 1):
        response = client.chat.completions.create(
            model=model, messages=messages, tools=TOOLS, tool_choice="auto", temperature=0,
        )
        message = response.choices[0].message

        # TODO 1: si el modelo NO pide herramientas (message.tool_calls está vacío o es None),
        #         ya tenemos la respuesta final: devuelve message.content

        # TODO 2: el modelo pide herramientas. Primero añade SU mensaje al historial:
        #   messages.append({
        #       "role": "assistant",
        #       "content": message.content or "",
        #       "tool_calls": [call.model_dump() for call in message.tool_calls],
        #   })

        # TODO 3: para cada 'call' en message.tool_calls:
        #   - name = call.function.name
        #   - arguments = json.loads(call.function.arguments or "{}")
        #   - result = run_tool(name, arguments)
        #   - imprime algo como:  print(f"  🔧 Paso {step}: {name}({arguments}) -> {result}")
        #   - añade el resultado al historial:
        #       messages.append({"role": "tool", "tool_call_id": call.id,
        #                        "content": json.dumps(result, ensure_ascii=False)})

        return "(PENDIENTE: completa los TODO 1-3)"

    return "No he podido terminar en el número máximo de pasos."


if __name__ == "__main__":
    questions = [" ".join(sys.argv[1:])] if len(sys.argv) > 1 else [
        "Lista el alumnado del grupo 2ºA.",
        "¿Cuál es la nota media de A-03 en Matemáticas?",
        "¿Quién tiene la mejor nota de Inglés en el 2º trimestre del grupo 2ºB?",
    ]
    for question in questions:
        print(f"\n❓ {question}")
        print(f"💬 {agent(question)}")
