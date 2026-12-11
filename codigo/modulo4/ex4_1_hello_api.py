"""
Ejercicio 4.1 - Hola, API: hablar con el modelo desde Python  (VERSIÓN INICIAL)

Usaremos la librería estándar `openai`. Aunque se llame así, NO nos conectamos a
OpenAI: vLLM ofrece una API compatible y basta con cambiar la dirección (base_url).

Ejecuta:   python ex4_1_hello_api.py
Por defecto usa TU servidor (variable VLLM_URL, definida por tu puesto: echo $VLLM_URL).
Servidor de tu compañero/a:  VLLM_URL=http://localhost:8001/v1 python ex4_1_hello_api.py
Otra estación:               VLLM_URL=http://192.168.1.50:8000/v1 python ex4_1_hello_api.py
"""

import os

from openai import OpenAI

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")  # vLLM sin --api-key acepta cualquier texto

# TODO 1: crea el cliente apuntando a nuestro servidor local
#         client = OpenAI(base_url=URL, api_key=API_KEY)
client = None

if client is None:
    raise SystemExit("Completa el TODO 1 y vuelve a ejecutar.")

# TODO 2: pide la lista de modelos con  client.models.list()
#         recorre  models.data  e imprime el .id de cada uno.
#         Guarda el id del primero en la variable 'model'.
model = None

if model is None:
    raise SystemExit("Completa el TODO 2 y vuelve a ejecutar.")

# TODO 3: haz una pregunta al modelo:
#   response = client.chat.completions.create(
#       model=model,
#       messages=[{"role": "user", "content": "Escribe aquí tu pregunta"}],
#       max_tokens=200,
#   )
#   e imprime el texto:  response.choices[0].message.content

# TODO 4: imprime también:
#   - tokens de la pregunta:   response.usage.prompt_tokens
#   - tokens de la respuesta:  response.usage.completion_tokens
#   - motivo de finalización:  response.choices[0].finish_reason   ("stop" o "length")
#   Prueba a poner max_tokens=20: ¿qué finish_reason obtienes?

# TODO 5 (opcional): respuesta en streaming (texto que aparece poco a poco, como en un chat)
#   stream = client.chat.completions.create(model=model, messages=[...], stream=True)
#   for chunk in stream:
#       if chunk.choices and chunk.choices[0].delta.content:
#           print(chunk.choices[0].delta.content, end="", flush=True)
