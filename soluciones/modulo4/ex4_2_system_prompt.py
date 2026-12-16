"""
Ejercicio 4.2 - El "system prompt": dar un rol y unas reglas al modelo  (SOLUCIÓN)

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
    messages = [
        {"role": "system", "content": system},
        {"role": "user", "content": user},
    ]
    response = client.chat.completions.create(
        model=model,
        messages=messages,
        temperature=temperature,
        max_tokens=max_tokens,
    )
    return response.choices[0].message.content


ROLES = {
    "Maestra de Primaria": "Eres una maestra de 3º de Primaria. Explica con palabras sencillas, "
                           "frases cortas y un ejemplo de la vida cotidiana. Máximo 80 palabras.",
    "Profesor universitario": "Eres un catedrático de física. Usa terminología precisa y rigurosa. Máximo 80 palabras.",
    "Formato estricto": "Responde SIEMPRE con exactamente 3 viñetas que empiecen por '- ' y nada más.",
    "Lectura fácil": "Eres experto en accesibilidad cognitiva. Escribe en Lectura Fácil: frases de menos de "
                     "15 palabras, una idea por frase, sin metáforas ni palabras difíciles.",
}

QUESTION = "¿Por qué el cielo es azul?"


def part_a():
    for name, system in ROLES.items():
        print(f"\n===== {name} =====")
        print(ask(system, QUESTION, temperature=0.3))


def part_b():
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
        history.append({"role": "user", "content": text})
        response = client.chat.completions.create(model=model, messages=history, max_tokens=400)
        content = response.choices[0].message.content
        history.append({"role": "assistant", "content": content})
        print(f"Asistente: {content}")
        print(f"   [historial: {len(history)} mensajes, {response.usage.prompt_tokens} tokens de entrada]\n")
    # El número de tokens de entrada crece en cada turno porque reenviamos todo el historial.
    # Al superar el contexto máximo (--max-model-len) el servidor devolverá un error 400.
    # Soluciones típicas: borrar los mensajes más antiguos (conservando el de sistema)
    # o pedir al modelo un resumen de la conversación y continuar a partir de él.


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "chat":
        part_b()
    else:
        part_a()
