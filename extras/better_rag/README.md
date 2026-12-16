# Extra — Un RAG mejor: embeddings, reranking y Docling

## Qué es

En el módulo 3 usamos el RAG "de serie" de Open WebUI. Funciona, pero con documentos largos o muchos documentos se nota que a veces **no encuentra el fragmento adecuado**. Este extra mejora las tres piezas del proceso:

```mermaid
flowchart LR
    D[📄 PDF, Word, escaneo] -->|Docling| T[Texto con estructura<br/>títulos, tablas]
    T --> F[Fragmentos]
    P[❓ Pregunta] --> E{Embeddings<br/>+ búsqueda por palabras}
    F --> E
    E -->|20 candidatos| R[Reranker]
    R -->|los 5 mejores| M[🤖 Modelo]
    M --> A[Respuesta]
```

| Pieza | Qué mejora | Servicio |
|---|---|---|
| **Extracción** | Los PDF y escaneos se convierten en texto **conservando títulos y tablas** (con reconocimiento de texto en imágenes). Sin esto, una tabla se convierte en una sopa de números | **Docling** (`docling-serve`) |
| **Embeddings** | Representan el significado de cada fragmento. Un modelo mejor y multilingüe encuentra más fragmentos relevantes en español | `Qwen3-Embedding-0.6B` en vLLM |
| **Reranking** | Un segundo modelo **lee la pregunta junto a cada candidato** y los reordena. Es más lento que los embeddings, pero mucho más preciso | `bge-reranker-v2-m3` en vLLM |

Además se activa la **búsqueda híbrida**: combina la búsqueda por significado con la búsqueda por palabras exactas (útil para códigos como "RC-03" o nombres propios).

## Lanzar los servicios

```bash
cd ~/edge_ai_training/extras/better_rag
bash start_rag_services.sh          # la primera vez descarga ~5 GB
```

Los tres servicios son pequeños (unos 6 GB de memoria cada servidor de modelos) y conviven con tu servidor del curso y tu Open WebUI. Al terminar, el script prueba el reranker y **muestra los valores exactos** para configurar Open WebUI.

## Configurar Open WebUI

*Panel de administración → Configuración → Documentos* (copia los valores que muestra el script; los puertos dependen de tu puesto):

| Apartado | Campo | Valor (ejemplo, puesto 1) |
|---|---|---|
| Embeddings | Motor | **OpenAI** |
| | URL · Clave | `http://host.docker.internal:8200/v1` · cualquier texto |
| | Modelo | `Qwen/Qwen3-Embedding-0.6B` |
| Búsqueda | Búsqueda híbrida | **activada** |
| | Motor de reranking · URL | **External** · `http://host.docker.internal:8300/v1/rerank` |
| | Modelo de reranking | `BAAI/bge-reranker-v2-m3` |
| Extracción de contenido | Motor · URL | **Docling** · `http://host.docker.internal:5001` |

Guarda y pulsa **Reindexar**: los documentos ya subidos se procesan de nuevo con el modelo nuevo (si no, las búsquedas mezclarían dos "idiomas" de embeddings distintos).

> [!NOTE]
> Open WebUI guarda esta configuración en su base de datos: se cambia aquí, en la interfaz, no con variables al lanzar el contenedor. Los nombres exactos de los campos cambian entre versiones; busca los equivalentes en inglés (*Embedding Model Engine*, *Hybrid Search*, *Reranking Engine*, *Content Extraction Engine*).

## Comprobar la mejora

Repite las preguntas del ejercicio 3.3 (`codigo/modulo3/ej3_3_preguntas_rag.md`) y compara. Para notar la diferencia de verdad, prueba con documentos más exigentes:

- Un **PDF con tablas** (un horario, un presupuesto): pregunta por un dato de una celda concreta.
- Un **documento escaneado** (una circular en papel fotografiada): Docling reconoce el texto.
- **Muchos documentos** a la vez en la misma colección: el reranking evita que se cuele un fragmento parecido pero equivocado.

## Docling también fuera de Open WebUI

Para convertir carpetas enteras de documentos a Markdown (y revisarlos o subirlos después):

```bash
source ~/trabajo/.venv/bin/activate
pip install docling
docling ~/documentos_pdf/ --to md --output ~/documentos_md/
```

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| Al subir un documento: error de embeddings | Comprueba la URL (debe terminar en `/v1`) y el nombre del modelo: `curl localhost:8200/v1/models` (tu puerto + 200) |
| Las respuestas no cambian | ¿Pulsaste **Reindexar**? ¿Está activada la búsqueda híbrida? (sin ella no se usa el reranker) |
| Docling tarda mucho con un PDF grande | Es normal la primera vez (descarga sus modelos de análisis de documentos). Con escaneos largos, varios minutos |
| Un servicio se detiene al arrancar | El script lista los errores y guarda el registro en `~/embed-<usuario>.log`, `~/rerank-<usuario>.log` o `~/docling-<usuario>.log` |
| Pararlo todo | `bash start_rag_services.sh --stop` (y vuelve a **Motor: predeterminado** en Open WebUI, o fallará al subir documentos) |

---

[← Volver al índice de extras](../README.md)