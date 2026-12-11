"""
Ejercicio 1.1 - Comprobación del entorno de la estación HP ZGX Nano  (VERSIÓN INICIAL)

Objetivo: escribir un pequeño "chequeo de salud" en Python que nos diga si la
estación está lista para trabajar con IA (arquitectura, memoria, GPU y PyTorch).

Instrucciones:
  1. Activa tu entorno virtual:   source ~/trabajo/.venv/bin/activate
  2. Ejecuta el script tal cual:  python ex1_environment.py
     -> Verás muchas líneas "PENDIENTE". Es normal.
  3. Completa los TODO uno a uno y vuelve a ejecutar tras cada cambio.

Pistas: cada TODO indica la función de Python que necesitas.
"""

import platform
import sys
import time

PENDING = "PENDIENTE (completa el TODO)"


def architecture():
    # TODO 1: devuelve la arquitectura de la CPU como texto.
    #         Pista: platform.machine()   -> en la ZGX Nano debe ser 'aarch64'
    return None


def python_version():
    # TODO 2: devuelve la versión de Python como texto.
    #         Pista: platform.python_version()
    return None


def total_memory_gb():
    # TODO 3: abre el fichero /proc/meminfo, busca la línea que empieza por "MemTotal:"
    #         y devuelve el valor convertido a GB (el fichero lo da en kB).
    #         Ejemplo de línea:  "MemTotal:       128452992 kB"
    #         Pista: with open("/proc/meminfo") as f:  for line in f: ...
    #                kB -> GB: dividir entre 1024 * 1024
    return None


def gpu_info():
    """Devuelve un diccionario con la información de la GPU según PyTorch."""
    try:
        import torch
    except ImportError:
        return {"error": "PyTorch no está instalado en este entorno virtual"}

    info = {"torch_version": torch.__version__}

    # TODO 4: completa el diccionario 'info' con:
    #   info["cuda_available"]  -> torch.cuda.is_available()
    #   Y SOLO si CUDA está disponible:
    #   info["name"]            -> torch.cuda.get_device_name(0)
    #   info["capability"]      -> torch.cuda.get_device_capability(0)   (ej. (12, 1))
    #   info["free_memory_gb"], info["total_memory_gb"]
    #                           -> free, total = torch.cuda.mem_get_info()  (en bytes)
    #
    # Pregunta para pensar: ¿por qué la "memoria total de la GPU" se parece tanto
    # a la memoria total del sistema (TODO 3)?

    return info


def benchmark(n=4096):
    """TODO 5 (OPCIONAL): compara la velocidad de CPU y GPU multiplicando matrices.

    Pasos sugeridos:
      - a = torch.rand(n, n); b = torch.rand(n, n)
      - mide con time.perf_counter() lo que tarda  a @ b  en la CPU
      - repite en la GPU: a.to("cuda", dtype=torch.bfloat16) ...
        Importante: la GPU trabaja de forma asíncrona: llama a torch.cuda.synchronize()
        antes de parar el cronómetro.
      - Una multiplicación n x n hace 2*n^3 operaciones -> calcula los TFLOPS.
    Devuelve un diccionario {"cpu_s": ..., "gpu_s": ..., "speedup": ...}
    """
    return None


def show(name, value):
    print(f"  {name:<22}: {PENDING if value is None else value}")


def main():
    print("\n=== Chequeo de la estación ===")
    show("Arquitectura", architecture())
    show("Python", python_version())
    memory = total_memory_gb()
    show("Memoria total (GB)", None if memory is None else f"{memory:.1f}")
    print(f"  {'Ejecutable de Python':<22}: {sys.executable}")
    print("    (si no contiene '.venv', ¡no has activado tu entorno virtual!)")

    print("\n=== GPU ===")
    for key, value in gpu_info().items():
        show(key, value)

    print("\n=== Benchmark (opcional) ===")
    start = time.perf_counter()
    result = benchmark()
    if result is None:
        show("Benchmark", None)
    else:
        for key, value in result.items():
            show(key, value)
        print(f"  (benchmark completo en {time.perf_counter() - start:.1f} s)")


if __name__ == "__main__":
    main()
