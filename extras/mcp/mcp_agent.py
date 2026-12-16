"""
EXTRA — Agente que usa herramientas MCP con el modelo de la estación.

Es el agente del ejercicio 4.5, pero las herramientas ya no están escritas dentro del
programa: las DESCUBRE en un servidor MCP (grades_server.py), las ofrece al modelo y,
cuando el modelo pide usar una, la ejecuta a través de MCP.

Uso (con el entorno virtual del curso activo y `pip install mcp`):
    python mcp_agent.py
    python mcp_agent.py "¿Qué alumno de 2ºB tiene la media más alta en Inglés?"

Requiere un servidor vLLM con herramientas activadas (el del curso: start_vllm.sh).
"""
import json
import os
import sys
from pathlib import Path

import anyio
from mcp import Client, StdioServerParameters
from openai import AsyncOpenAI

VLLM_URL = os.environ.get("VLLM_URL", "http://localhost:8000/v1")
API_KEY = os.environ.get("API_KEY", "sin-clave")
QUESTION = "¿Cuál es la nota media de A-03 en Matemáticas? ¿Ha mejorado del primer al segundo trimestre?"
SYSTEM_PROMPT = ("Eres un asistente para el profesorado que consulta calificaciones SEUDONIMIZADAS. "
                 "Usa las herramientas para obtener los datos; no inventes notas. Responde en español y de forma breve.")

# El servidor MCP se arranca como un proceso hijo que habla por su entrada/salida estándar (stdio).
# Cambiando estas dos líneas se puede usar cualquier otro servidor MCP.
# env: por defecto el proceso hijo solo recibe unas pocas variables del sistema; se le pasan todas.
SERVER = StdioServerParameters(
    command=sys.executable,
    args=[str(Path(__file__).parent / "grades_server.py")],
    env=dict(os.environ),
)


def tool_result_text(result) -> str:
    """Convierte la respuesta de una herramienta MCP en texto para el modelo."""
    if result.structured_content is not None:
        return json.dumps(result.structured_content, ensure_ascii=False)
    return "".join(getattr(block, "text", "") for block in result.content)


async def main(question: str, max_steps: int = 6) -> None:
    llm = AsyncOpenAI(base_url=VLLM_URL, api_key=API_KEY)
    model = (await llm.models.list()).data[0].id

    async with Client(SERVER) as mcp:
        # 1. Descubrir las herramientas del servidor y traducirlas al formato de la API de OpenAI
        tools = (await mcp.list_tools()).tools
        print("Herramientas descubiertas por MCP:", ", ".join(t.name for t in tools))
        openai_tools = [{"type": "function", "function": {
            "name": t.name, "description": t.description or "", "parameters": t.input_schema}} for t in tools]

        # 2. El mismo bucle de agente que en el ejercicio 4.5
        messages = [{"role": "system", "content": SYSTEM_PROMPT}, {"role": "user", "content": question}]
        for step in range(1, max_steps + 1):
            response = await llm.chat.completions.create(
                model=model, messages=messages, tools=openai_tools, tool_choice="auto", temperature=0,
            )
            message = response.choices[0].message
            if not message.tool_calls:
                print(f"\n🤖 {message.content}")
                return
            messages.append({"role": "assistant", "content": message.content or "",
                             "tool_calls": [call.model_dump() for call in message.tool_calls]})
            for call in message.tool_calls:
                arguments = json.loads(call.function.arguments or "{}")
                # 3. La herramienta se ejecuta en el servidor MCP, no en este programa
                result = await mcp.call_tool(call.function.name, arguments)
                text = tool_result_text(result)
                print(f"  🔧 Paso {step}: {call.function.name}({arguments}) -> {text}")
                messages.append({"role": "tool", "tool_call_id": call.id, "content": text})
        print("Se alcanzó el máximo de pasos sin respuesta final.")


if __name__ == "__main__":
    anyio.run(main, sys.argv[1] if len(sys.argv) > 1 else QUESTION)