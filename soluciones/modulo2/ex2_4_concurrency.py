"""
Ejercicio 2.4 - ¿Cuántas personas puede atender la estación a la vez?  (SOLUCIÓN)

Uso:
   python ex2_4_concurrency.py            # 8 peticiones contra TU servidor ($VLLM_URL)
   python ex2_4_concurrency.py 16         # 16 peticiones
   VLLM_URL=http://localhost:8001/v1 python ex2_4_concurrency.py      # servidor del puesto 2
   VLLM_URL=http://192.168.1.50:8000/v1 python ex2_4_concurrency.py   # otra estación, puesto 1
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
    start = time.perf_counter()
    total = 0
    for i in range(n):
        tokens, s = single_request(model, i)
        total += tokens
        print(f"  petición {i + 1}: {tokens} tokens en {s:.1f} s ({tokens / s:.1f} tokens/s)")
    return total, time.perf_counter() - start


def parallel(model, n):
    start = time.perf_counter()
    with ThreadPoolExecutor(max_workers=n) as pool:
        results = list(pool.map(lambda i: single_request(model, i), range(n)))
    for i, (tokens, s) in enumerate(results):
        print(f"  petición {i + 1}: {tokens} tokens en {s:.1f} s ({tokens / s:.1f} tokens/s)")
    total = sum(tokens for tokens, _ in results)
    return total, time.perf_counter() - start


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

    print(f"\nEl modo paralelo ha sido x{seq_time / par_time:.1f} más rápido en total.")
    print("Cada petición individual va algo más lenta en paralelo, pero el servidor")
    print("produce muchos más tokens por segundo en conjunto: la generación está limitada")
    print("por el ancho de banda de memoria, y leer los pesos una vez sirve para todo el lote.")


if __name__ == "__main__":
    main()
