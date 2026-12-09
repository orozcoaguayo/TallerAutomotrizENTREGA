# Configuración e Instalación — NexaSoft

## 1. Requisitos del sistema

- **Sistema operativo:** Windows 10 / 11 o Windows Server 2019+.
- **SDK / Runtime:** .NET 8 SDK (compatible con compilación desde SDK .NET 8/10 hacia `net8.0`).
- **Base de datos:** SQL Server 2019 o superior (Express, Developer o Standard) con la base existente **`TallerAutomotrizDB`** (100 tablas).
- **Navegador web:** Chrome, Edge o Firefox actualizado.

## 2. Arquitectura de la solución

```text
TallerAutomotriz.sln
├── src/
│   ├── TallerAutomotriz.Domain          # 100 entidades EF Core Database First
│   ├── TallerAutomotriz.Application     # DTOs, interfaces, validadores, PasswordHasher
│   ├── TallerAutomotriz.Infrastructure  # DbContext, 19 servicios, Data Protection, RBAC
│   └── TallerAutomotriz.API             # 22 controladores REST, middleware, frontend wwwroot/
├── tests/
│   └── TallerAutomotriz.Tests           # 62 pruebas automatizadas (unitarias e integración)
├── database/
│   └── crear_copia_pruebas.sql          # Copia segura COPY_ONLY para TallerAutomotrizDB_Pruebas
└── docs/                                # Documentación técnica y de usuario
```

## 3. Instalación y compilación

Desde la raíz del proyecto:

```powershell
dotnet restore TallerAutomotriz.sln
dotnet build TallerAutomotriz.sln --configuration Release
```

> **Nota para Windows con conflicto de PATH:** Si existe un ejecutable/archivo `dotnet` en `C:\Windows\System32`, invoque explícitamente `"C:\Program Files\dotnet\dotnet.exe"`.

## 4. Configuración del token de inicialización (`SetupToken`)

Nunca escriba el token en `appsettings.json` ni lo suba al repositorio. Configúrelo mediante User Secrets (desarrollo) o variable de entorno (producción):

### Desarrollo (User Secrets)
```powershell
cd src\TallerAutomotriz.API
dotnet user-secrets init
dotnet user-secrets set "TallerAutomotriz:SetupToken" "<TOKEN-ALEATORIO-SEGURO>"
```

### Producción / Red local (Variable de entorno)
```powershell
$env:ASPNETCORE_ENVIRONMENT = "Production"
$env:TallerAutomotriz__SetupToken = "<TOKEN-ALEATORIO-SEGURO>"
```

## 5. Ejecución local y en red (LAN)

### Ejecución local (desarrollo)
```powershell
dotnet run --project src\TallerAutomotriz.API
```
Abra `https://localhost:7292` (o la URL mostrada en consola).

### Ejecución en otra computadora de la red (sin depender de `localhost`)
1. Configure un certificado HTTPS válido para el nombre o IP del servidor en la red local.
2. Defina las URLs de escucha y, si se consume desde otro origen, `TallerAutomotriz__AllowedOrigins`:
   ```powershell
   $env:ASPNETCORE_ENVIRONMENT = "Production"
   $env:ASPNETCORE_URLS = "https://0.0.0.0:7292"
   $env:TallerAutomotriz__AllowedOrigins__0 = "https://servidor-taller.local:7292"
   dotnet run --project src\TallerAutomotriz.API --configuration Release --no-launch-profile
   ```
3. Abra el puerto TCP `7292` en el firewall de Windows para la red privada del taller.

## 6. Creación inicial del administrador (una sola vez)

Con la aplicación en ejecución y `SetupToken` configurado, ejecute una única solicitud:

```powershell
$headers = @{ "X-Setup-Token" = "<TOKEN-ALEATORIO-SEGURO>" }
$body = @{ username = "admin_taller"; password = "<ContrasenaSegura123!>" } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri "https://localhost:7292/api/setup/admin" -Headers $headers -Body $body -ContentType "application/json"
```

- Respuesta `201 Created`: administrador creado en SQL Server con rol `Administrador` y todos los permisos base.
- Si ya existe un administrador en SQL Server, responde `409 Conflict` sin duplicar cuentas ni sobrescribir contraseñas.
- Tras crear el administrador inicial, elimine la variable `TallerAutomotriz__SetupToken` o bórrela de User Secrets.
