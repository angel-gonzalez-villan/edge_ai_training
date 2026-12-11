"""
Ejercicio 4.2 - El "system prompt": dar un rol y unas reglas al modelo  (VERSIÓN INICIAL)

Partes:
  A) Completar la función ask() y comparar 3 roles distintos con la misma pregunta.
  B) Construir un mini-chat en el terminal que RECUERDE la conversación.

Ejecuta:   python ex4_2_system_prompt.py          (parte A)
           python ex4_2_system_prompt.py chat     (parte B)
"""

import os
import sys

from openai import OpenAI

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")

client = OpenAI(base_url=URL, api_key=API_KEY)
model = client.models.list().data[0].id


def ask(system, user, temperature=0.7, max_tokens=300):
    """Envía un mensaje de sistema + un mensaje de usuario y devuelve el texto de la respuesta."""
    # TODO 1: construye la lista de mensajes con DOS elementos:
    #           {"role": "system", "content": system}
    #           {"role": "user",   "content": user}
    #         llama a client.chat.completions.create(...) pasando también
    #         temperature=temperature y max_tokens=max_tokens
    #         y devuelve response.choices[0].message.content
    return "(PENDIENTE: completa el TODO 1)"


# ---------------------------------------------------------------------------
# PARTE A: mismos datos, distintos roles
# ---------------------------------------------------------------------------
ROLES = {
    "Maestra de Primaria": "Eres una maestra de 3º de Primaria. Explica con palabras sencillas, "
                           "frases cortas y un ejemplo de la vida cotidiana. Máximo 80 palabras.",
    "Profesor universitario": "Eres un catedrático de física. Usa terminología precisa y rigurosa. Máximo 80 palabras.",
    "Formato estricto": "Responde SIEMPRE con exactamente 3 viñetas que empiecen por '- ' y nada más.",
    # TODO 2: añade tu propio rol. Ideas: "orientador/a escolar", "redactor de circulares para familias",
    #         "experto en accesibilidad que usa lectura fácil", "responde solo en inglés nivel A2"...
}

QUESTION = "¿Por qué el cielo es azul?"


def part_a():
    for name, system in ROLES.items():
        print(f"\n===== {name} =====")
        print(ask(system, QUESTION, temperature=0.3))


# ---------------------------------------------------------------------------
# PARTE B: mini-chat con memoria
# ---------------------------------------------------------------------------
def part_b():
    """
    El modelo NO recuerda nada entre peticiones: cada petición es independiente.
    La "memoria" de un chat consiste en reenviar TODO el historial en cada turno.
    """
    history = [
        {"role": "system", "content": "Eres un asistente para profesorado. Responde en español, de forma breve."}
    ]
    print("Mini-chat. Escribe 'salir' para terminar.\n")
    while True:
        text = input("Tú: ").strip()
        if text.lower() in ("salir", "exit", "quit"):
            break
        if not text:
            continue
        # TODO 3: añade el mensaje del usuario al historial  ({"role": "user", "content": text})
        # TODO 4: llama al modelo pasándole messages=history
        # TODO 5: imprime la respuesta y AÑÁDELA al historial con "role": "assistant"
        # TODO 6: imprime response.usage.prompt_tokens en cada turno.
        #         ¿Qué le pasa a ese número a medida que la conversación avanza?
        #         ¿Qué ocurrirá cuando supere el contexto máximo del servidor (16384 tokens)?
        print("Asistente: (PENDIENTE: completa los TODO 3-6)")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "chat":
        part_b()
    else:
        part_a()
