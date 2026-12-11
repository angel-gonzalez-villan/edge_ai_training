# =============================================================================
# Ejercicio 2.3 - Pruebas de la API REST desde el PORTÁTIL Windows (PowerShell)
#
# Uso (en PowerShell, desde la carpeta donde está este fichero):
#   .\test_api.ps1 -Station 192.168.1.50                 # puesto 1 (puerto 8000)
#   .\test_api.ps1 -Station 192.168.1.50 -Port 8001    # puesto 2 (puerto 8001)
#   .\test_api.ps1 -Station 192.168.1.50 -ApiKey claveSecreta
#
# Si Windows bloquea la ejecución de scripts:
#   powershell -ExecutionPolicy Bypass -File .\test_api.ps1 -Station 192.168.1.50
#
# NOTA: en Windows PowerShell 5.1 "curl" NO es curl, es un alias de Invoke-WebRequest.
#       Por eso aquí usamos Invoke-RestMethod (o "curl.exe" con un fichero JSON, ver final).
# =============================================================================
param(
    [Parameter(Mandatory = $true)][string]$Station,
    [int]$Port = 8000,
    [string]$ApiKey = "sin-clave"
)

$BaseUrl = "http://${Station}:${Port}"
$Headers = @{ Authorization = "Bearer $ApiKey" }

Write-Host "`n### 1. Comprobando conectividad con ${Station}:${Port}" -ForegroundColor Cyan
$probe = Test-NetConnection -ComputerName $Station -Port $Port -WarningAction SilentlyContinue
if (-not $probe.TcpTestSucceeded) {
    Write-Host "No hay conexión con ${Station}:${Port}. Revisa la IP, que vLLM esté arrancado y la red (aislamiento de clientes / cortafuegos)." -ForegroundColor Red
    Write-Host "Plan B: túnel SSH ->  ssh -L ${Port}:localhost:${Port} <tu_usuario>@$Station   y usa -Station localhost"
    exit 1
}
Write-Host "Puerto $Port accesible." -ForegroundColor Green

Write-Host "`n### 2. Modelos disponibles (GET /v1/models)" -ForegroundColor Cyan
$models = Invoke-RestMethod -Uri "$BaseUrl/v1/models" -Headers $Headers
$Model = $models.data[0].id
Write-Host "Modelo: $Model"

Write-Host "`n### 3. Chat (POST /v1/chat/completions)" -ForegroundColor Cyan
$body = @{
    model       = $Model
    messages    = @(
        @{ role = "system"; content = "Eres un profesor de matemáticas. Responde en una sola frase." },
        @{ role = "user"; content = "¿Cuánto es 12 x 17 y cómo lo calculo de cabeza?" }
    )
    max_tokens  = 120
    temperature = 0.2
} | ConvertTo-Json -Depth 5

$stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$response = Invoke-RestMethod -Uri "$BaseUrl/v1/chat/completions" -Method Post `
    -Headers $Headers -ContentType "application/json; charset=utf-8" `
    -Body ([System.Text.Encoding]::UTF8.GetBytes($body))
$stopwatch.Stop()

Write-Host $response.choices[0].message.content -ForegroundColor Yellow
Write-Host ("Tokens: entrada={0}, salida={1}. Tiempo: {2:N1} s" -f `
        $response.usage.prompt_tokens, $response.usage.completion_tokens, $stopwatch.Elapsed.TotalSeconds)

Write-Host "`n### 4. Alternativa con curl.exe y un fichero JSON (evita problemas de comillas)" -ForegroundColor Cyan
Write-Host "Edita request.json (pon el nombre del modelo) y ejecuta:"
Write-Host "  curl.exe -s http://${Station}:${Port}/v1/chat/completions -H `"Content-Type: application/json`" -d `"@request.json`""
