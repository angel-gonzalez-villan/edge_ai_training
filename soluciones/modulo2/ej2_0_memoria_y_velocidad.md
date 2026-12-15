# Ejercicio 2.0 — ¿Qué modelo cabe y a qué velocidad? (solución)

Reglas de bolsillo:

> **Memoria de los pesos ≈ parámetros × bytes por parámetro** (BF16 = 2 · FP8 = 1 · FP4 = 0,5)
> **Velocidad máxima para 1 usuario ≈ 273 GB/s ÷ GB que se leen por token**

| Modelo | Parámetros | Memoria BF16 | Memoria FP4 | ¿Cabe en 128 GB en BF16? | tokens/s máx. (BF16) |
|---|---|---|---|---|---|
| Qwen2.5-1.5B | 1,5 B | 3 GB | 0,75 GB | Sí | 273 ÷ 3 ≈ **90** |
| Qwen2.5-7B | 7,6 B | 15,2 GB | 3,8 GB | Sí | 273 ÷ 15,2 ≈ **18** |
| Mistral Small 24B | 24 B | 48 GB | 12 GB | Sí | 273 ÷ 48 ≈ **6** |
| Llama 3.3 70B | 70 B | 140 GB | 35 GB | **No** (en FP8, 70 GB: justo; en FP4 sí) | — (en FP4: 273 ÷ 35 ≈ **8**) |

Son **máximos teóricos**: a los pesos hay que sumar la memoria del contexto (caché KV) y un margen para el sistema (10-20 GB), y en la práctica la velocidad real queda algo por debajo.

## Preguntas extra

**¿Por qué los modelos MoE son interesantes en esta máquina?**
Un MoE (*Mixture of Experts*) tiene muchos parámetros en total, pero en cada token solo usa una parte (los "expertos" activos). La **memoria** la decide el tamaño total, y aquí sobra (128 GB); la **velocidad** la decide lo que se lee por token, que es poco. Ejemplo: `gpt-oss-120b` tiene 117 B de parámetros (~61 GB en FP4) pero solo ~5 B activos: lee unos 3 GB por token → del orden de **90 tokens/s** teóricos, tan rápido como un modelo de 1,5 B. Mucha memoria y ancho de banda moderado: justo el perfil en el que un MoE brilla.

**Dos personas con un Qwen2.5-7B cada una, ¿cuánta memoria ocupan los pesos? ¿Y cuatro?**
- Dos: 2 × 15,2 ≈ **30 GB** solo de pesos.
- Cuatro: 4 × 15,2 ≈ **61 GB**.

Pero cada servidor vLLM reserva además memoria para la caché KV: en el curso lo limitamos con `GPU_MEM=0.3`, es decir, ~38 GB por servidor (pesos + caché). Dos servidores ≈ 77 GB; cuatro serían ≈ 154 GB y **no caben** en 128 GB junto al sistema. Por eso el máximo es **2 servidores por estación**, y por eso en el uso real del centro lo eficiente es **un único servidor compartido**: los pesos se cargan una vez y la memoria restante se dedica a atender a más personas a la vez.

**Conclusión:** la memoria decide **qué cabe**; el ancho de banda, **a qué velocidad va**. Cuantizar y usar MoE son las dos palancas.