<div align="center">

<img src="assets/banner.svg" alt="Edge AI Training · HP ZGX Nano AI Station" width="100%">

# Edge AI Training

**Despliegue, explotación y programación básica sobre la HP ZGX Nano AI Station**

[![HP ZGX Nano](https://img.shields.io/badge/HP-ZGX%20Nano%20AI%20Station-0096D6?style=for-the-badge&logo=hp&logoColor=white)](https://www.hp.com/us-en/workstations/zgx-nano-ai-station.html)
[![NVIDIA GB10](https://img.shields.io/badge/NVIDIA-GB10%20Blackwell-76B900?style=for-the-badge&logo=nvidia&logoColor=white)](https://www.nvidia.com/en-us/products/workstations/dgx-spark/)
[![Memoria](https://img.shields.io/badge/128%20GB-memoria%20unificada-1f2937?style=for-the-badge)](#-la-máquina)

[![vLLM](https://img.shields.io/badge/vLLM-servidor%20de%20inferencia-30A2FF?style=flat-square)](https://docs.vllm.ai)
[![Open WebUI](https://img.shields.io/badge/Open%20WebUI-chat%20local-111827?style=flat-square)](https://openwebui.com)
[![Hugging Face](https://img.shields.io/badge/Hugging%20Face-modelos%20abiertos-FFD21E?style=flat-square&logo=huggingface&logoColor=black)](https://huggingface.co)
[![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=flat-square&logo=python&logoColor=white)](https://www.python.org)
[![Docker](https://img.shields.io/badge/Docker-contenedores-2496ED?style=flat-square&logo=docker&logoColor=white)](https://www.docker.com)

[**🚀 Empezar**](#-empezar) · [**📚 Módulos**](#-módulos) · [**🧰 Comandos**](Referencia_Comandos.md) · [**🆘 Solución de problemas**](Solucion_de_Problemas.md) · [**❓ FAQ**](#-preguntas-frecuentes)

</div>

---

## ✨ Qué vas a conseguir

<table>
<tr>
<td width="25%" align="center" valign="top">

### 🖥️
**Tu estación en marcha**

Acceso por SSH y VS Code, diagnóstico del hardware y un entorno de Python con GPU.

</td>
<td width="25%" align="center" valign="top">

### 🤗
**Modelos abiertos en red**

Elegir modelos en Hugging Face y servirlos con vLLM para muchas personas a la vez.

</td>
<td width="25%" align="center" valign="top">

### 💬
**Tu propio chat**

Open WebUI en el navegador, ajuste de parámetros y preguntas sobre tus documentos (RAG).

</td>
<td width="25%" align="center" valign="top">

### 🐍
**IA en tus programas**

Python con la API local: prompts, respuestas en JSON, lotes y un pequeño agente.

</td>
</tr>
</table>

> [!NOTE]
> Todo se ejecuta **dentro del centro**: sin coste por uso y sin que los datos salgan a servicios externos.

## 🗺️ El recorrido

```mermaid
flowchart LR
    P([📋 Preparación<br/>previa]) --> M1
    M1[🖥️ Módulo 1<br/>Puesta en marcha] --> M2
    M2[🤗 Módulo 2<br/>Modelos y vLLM] --> M3
    M3[💬 Módulo 3<br/>Open WebUI y RAG] --> M4
    M4[🐍 Módulo 4<br/>Programación y agente]
    style P fill:#f3f4f6,stroke:#9ca3af,color:#111827
    style M1 fill:#0096D6,stroke:#0067a8,color:#fff
    style M2 fill:#0b6fb3,stroke:#0067a8,color:#fff
    style M3 fill:#3f8f3a,stroke:#2f6e2b,color:#fff
    style M4 fill:#76B900,stroke:#5a8d00,color:#fff
```

## 🚀 Empezar

**1 · Preparación.** Completa la [**preparación previa**](00_Preparacion_Previa.md): cuentas, software del portátil y lecturas introductorias.

**2 · Lee las guías aquí.** Las guías se leen en el navegador, en esta página: en el portátil no hace falta descargar nada.

**3 · Descarga el repositorio en la estación.** En el [módulo 1](01_Modulo1_Puesta_en_marcha.md) lo clonarás en la ZGX Nano, que viene recién instalada, y cada usuario tendrá su propia copia en `~/edge_ai_training`:

```bash
git clone https://github.com/angel-gonzalez-villan/edge_ai_training
```

> [!TIP]
> ¿Sin git o sin acceso desde la estación? En esta página: **Code → Download ZIP**, súbelo a la estación y descomprímelo como `edge_ai_training` (el módulo 1 explica cómo).

**4 · Actualizaciones.** Las soluciones de cada módulo se publican a medida que avanza el curso. En la estación, con tu usuario:

```bash
cd ~/edge_ai_training && git pull
```

> [!WARNING]
> No edites los ficheros dentro de `~/edge_ai_training`: los ejercicios se hacen en `~/trabajo`, que es tu copia de trabajo. Si `git pull` se queja de cambios locales, `git stash` y vuelve a intentarlo.

## 📚 Módulos

| | Módulo | Qué aprendes | Herramientas |
|:-:|---|---|---|
| 📋 | [**Preparación previa**](00_Preparacion_Previa.md) | Cuentas, software y conceptos básicos: tokens, contexto, cuantización | Hugging Face · VS Code · SSH |
| 🖥️ | [**1 · Puesta en marcha**](01_Modulo1_Puesta_en_marcha.md) | Repositorio en la estación, tu usuario y tu puesto, conexión remota, diagnóstico, entorno de Python con GPU | SSH · git · `nvidia-smi` · PyTorch |
| 🤗 | [**2 · Modelos y vLLM**](02_Modulo2_Modelos_y_vLLM.md) | Elegir modelos y licencias, `transformers`, servir con vLLM, API REST, concurrencia | Hugging Face · vLLM · Docker · `curl` |
| 💬 | [**3 · Open WebUI**](03_Modulo3_Open_WebUI.md) | Chat web en red, parámetros de generación, consulta de documentos (RAG), asistentes | Open WebUI |
| 🐍 | [**4 · Programación**](04_Modulo4_Programacion.md) | API desde Python, *system prompt*, salida JSON, lotes robustos, agente con herramientas | `openai` · JSON Schema |
| 🎓 | [**Evaluación final**](Evaluacion_Final.md) | Cuestionario y comprobación práctica en el aula | |

<details>
<summary><b>🧰 Material de consulta</b></summary>
<br>

- [**Referencia de comandos**](Referencia_Comandos.md): conexión, Docker, vLLM, Open WebUI y Python en una página.
- [**Solución de problemas**](Solucion_de_Problemas.md): busca el mensaje de error y encuentra la causa.

</details>

## 🏗️ Cómo encaja todo

```mermaid
flowchart LR
    subgraph PC["💻 Tu portátil"]
        B[🌐 Navegador]
        V[🧑‍💻 VS Code / terminal]
    end
    subgraph ZGX["🖥️ HP ZGX Nano"]
        W[💬 Open WebUI<br/>:3000]
        L[⚡ vLLM<br/>:8000]
        G[(🧠 GPU GB10<br/>128 GB)]
        S[🐍 Tus scripts<br/>Python]
    end
    B -- http --> W
    V -- ssh --> S
    W -- API OpenAI --> L
    S -- API OpenAI --> L
    L --> G
```

### 🧩 La máquina

| | |
|---|---|
| **Chip** | NVIDIA GB10 Grace Blackwell: CPU ARM de 20 núcleos + GPU Blackwell en el mismo chip |
| **Memoria** | 128 GB **unificada**, compartida por CPU y GPU: caben modelos de decenas de miles de millones de parámetros |
| **Precisión** | Especialmente rápida en FP8 y FP4: la **cuantización** marca la diferencia |
| **Sistema** | Linux (ARM64 / `aarch64`), Docker con acceso a la GPU |

### 👥 Compartir la estación

Cada persona trabaja con **su usuario** y un **puesto** que le reserva puertos propios, de modo que varias personas pueden compartir la estación sin interferencias:

| Puesto | vLLM | Open WebUI |
|:-:|:-:|:-:|
| 1 | `8000` | `3000` |
| 2 | `8001` | `3001` |
| 3 | `8002` | `3002` |
| 4 | `8003` | `3003` |

Los scripts ya usan los tuyos automáticamente: compruébalos con `echo $SEAT $VLLM_PORT $WEB_PORT`.

## 📂 Qué hay en el repositorio

```text
edge_ai_training/
├── 📄 00_Preparacion_Previa.md … 04_Modulo4_Programacion.md   guías de cada módulo
├── 📄 Referencia_Comandos.md · Solucion_de_Problemas.md · Evaluacion_Final.md
├── 📁 codigo/
│   ├── modulo1/   crear usuario y puesto · descarga de modelos · diagnóstico · VS Code en la estación · limpieza final · ejercicio 1.1
│   ├── modulo2/   transformers · el servidor que no arranca · pruebas de la API · concurrencia
│   ├── modulo3/   Open WebUI · plantillas de ejercicios · documentos de ejemplo para RAG
│   ├── modulo4/   ejercicios 4.1 … 4.5 · data/
│   └── requirements.txt
└── 📁 soluciones/   aparecen módulo a módulo (git pull)
```

> [!TIP]
> Todos los ejercicios **se pueden ejecutar desde el primer momento**: lo que falta aparece como `PENDIENTE`. Completa los `# TODO` en orden y ejecuta tras cada cambio. Los marcados con ⭐ son opcionales.

## ❓ Preguntas frecuentes

<details>
<summary><b>¿Necesito un portátil potente o con GPU?</b></summary>
<br>
No. Todo el cálculo lo hace la ZGX Nano; el portátil solo necesita un navegador, una terminal con SSH y VS Code.
</details>

<details>
<summary><b>¿Sirve un Mac o un portátil con Linux?</b></summary>
<br>
Sí. Las guías usan PowerShell en los ejemplos del portátil, pero en macOS y Linux los comandos <code>ssh</code>, <code>git</code> y <code>curl</code> son los mismos.
</details>

<details>
<summary><b>¿Salen los datos del centro al usar estos modelos?</b></summary>
<br>
No: el modelo se ejecuta en la estación. Aun así, conviene minimizar y seudonimizar los datos personales.
</details>

<details>
<summary><b>Los documentos de ejemplo, ¿son reales?</b></summary>
<br>
No. El IES Valle Verde, el proyecto «Raíces 2.0», los comentarios y las calificaciones son <b>ficticios</b> y se han creado solo para este curso.
</details>

<details>
<summary><b>¿Puedo seguir usando esto después del curso?</b></summary>
<br>
Sí: el código está pensado como punto de partida. Copia los ejercicios a tu propia carpeta y adáptalos a tu materia o a tu centro.
</details>

<details>
<summary><b>¿Cómo dejo la estación como estaba antes del curso?</b></summary>
<br>
Con <code>cleanup_station.sh</code>, desde la cuenta de administración: borra usuarios, servicios, modelos e imágenes del curso tras enseñar la lista y pedir confirmación. Instrucciones al final del <a href="04_Modulo4_Programacion.md#dejar-la-estación-limpia-opcional">módulo 4</a>.
</details>

## 👤 Formador

<table>
<tr>
<td>

**Angel Gonzalez Villan** · HP SCDS

Para cualquier consulta antes o después del curso:

</td>
<td align="right">

[![Email](https://img.shields.io/badge/angel.gonzalez--villan@hp.com-0096D6?style=for-the-badge&logo=microsoftoutlook&logoColor=white)](mailto:angel.gonzalez-villan@hp.com)

</td>
</tr>
</table>

---

<div align="center">
<sub>Edge AI Training · HP SCDS · <a href="#edge-ai-training">volver arriba ↑</a></sub>
</div>
