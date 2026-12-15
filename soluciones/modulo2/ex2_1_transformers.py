"""
Ejercicio 2.1 - Primer modelo con la librería `transformers`  (SOLUCIÓN)

Ejecuta:  python ex2_1_transformers.py
          MODEL=Qwen/Qwen2.5-3B-Instruct python ex2_1_transformers.py
"""

import os
import time

import torch
from transformers import AutoModelForCausalLM, AutoTokenizer

MODEL = os.getenv("MODEL", "Qwen/Qwen2.5-1.5B-Instruct")

# PASO 1: carga
print(f"Cargando {MODEL} ...")
t0 = time.perf_counter()
tokenizer = AutoTokenizer.from_pretrained(MODEL)
model = AutoModelForCausalLM.from_pretrained(MODEL, dtype=torch.bfloat16).to("cuda")
print(f"Modelo cargado en {time.perf_counter() - t0:.1f} s")
num_params = sum(p.numel() for p in model.parameters())
print(f"Parámetros: {num_params / 1e9:.2f} mil millones (B)")
print(f"Memoria aproximada de los pesos: {num_params * 2 / 1024**3:.1f} GB (2 bytes por parámetro en BF16)")

# PASO 2: tokenización (TODO 1)
for sentence in [
    "La inteligencia artificial local protege los datos del alumnado.",
    "Local artificial intelligence protects student data.",
]:
    tokens = tokenizer.tokenize(sentence)
    ids = tokenizer.encode(sentence)
    print(f"\nFrase : {sentence}")
    print(f"Tokens ({len(tokens)}): {tokens}")
    print(f"IDs   : {ids}")
# Observación: el español suele necesitar algo más de tokens que el inglés
# para decir lo mismo (los tokenizadores se entrenan con más texto en inglés).

# PASO 3: generación (TODO 2 y TODO 3)
messages = [
    {"role": "system", "content": "Eres un asistente útil que responde en español de forma breve."},
    {"role": "user", "content": "Explica en tres frases qué es un modelo de lenguaje a alumnado de 4º de ESO."},
]

inputs = tokenizer.apply_chat_template(
    messages, add_generation_prompt=True, return_tensors="pt", return_dict=True
).to("cuda")
print(f"\nEl prompt completo (con plantilla de chat) ocupa {inputs['input_ids'].shape[1]} tokens")

t0 = time.perf_counter()
output = model.generate(**inputs, max_new_tokens=200, do_sample=False)
seconds = time.perf_counter() - t0

new_tokens = output[0][inputs["input_ids"].shape[1]:]
answer = tokenizer.decode(new_tokens, skip_special_tokens=True)
print("\n--- Respuesta ---\n" + answer)
print(f"\n{len(new_tokens)} tokens en {seconds:.1f} s -> {len(new_tokens) / seconds:.1f} tokens/s")

# PASO 4: temperatura (TODO 4)
creative_messages = [
    {"role": "system", "content": "Responde solo con el nombre propuesto, sin explicaciones."},
    {"role": "user", "content": "Inventa un nombre para un proyecto de huerto escolar."},
]
inputs = tokenizer.apply_chat_template(
    creative_messages, add_generation_prompt=True, return_tensors="pt", return_dict=True
).to("cuda")

for temperature in (0.2, 1.2):
    print(f"\n--- temperature={temperature} ---")
    for attempt in range(3):
        output = model.generate(**inputs, max_new_tokens=30, do_sample=True, temperature=temperature)
        text = tokenizer.decode(output[0][inputs["input_ids"].shape[1]:], skip_special_tokens=True)
        print(f"  {attempt + 1}. {text.strip()}")
# Con temperatura baja las respuestas se parecen mucho entre sí (más deterministas);
# con temperatura alta son más variadas... y a veces más disparatadas.
