"""
EXTRA — Describir una imagen con el modelo de visión de la estación.

Uso (con el entorno virtual del curso activo):
    python describe_image.py foto.jpg
    python describe_image.py foto.jpg "Transcribe el texto manuscrito"
    python describe_image.py https://ejemplo.org/grafico.png "Explica el gráfico para 2º de ESO"

Lee la dirección del servidor de VLLM_URL (como los ejercicios del módulo 4).
"""
import base64
import mimetypes
import os
import sys
from pathlib import Path

from openai import OpenAI

VLLM_URL = os.environ.get("VLLM_URL", "http://localhost:8000/v1")
API_KEY = os.environ.get("API_KEY", "sin-clave")
DEFAULT_QUESTION = "Describe la imagen con detalle, en español."


def image_to_url(source: str) -> str:
    """Las imágenes de Internet se pasan por su dirección; las locales, incrustadas en base64."""
    if source.startswith(("http://", "https://")):
        return source
    path = Path(source)
    if not path.is_file():
        sys.exit(f"No encuentro la imagen: {source}")
    mime = mimetypes.guess_type(path.name)[0] or "image/jpeg"
    data = base64.b64encode(path.read_bytes()).decode()
    return f"data:{mime};base64,{data}"


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    image_url = image_to_url(sys.argv[1])
    question = sys.argv[2] if len(sys.argv) > 2 else DEFAULT_QUESTION

    client = OpenAI(base_url=VLLM_URL, api_key=API_KEY)
    model = client.models.list().data[0].id
    print(f"Modelo: {model}\nPregunta: {question}\n")

    # Un mensaje puede mezclar imágenes y texto: cada parte es un elemento de "content"
    response = client.chat.completions.create(
        model=model,
        messages=[{
            "role": "user",
            "content": [
                {"type": "image_url", "image_url": {"url": image_url}},
                {"type": "text", "text": question},
            ],
        }],
        max_tokens=500,
        temperature=0.2,
    )
    print(response.choices[0].message.content)
    print(f"\n(tokens de entrada: {response.usage.prompt_tokens}: la imagen cuenta como texto)")


if __name__ == "__main__":
    main()