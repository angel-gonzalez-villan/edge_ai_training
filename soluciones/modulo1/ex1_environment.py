"""
Ejercicio 1.1 - Comprobación del entorno de la estación HP ZGX Nano  (SOLUCIÓN)

Ejecuta:  python ex1_environment.py
"""

import platform
import sys
import time

PENDING = "PENDIENTE (completa el TODO)"


def architecture():
    return platform.machine()


def python_version():
    return platform.python_version()


def total_memory_gb():
    try:
        with open("/proc/meminfo") as f:
            for line in f:
                if line.startswith("MemTotal:"):
                    kb = int(line.split()[1])
                    return kb / (1024 * 1024)
    except FileNotFoundError:
        return None  # No estamos en Linux
    return None


def gpu_info():
    """Devuelve un diccionario con la información de la GPU según PyTorch."""
    try:
        import torch
    except ImportError:
        return {"error": "PyTorch no está instalado en este entorno virtual"}

    info = {"torch_version": torch.__version__}
    info["cuda_available"] = torch.cuda.is_available()
    if info["cuda_available"]:
        info["name"] = torch.cuda.get_device_name(0)
        info["capability"] = torch.cuda.get_device_capability(0)
        free, total = torch.cuda.mem_get_info()
        info["free_memory_gb"] = round(free / 1024**3, 1)
        info["total_memory_gb"] = round(total / 1024**3, 1)
    # Respuesta a la pregunta: la ZGX Nano tiene MEMORIA UNIFICADA. CPU y GPU
    # comparten los mismos 128 GB, por eso la "memoria de GPU" es casi toda la RAM.
    return info


def _measure(op, repetitions, sync=None):
    op()  # "calentamiento": la primera ejecución siempre es más lenta
    if sync:
        sync()
    start = time.perf_counter()
    for _ in range(repetitions):
        op()
    if sync:
        sync()
    return (time.perf_counter() - start) / repetitions


def benchmark(n=4096):
    try:
        import torch
    except ImportError:
        return {"error": "PyTorch no instalado"}

    operations = 2 * n**3
    a = torch.rand(n, n)
    b = torch.rand(n, n)
    cpu_s = _measure(lambda: a @ b, repetitions=3)
    result = {
        "cpu_s": round(cpu_s, 4),
        "cpu_TFLOPS": round(operations / cpu_s / 1e12, 2),
    }

    if torch.cuda.is_available():
        ag = a.to("cuda", dtype=torch.bfloat16)
        bg = b.to("cuda", dtype=torch.bfloat16)
        gpu_s = _measure(lambda: ag @ bg, repetitions=20, sync=torch.cuda.synchronize)
        result["gpu_s"] = round(gpu_s, 5)
        result["gpu_TFLOPS"] = round(operations / gpu_s / 1e12, 2)
        result["speedup"] = f"x{cpu_s / gpu_s:.0f}"
    return result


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
