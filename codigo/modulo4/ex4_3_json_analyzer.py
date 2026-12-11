"""
Ejercicio 4.3 - Analizador de textos con salida JSON  (VERSIÓN INICIAL)

Objetivo: un programa que recibe un texto (p. ej. el comentario de una familia o
de un alumno), pide al modelo un análisis y obtiene un JSON con campos fijos que
podemos usar automáticamente desde Python (filtrar, avisar, guardar en Excel...).

Ejecuta:
   python ex4_3_json_analyzer.py                          # analiza data/sample_text.txt
   python ex4_3_json_analyzer.py "Texto que quieras"      # analiza un texto suelto
   python ex4_3_json_analyzer.py mi_fichero.txt           # analiza un fichero

Pasos:
   PASO 1: completar el system prompt (TODO 1) y ver la respuesta "en bruto".
   PASO 2: convertir la respuesta en un diccionario de Python (TODO 2).
   PASO 3: validar que tiene los campos y tipos correctos (TODO 3).
   PASO 4: obligar al modelo a cumplir un esquema JSON (TODO 4).
   PASO 5: usar los campos para tomar decisiones (TODO 5).
"""

import json
import os
import sys
from pathlib import Path

from openai import OpenAI

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")
client = OpenAI(base_url=URL, api_key=API_KEY)
model = client.models.list().data[0].id

SENTIMENTS = ["positive", "neutral", "negative"]

# TODO 1: completa el mensaje de sistema describiendo los 3 campos que faltan:
#   - "topics": lista de 1 a 4 temas (palabras clave en minúsculas, en español)
#   - "urgency": número entero de 1 (nada urgente) a 5 (requiere actuación inmediata)
#   - "suggested_action": una acción concreta para el profesorado (máx. 20 palabras, en español)
SYSTEM_PROMPT = """Eres un asistente que analiza comentarios de la comunidad educativa (alumnado y familias).
Devuelve EXCLUSIVAMENTE un objeto JSON, sin texto adicional, con estos campos:
- "summary": resumen del comentario en una frase en español (máximo 25 palabras)
- "sentiment": uno de "positive", "neutral" o "negative"
"""

# Esquema JSON equivalente (lo usaremos en el PASO 4)
SCHEMA = {
    "type": "object",
    "properties": {
        "summary": {"type": "string"},
        "sentiment": {"type": "string", "enum": SENTIMENTS},
        "topics": {"type": "array", "items": {"type": "string"}, "minItems": 1, "maxItems": 4},
        "urgency": {"type": "integer", "minimum": 1, "maximum": 5},
        "suggested_action": {"type": "string"},
    },
    "required": ["summary", "sentiment", "topics", "urgency", "suggested_action"],
}


def request_analysis(text, use_schema=False):
    """Devuelve el TEXTO de la respuesta del modelo (todavía sin convertir)."""
    kwargs = dict(
        model=model,
        messages=[
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": f"Comentario a analizar:\n<<<\n{text}\n>>>"},
        ],
        temperature=0.1,
        max_tokens=400,
    )
    if use_schema:
        # TODO 4: añade a 'kwargs' la clave "response_format" con este valor:
        #   {"type": "json_schema", "json_schema": {"name": "analysis", "schema": SCHEMA}}
        # Con esto vLLM OBLIGA al modelo a generar un JSON que cumpla el esquema
        # ("salida estructurada"): ya no puede añadir texto extra ni olvidar campos.
        pass
    response = client.chat.completions.create(**kwargs)
    return response.choices[0].message.content


def extract_json(response_text):
    """Convierte la respuesta del modelo en un diccionario de Python."""
    # TODO 2: a veces el modelo responde así:
    #     ```json
    #     { "summary": ... }
    #     ```
    #   o añade una frase antes ("Aquí tienes el análisis: {...}").
    #   Estrategia sencilla y robusta:
    #     start = response_text.find("{")
    #     end = response_text.rfind("}")
    #     si alguno es -1 -> raise ValueError("No hay JSON en la respuesta")
    #     return json.loads(response_text[start:end + 1])
    return json.loads(response_text)


def validate(data):
    """Devuelve una lista de errores (vacía si todo está bien)."""
    errors = []
    # TODO 3: comprueba que:
    #   - están los 5 campos (summary, sentiment, topics, urgency, suggested_action)
    #   - "sentiment" es uno de SENTIMENTS
    #   - "topics" es una lista  (isinstance(data["topics"], list))
    #   - "urgency" es un entero entre 1 y 5
    #   Por cada problema, añade un texto a 'errors', p. ej. errors.append("falta el campo 'topics'")
    return errors


def read_input():
    if len(sys.argv) > 1:
        argument = " ".join(sys.argv[1:])
        if Path(argument).is_file():
            return Path(argument).read_text(encoding="utf-8")
        return argument
    return (Path(__file__).parent / "data" / "sample_text.txt").read_text(encoding="utf-8")


def main():
    text = read_input()
    print("=== Texto a analizar ===\n" + text.strip())

    print("\n=== PASO 1: respuesta en bruto (solo con instrucciones) ===")
    raw = request_analysis(text)
    print(raw)

    print("\n=== PASO 2 y 3: conversión y validación ===")
    try:
        data = extract_json(raw)
        print("Convertido a diccionario:", data)
        print("Errores de validación:", validate(data) or "ninguno")
    except (ValueError, json.JSONDecodeError) as error:
        print(f"❌ No se pudo convertir a JSON: {error}")

    print("\n=== PASO 4: con esquema JSON obligatorio ===")
    try:
        data = extract_json(request_analysis(text, use_schema=True))
    except (ValueError, json.JSONDecodeError) as error:
        raise SystemExit(f"❌ No se pudo convertir a JSON: {error}. Revisa los TODO 2 y 4.")
    print(json.dumps(data, indent=2, ensure_ascii=False))
    print("Errores de validación:", validate(data) or "ninguno")

    print("\n=== PASO 5: usar los datos ===")
    # TODO 5: usa los campos para decidir. Por ejemplo:
    #   - si data["urgency"] >= 4  -> imprime "⚠️ AVISAR A TUTORÍA / JEFATURA"
    #   - imprime los temas separados por comas: ", ".join(data["topics"])
    #   - imprime la acción sugerida
    print("(PENDIENTE: completa el TODO 5)")


if __name__ == "__main__":
    main()
