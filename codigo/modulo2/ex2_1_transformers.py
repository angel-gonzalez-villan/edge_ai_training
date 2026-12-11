"""
Ejercicio 2.1 - Primer modelo con la librería `transformers`  (VERSIÓN INICIAL)

Objetivo: cargar un modelo abierto de Hugging Face en la GPU, ver cómo se
"trocea" el texto en tokens y generar una respuesta midiendo la velocidad.

Modelo por defecto: Qwen/Qwen2.5-1.5B-Instruct (licencia Apache 2.0, ~3 GB).
Puedes cambiarlo sin tocar el código:   MODEL=Qwen/Qwen2.5-3B-Instruct python ex2_1_transformers.py

Ejecuta:  python ex2_1_transformers.py
La primera vez tarda más (si el modelo no estaba descargado, lo descarga).
"""

import os
import time

import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

MODEL = os.getenv("MODEL", "Qwen/Qwen2.5-1.5B-Instruct")

# ---------------------------------------------------------------------------
# PASO 1: cargar el tokenizador y el modelo (ya está hecho, léelo con calma)
# ---------------------------------------------------------------------------
print(f"Cargando {MODEL} ...")
t0 = time.perf_counter()
tokenizer = AutoTokenizer.from_pretrained(MODEL)
model = AutoModelForCausalLM.from_pretrained(MODEL, dtype=torch.bfloat16).to("cuda")
print(f"Modelo cargado en {time.perf_counter() - t0:.1f} s")
num_params = sum(p.numel() for p in model.parameters())
print(f"Parámetros: {num_params / 1e9:.2f} mil millones (B)")

# ---------------------------------------------------------------------------
# PASO 2: tokenización
# ---------------------------------------------------------------------------
sentence = "La inteligencia artificial local protege los datos del alumnado."

# TODO 1: obtén la lista de tokens de 'sentence' con  tokenizer.tokenize(sentence)
#         y los identificadores numéricos con  tokenizer.encode(sentence)
#         Imprime ambos y cuántos tokens hay.
#         Pregunta: ¿cuántos tokens ocupa la frase? ¿y la misma frase en inglés?

# ---------------------------------------------------------------------------
# PASO 3: generar una respuesta
# ---------------------------------------------------------------------------
messages = [
    {"role": "system", "content": "Eres un asistente útil que responde en español de forma breve."},
    # TODO 2: añade aquí un mensaje con "role": "user" y la pregunta que quieras.
]

# La "plantilla de chat" convierte la lista de mensajes en el texto exacto que espera el modelo
inputs = tokenizer.apply_chat_template(
    messages, add_generation_prompt=True, return_tensors="pt", return_dict=True
).to("cuda")

t0 = time.perf_counter()
output = model.generate(**inputs, max_new_tokens=200, do_sample=False)
seconds = time.perf_counter() - t0

# La salida contiene la entrada + los tokens nuevos: nos quedamos solo con los nuevos
new_tokens = output[0][inputs["input_ids"].shape[1]:]
answer = tokenizer.decode(new_tokens, skip_special_tokens=True)
print("\n--- Respuesta ---\n" + answer)

# TODO 3: calcula e imprime la velocidad en tokens por segundo:
#         número de tokens nuevos = len(new_tokens)

# ---------------------------------------------------------------------------
# PASO 4 (opcional): creatividad y temperatura
# ---------------------------------------------------------------------------
# TODO 4: genera 3 respuestas a la pregunta "Inventa un nombre para un proyecto
#         de huerto escolar" usando muestreo aleatorio:
#             model.generate(**inputs, max_new_tokens=30, do_sample=True, temperature=...)
#         Prueba temperature=0.2 y temperature=1.2. ¿Qué diferencia observas?
