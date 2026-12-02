# ============================================================
#  scrcpy-usb.ps1 - Conecta scrcpy SIEMPRE por depuracion USB
#  Limpia cualquier sesion TCP/IP residual y lanza el espejo.
#  Uso:  .\scrcpy-usb.ps1            (o con extras: -f -m 8)
# ============================================================

$ErrorActionPreference = 'Continue'
$dir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$adb  = Join-Path $dir 'adb.exe'
$scrcpy = Join-Path $dir 'scrcpy.exe'

function Get-Devices {
    $list = @()
    foreach ($line in (& $adb devices 2>$null)) {
        if ($line -match '^(\S+)\s+(device|unauthorized|offline)\s*$') {
            $list += [pscustomobject]@{
                Serial = $Matches[1]
                State  = $Matches[2]
                IsTcp  = ($Matches[1] -match ':')
            }
        }
    }
    return $list
}

Write-Host ''
Write-Host '==============================================' -ForegroundColor Cyan
Write-Host '  scrcpy  -  Conexion por USB (depuracion)' -ForegroundColor Cyan
Write-Host '==============================================' -ForegroundColor Cyan
Write-Host ''

# --- 1. Cerrar sesiones TCP/IP heredadas --------------------
foreach ($d in (Get-Devices | Where-Object { $_.IsTcp })) {
    Write-Host "[INFO] Cerrando sesion TCP/IP heredada: $($d.Serial)" -ForegroundColor Yellow
    & $adb disconnect $d.Serial 2>$null | Out-Null
}

# --- 2. Si el movil quedo fijado en modo TCP/IP -> USB -----
foreach ($d in (Get-Devices | Where-Object { -not $_.IsTcp -and $_.State -eq 'device' })) {
    $port = (& $adb -s $d.Serial shell getprop service.adb.tcp.port 2>$null | Out-String).Trim()
    if ($port -eq '5555') {
        Write-Host "[INFO] El movil estaba fijado en modo TCP/IP. Volviendo a USB..." -ForegroundColor Yellow
        & $adb -s $d.Serial usb 2>$null | Out-Null
        Start-Sleep -Seconds 3
    }
}

# --- 3. Verificar que hay un movil valido por USB -----------
$devs = Get-Devices
$usb  = $devs | Where-Object { -not $_.IsTcp } | Select-Object -First 1

if (-not $usb) {
    Write-Host ''
    Write-Host '[ERROR] No se detecta ningun movil por USB.' -ForegroundColor Red
    Write-Host ''
    Write-Host '  Revisa estos puntos:'
    Write-Host '   1. El cable USB debe ser de DATOS, no solo de carga.'
    Write-Host '   2. Movil: Ajustes > Acerca del telefono > pulsar 7 veces'
    Write-Host '      "Numero de compilacion" para activar opciones de desarrollador.'
    Write-Host '   3. Opciones de desarrollador > Depuracion USB = ACTIVADO.'
    Write-Host '   4. Acepta el dialogo "Permitir depuracion USB" en el movil.'
    Write-Host '   5. Si no aparece, cambia de puerto USB o prueba otro cable.'
    Write-Host ''
    Read-Host '  Pulsa Enter para salir'
    exit 1
}

if ($usb.State -eq 'unauthorized') {
    Write-Host ''
    Write-Host '[ERROR] Movil detectado pero SIN AUTORIZAR.' -ForegroundColor Red
    Write-Host '  Desbloquea el movil y acepta "Permitir depuracion USB".' -ForegroundColor Yellow
    Write-Host ''
    Read-Host '  Pulsa Enter para salir'
    exit 1
}

if ($usb.State -eq 'offline') {
    Write-Host ''
    Write-Host '[ERROR] Movil en estado "offline".' -ForegroundColor Red
    Write-Host '  Desconecta y vuelve a enchufar el cable, o revoca y vuelve a' -ForegroundColor Yellow
    Write-Host '  aceptar la autorizacion de depuracion USB en el movil.' -ForegroundColor Yellow
    Write-Host ''
    Read-Host '  Pulsa Enter para salir'
    exit 1
}

# --- 4. Lanzar scrcpy forzado por USB (-d = select-usb) -----
Write-Host "[OK] Movil detectado por USB: $($usb.Serial)" -ForegroundColor Green
Write-Host '[INFO] Iniciando scrcpy...' -ForegroundColor Cyan
Write-Host ''

& $scrcpy -d @args
