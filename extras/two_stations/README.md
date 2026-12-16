# Extra — Unir dos estaciones para modelos más grandes

## Qué es

Cada ZGX Nano tiene un puerto de red **ConnectX-7** de muy alta velocidad (200 Gb/s). Con un cable entre dos estaciones, vLLM puede **repartir un modelo entre las dos GPU** (*tensor parallelism*): suman **256 GB de memoria** y se pueden servir modelos que no caben en una sola, como Llama 3.3 70B en BF16 (~140 GB) o modelos MoE de más de 200.000 millones de parámetros cuantizados.

> [!WARNING]
> Es un montaje **avanzado** y ocupa las dos estaciones enteras: no es compatible con el uso del curso (usuarios y servidores por puesto). La referencia es la guía oficial de NVIDIA para DGX Spark, que usa el mismo chip GB10: **[Connect two Sparks](https://build.nvidia.com/spark/connect-two-sparks)** y la sección *Run on two Sparks* de **[vLLM](https://build.nvidia.com/spark/vllm)**. Los comandos de abajo resumen esas guías; si cambian, manda la guía oficial.

## Qué hace falta

- Dos estaciones y **un cable QSFP** para conexión directa de 200 GbE. Conectad el **mismo puerto físico** en las dos.
- El **mismo nombre de usuario** en las dos estaciones, con `sudo` y acceso a Docker.
- La misma imagen de vLLM en las dos: `docker pull nvcr.io/nvidia/vllm:26.05-py3`.
- El modelo descargado en las dos (o una carpeta compartida).

## Paso 1 — Red entre las dos estaciones

Identifica las interfaces conectadas (aparecen como `(Up)`):

```bash
ibdev2netdev
# rocep1s0f1 port 1 ==> enp1s0f1np1 (Up)
# roceP2p1s0f1 port 1 ==> enP2p1s0f1np1 (Up)
```

Asigna direcciones fijas en la **estación 1** (en la 2, igual con `.11` en lugar de `.10`). Usa los nombres de interfaz que te haya mostrado `ibdev2netdev`:

```bash
sudo tee /etc/netplan/40-cx7.yaml > /dev/null <<EOF
network:
  version: 2
  ethernets:
    enp1s0f1np1:
      addresses: [192.168.100.10/24]
      dhcp4: no
    enP2p1s0f1np1:
      addresses: [192.168.101.10/24]
      dhcp4: no
EOF
sudo chmod 600 /etc/netplan/40-cx7.yaml
sudo netplan apply
ping -c 3 192.168.100.11        # desde la estación 1: debe responder la 2
```

## Paso 2 — Acceso SSH sin contraseña entre ellas

En las dos estaciones, con tu usuario:

```bash
ssh-keygen -t ed25519            # si no tienes clave (Enter a todo)
ssh-copy-id 192.168.100.10
ssh-copy-id 192.168.100.11
ssh 192.168.100.11 hostname      # sin contraseña
```

(La guía oficial incluye también un script, `discover-sparks`, que lo hace automáticamente).

## Paso 3 — Un clúster de vLLM con Ray

vLLM usa **Ray** para coordinar las dos estaciones. En **las dos**, descarga el script de vLLM y prepáralo (la imagen 26.05 no incluye Ray: el `sed` lo instala al arrancar):

```bash
wget https://raw.githubusercontent.com/vllm-project/vllm/51c1ee9b7c8acbba4899a8ebffd390685d171946/examples/ray_serving/run_cluster.sh
sed -i 's|^RAY_START_CMD="ray start|RAY_START_CMD="pip install -q --root-user-action=ignore '\''ray[default]>=2.9'\'' \&\& ray start|' run_cluster.sh
chmod +x run_cluster.sh
export VLLM_IMAGE=nvcr.io/nvidia/vllm:26.05-py3
export MN_IF_NAME=enp1s0f1np1                 # la interfaz "(Up)" del paso 1
export VLLM_HOST_IP=$(ip -4 addr show $MN_IF_NAME | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
NET_ENV="-e VLLM_HOST_IP=$VLLM_HOST_IP -e UCX_NET_DEVICES=$MN_IF_NAME -e NCCL_SOCKET_IFNAME=$MN_IF_NAME \
  -e OMPI_MCA_btl_tcp_if_include=$MN_IF_NAME -e GLOO_SOCKET_IFNAME=$MN_IF_NAME -e TP_SOCKET_IFNAME=$MN_IF_NAME \
  -e RAY_memory_monitor_refresh_ms=0"
```

**Estación 1** (nodo principal; mejor dentro de `tmux`, porque se queda en primer plano):

```bash
bash run_cluster.sh $VLLM_IMAGE $VLLM_HOST_IP --head ~/.cache/huggingface $NET_ENV -e MASTER_ADDR=$VLLM_HOST_IP
```

**Estación 2** (trabajador):

```bash
bash run_cluster.sh $VLLM_IMAGE 192.168.100.10 --worker ~/.cache/huggingface $NET_ENV -e MASTER_ADDR=192.168.100.10
```

## Paso 4 — Servir un modelo entre las dos

En la **estación 1**:

```bash
export VLLM_CONTAINER=$(docker ps --format '{{.Names}}' | grep -E '^node-[0-9]+$')
docker exec $VLLM_CONTAINER ray status          # deben aparecer 2 nodos con GPU
docker exec -it $VLLM_CONTAINER bash -c '
  vllm serve meta-llama/Llama-3.3-70B-Instruct \
    --tensor-parallel-size 2 --max-model-len 8192 \
    --gpu-memory-utilization 0.8 --distributed-executor-backend ray'
```

`--tensor-parallel-size 2` reparte cada capa del modelo entre las dos GPU. El servidor queda en el puerto **8000 de la estación 1**, con la misma API de siempre: Open WebUI y los scripts del curso funcionan sin cambios apuntando a esa dirección.

> Llama 3.3 requiere aceptar su licencia en Hugging Face e iniciar sesión (`hf auth login`) dentro del contenedor. Para empezar sin licencias, prueba un modelo grande de Qwen, por ejemplo `Qwen/Qwen2.5-72B-Instruct`.

## Para profundizar

- **Prueba de velocidad de la red** (NCCL): guía [NCCL for Multiple Sparks](https://build.nvidia.com/spark/nccl). Conviene hacerla antes del paso 3 para descartar problemas de cableado.
- **Más de dos estaciones**: guías *Connect three Sparks* y *Multiple Sparks through a switch* en el [catálogo de playbooks](https://build.nvidia.com/spark).
- **Servicio a gran escala**: [llm-d](../README.md#para-seguir-aprendiendo) (enrutado inteligente, escalado en Kubernetes).

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| `ibdev2netdev` no muestra ninguna interfaz `(Up)` | Revisa el cable y que esté en el mismo puerto físico en las dos estaciones |
| `ray status` muestra 1 solo nodo | El trabajador no llega al principal: `ping 192.168.100.10` desde la estación 2 y revisa `MN_IF_NAME` |
| vLLM se detiene con errores de NCCL | Haz la prueba NCCL de la guía oficial; comprueba que todas las variables `*_IFNAME` apuntan a la interfaz ConnectX-7 |
| Falta memoria | Baja `--max-model-len` o usa una versión cuantizada del modelo (FP8 / NVFP4) |

---

[← Volver al índice de extras](../README.md)