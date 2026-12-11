"""
Ejercicio 2.4 - ¿Cuántas personas puede atender la estación a la vez?  (VERSIÓN INICIAL)

Idea: vLLM está diseñado para atender MUCHAS peticiones simultáneas (continuous
batching). Vamos a comprobarlo midiendo:
   a) N peticiones una detrás de otra (secuencial)
   b) las mismas N peticiones a la vez (en paralelo)

Uso:
   python ex2_4_concurrency.py            # 8 peticiones contra TU servidor ($VLLM_URL)
   python ex2_4_concurrency.py 16         # 16 peticiones
   VLLM_URL=http://localhost:8001/v1 python ex2_4_concurrency.py      # servidor del puesto 2
   VLLM_URL=http://192.168.1.50:8000/v1 python ex2_4_concurrency.py   # otra estación, puesto 1

Lo que ya está hecho: obtener el modelo y lanzar UNA petición.
Lo que tienes que hacer: los TODO de las funciones sequential() y parallel().
"""

import os
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import requests

URL = os.getenv("VLLM_URL", "http://localhost:8000/v1")  # VLLM_URL = tu servidor (lo define tu puesto en ~/.zgx_course)
API_KEY = os.getenv("VLLM_API_KEY", "sin-clave")
HEADERS = {"Authorization": f"Bearer {API_KEY}"}

TOPICS = ["el ciclo del agua", "la fotosíntesis", "la Revolución Francesa", "los números primos",
          "el sistema solar", "la tabla periódica", "el Quijote", "la energía eólica"]


def get_model():
    response = requests.get(f"{URL}/models", headers=HEADERS, timeout=10)
    response.raise_for_status()
    return response.json()["data"][0]["id"]


def single_request(model, i):
    """Envía una petición y devuelve (tokens_generados, segundos)."""
    topic = TOPICS[i % len(TOPICS)]
    body = {
        "model": model,
        "messages": [{"role": "user", "content": f"Explica {topic} en un párrafo de unas 150 palabras."}],
        "max_tokens": 250,
        "temperature": 0.7,
    }
    start = time.perf_counter()
    response = requests.post(f"{URL}/chat/completions", json=body, headers=HEADERS, timeout=300)
    response.raise_for_status()
    seconds = time.perf_counter() - start
    tokens = response.json()["usage"]["completion_tokens"]
    return tokens, seconds


def sequential(model, n):
    """Lanza n peticiones una detrás de otra. Devuelve (tokens_totales, segundos_totales)."""
    # TODO 1:
    #   - guarda el instante inicial con time.perf_counter()
    #   - haz un bucle for i in range(n): llama a single_request(model, i) y acumula los tokens
    #     (opcional: imprime el progreso, p. ej. print(f"  petición {i+1}: {tokens} tokens en {s:.1f} s"))
    #   - devuelve (total_tokens, total_time)
    return 0, 1.0


def parallel(model, n):
    """Lanza n peticiones a la vez. Devuelve (tokens_totales, segundos_totales)."""
    # TODO 2: igual que sequential(), pero usando un "pool" de hilos:
    #
    #   with ThreadPoolExecutor(max_workers=n) as pool:
    #       results = list(pool.map(lambda i: single_request(model, i), range(n)))
    #
    #   'results' es una lista de tuplas (tokens, segundos). Suma los tokens.
    return 0, 1.0


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 8
    model = get_model()
    print(f"Servidor: {URL}\nModelo  : {model}\nPeticiones: {n}\n")

    print("Calentando el servidor con una petición...")
    single_request(model, 0)

    print("\n>>> Secuencial (una detrás de otra)")
    seq_tokens, seq_time = sequential(model, n)
    print(f"Total: {seq_tokens} tokens en {seq_time:.1f} s -> {seq_tokens / seq_time:.1f} tokens/s")

    print("\n>>> Paralelo (todas a la vez)")
    par_tokens, par_time = parallel(model, n)
    print(f"Total: {par_tokens} tokens en {par_time:.1f} s -> {par_tokens / par_time:.1f} tokens/s")

    # TODO 3: imprime cuántas veces más rápido ha sido el modo paralelo (seq_time / par_time)
    #         y reflexiona: ¿qué significa esto para un aula con 25 alumnos usando el chat?


if __name__ == "__main__":
    main()
