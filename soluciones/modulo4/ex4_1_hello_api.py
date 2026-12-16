"""
Ejercicio 4.1 - Hola, API: hablar con el modelo desde Python  (SOLUCIÓN)

Ejecuta:   python ex4_1_hello_api.py
"""

import os

from openai import OpenAI

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")

# TODO 1
client = OpenAI(base_url=URL, api_key=API_KEY)

# TODO 2
models = client.models.list()
print("Modelos disponibles:")
for m in models.data:
    print(f"  - {m.id}")
model = models.data[0].id

# TODO 3
response = client.chat.completions.create(
    model=model,
    messages=[{"role": "user", "content": "¿Qué ventajas tiene ejecutar un modelo de IA en el propio centro educativo? Responde en 3 puntos."}],
    max_tokens=200,
)
print("\n--- Respuesta ---")
print(response.choices[0].message.content)

# TODO 4
print("\n--- Datos de uso ---")
print(f"Tokens de la pregunta : {response.usage.prompt_tokens}")
print(f"Tokens de la respuesta: {response.usage.completion_tokens}")
print(f"Motivo de fin         : {response.choices[0].finish_reason}")
# Con max_tokens=20 el motivo pasa a ser "length": la respuesta se ha cortado.

# TODO 5
print("\n--- Streaming ---")
stream = client.chat.completions.create(
    model=model,
    messages=[{"role": "user", "content": "Escribe un haiku sobre un aula con inteligencia artificial."}],
    max_tokens=80,
    stream=True,
)
for chunk in stream:
    if chunk.choices and chunk.choices[0].delta.content:
        print(chunk.choices[0].delta.content, end="", flush=True)
print()
