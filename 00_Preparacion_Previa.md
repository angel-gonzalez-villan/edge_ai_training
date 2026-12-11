# Preparación previa

> Curso: **Despliegue, Explotación y Programación Básica sobre la HP ZGX Nano AI Station** · HP SCDS
> Formador: Angel Gonzalez Villan — [angel.gonzalez-villan@hp.com](mailto:angel.gonzalez-villan@hp.com)
>
> Haz esta preparación **antes del día del curso**: el tiempo delante del hardware es limitado y llegar con todo listo marca la diferencia. Si algo no te funciona, escríbeme y lo resolvemos antes.

## Lista de comprobación rápida

| ✔ | Tarea |
|---|---|
| ☐ | A1. Cuenta en Hugging Face + token de lectura + aceptar licencia de Gemma |
| ☐ | A2. Terminal y cliente SSH funcionando en el portátil |
| ☐ | A3. Visual Studio Code + extensiones Remote - SSH y Python |
| ☐ | A4. Navegador actualizado |
| ☐ | A5. Git + descargar el material del curso |
| ☐ | B. Lecturas y vídeos |
| ☐ | C. Autoevaluación de nivel de entrada (Linux y Python) |

---

## A. Cuentas y software en el portátil

### A1. Hugging Face

[Hugging Face](https://huggingface.co/) es el "GitHub de los modelos de IA": de ahí descargaremos los modelos abiertos.

1. Regístrate gratis en <https://huggingface.co/join> y confirma el correo.
2. Crea un **token de acceso de lectura** siguiendo la [guía de tokens](https://huggingface.co/docs/hub/security-tokens):
   *Settings → Access Tokens → Create new token* → tipo **Read** → nombre `curso-zgx`.
3. **Copia el token** (empieza por `hf_...`) y guárdalo en un lugar seguro (gestor de contraseñas o una nota privada). **No lo compartas** ni lo pegues en documentos públicos: es como una contraseña.
4. Entra en <https://huggingface.co/google/gemma-3-1b-it> con tu cuenta y **acepta la licencia** ("Acknowledge license"). Lo usaremos como ejemplo de modelo con acceso restringido (*gated*).

### A2. Terminal y SSH

- **Windows 10/11**: instala [Windows Terminal](https://learn.microsoft.com/es-es/windows/terminal/) (en Windows 11 ya viene). Abre **PowerShell** y escribe:
  ```powershell
  ssh -V
  ```
  Debe mostrar algo como `OpenSSH_for_Windows_9.x`. Si dice que no se reconoce el comando: *Configuración → Aplicaciones → Características opcionales → Agregar una característica → Cliente OpenSSH*.
- **macOS / Linux**: abre la aplicación *Terminal*; `ssh -V` ya funciona.

Genera ya tu **clave SSH** (te ahorrará escribir contraseñas durante el curso):

```powershell
ssh-keygen -t ed25519
```

Pulsa **Enter** en todas las preguntas. Se crean dos ficheros en la carpeta `.ssh` de tu usuario: `id_ed25519` (privada, **nunca se comparte**) e `id_ed25519.pub` (pública).

### A3. Visual Studio Code

1. Instala [Visual Studio Code](https://code.visualstudio.com/).
2. Instala la extensión [Remote - SSH](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-ssh) (icono de extensiones, `Ctrl+Shift+X`, buscar "Remote - SSH" de Microsoft).
3. Instala también la extensión **Python** (de Microsoft).

Con Remote - SSH, VS Code se ejecuta en tu portátil pero **edita y ejecuta los ficheros directamente en la estación ZGX Nano**.

### A4. Navegador

Chrome, Firefox o Edge **actualizado**. Lo usaremos para la interfaz de chat (Open WebUI).

### A5. Descargar el material del curso

Todo el material (guías, referencia de comandos, código y, durante el curso, las soluciones) está en un repositorio git:

> **<URL_DEL_REPOSITORIO>**

1. Instala **git** si no lo tienes (compruébalo con `git --version`):
   - Windows: `winget install --id Git.Git -e` (o descárgalo de <https://git-scm.com>). Cierra y vuelve a abrir la terminal.
   - macOS: `xcode-select --install`.
2. Descarga el material en la carpeta que prefieras (p. ej. Documentos):
   ```powershell
   cd $HOME\Documents
   git clone <URL_DEL_REPOSITORIO>
   ```
3. Abre `edge_ai_training\README.md` (en VS Code: botón derecho → *Open Preview*, o en la web del repositorio) y comprueba que tienes las guías de los 4 módulos.

Durante el curso, cuando se publiquen las soluciones, bastará con `git pull` dentro de esa carpeta.

> Sin git: en la página del repositorio, **Code → Download ZIP**.

---

## B. Material introductorio obligatorio

| Recurso | Qué debes llevarte |
|---|---|
| **Lectura 1** — [IBM Think: Edge AI vs. Cloud AI](https://www.ibm.com/think/topics/edge-vs-cloud-ai) | Diferencias de arquitectura, latencia y **soberanía de los datos** |
| Referencia — [HP ZGX Nano AI Station](https://www.hp.com/us-en/workstations/zgx-nano-ai-station.html) | Qué es el equipo que vamos a usar |
| **Vídeo 1** — [3Blue1Brown: But what is a GPT?](https://www.youtube.com/watch?v=wjZofJX0v4M) (activa subtítulos en español) | **Tokens**, predicción del siguiente token, **ventana de contexto** |
| **Vídeo 2** — [Arquitectura NVIDIA Blackwell y Tensor Cores](https://www.youtube.com/watch?v=pDgZ058Rz-0) | **Memoria unificada** CPU+GPU y cálculo en **baja precisión** (FP8/FP4) |
| **Lectura 2** — [Hugging Face: Quantization concepts](https://huggingface.co/docs/transformers/quantization/concept_guide) y [vLLM Quickstart](https://docs.vllm.ai/en/latest/getting_started/quickstart/) | Qué es **cuantizar** un modelo; qué es un **servidor de inferencia** |

### Preguntas de autocomprobación

Si puedes responderlas con tus palabras, estás preparado/a:

1. ¿Qué ventaja tiene, para los datos del alumnado, ejecutar un modelo de IA dentro del centro?
2. ¿Qué es un *token*? ¿Una palabra siempre es un token?
3. ¿Qué es la "ventana de contexto" de un modelo?
4. Si un modelo tiene 7.000 millones de parámetros y cada uno ocupa 2 bytes, ¿cuánta memoria ocupa aproximadamente?
5. ¿Qué se gana y qué se pierde al cuantizar un modelo de 16 bits a 8 o 4 bits?

---

## C. Nivel de entrada: autoevaluación

### Linux (línea de comandos)

¿Sabes qué hace cada comando? Si dudas en más de dos, repasa cualquier tutorial básico de terminal Linux.

```bash
pwd                      # ?
ls -l                    # ?
cd ~/trabajo             # ?
cd ..                    # ?
mkdir pruebas            # ?
cat fichero.txt          # ?
cp origen.txt destino.txt
nano fichero.txt         # (para salir: Ctrl+X)
curl https://ejemplo.org
```

> Si tienes Windows 10/11 y quieres practicar antes, puedes instalar Ubuntu desde la Microsoft Store (WSL). No es obligatorio.

### Python

¿Entiendes qué imprime este programa sin ejecutarlo?

```python
alumnos = [{"nombre": "A-01", "nota": 6.5}, {"nombre": "A-02", "nota": 4.0}]

def aprobado(nota):
    return nota >= 5

for a in alumnos:
    estado = "aprobado" if aprobado(a["nota"]) else "suspenso"
    print(f'{a["nombre"]}: {estado}')
```

<details><summary>Respuesta</summary>

```
A-01: aprobado
A-02: suspenso
```
</details>

Conceptos que usaremos: **variables, funciones, listas, diccionarios, bucles `for`, `if`** y **f-strings**. No se requiere experiencia avanzada.

---

## Qué traer el día del curso

- Portátil **con batería cargada y cargador**.
- Tu **token de Hugging Face** accesible (no impreso).
- Las extensiones de VS Code ya instaladas.
- Disposición para resolver problemas: **los errores forman parte del aprendizaje**.
