# Laboratorio Corporativo de Active Directory y Mesa de Ayuda (Nivel 1)

Despliegue e implementación desde cero de una infraestructura corporativa Windows en red aislada, cubriendo administración de Active Directory (AD DS), Políticas de Grupo (GPO), permisos NTFS, automatización con PowerShell y resolución documentada de incidencias reales de Soporte TI Nivel 1.

## Arquitectura del Entorno

Entorno virtualizado en **Oracle VirtualBox** bajo una red interna aislada (`LAN_Empresa`) sin dependencia de red externa:

| Equipo | Sistema Operativo | Rol Principal | IP Estática | Dominio |
| :--- | :--- | :--- | :--- | :--- |
| `DC01` | Windows Server 2022 | Controlador de Dominio (AD DS, DNS, File Server) | `192.168.10.10/24` | `empresa.local` |
| `PC01` | Windows 10 Pro | Estación de trabajo cliente unida al dominio | `192.168.10.20/24` | `empresa.local` |

## Implementación Realizada

### 1. Estructura de Active Directory y Automatización
* **Unidades Organizativas (OUs):** `Sistemas`, `Ventas` y `Finanzas`.
* **Grupos de Seguridad:** `GRP_Sistemas`, `GRP_Ventas` y `GRP_Finanzas`.
* **Gestión de Usuarios:** Alta manual por interfaz gráfica (`cmendoza`, `atorres`, `lramirez`, `mrojas`) y aprovisionamiento automatizado vía PowerShell (`svargas`) mediante el script [`scripts/crear-usuario-ad.ps1`](scripts/crear-usuario-ad.ps1).

### 2. Servidor de Archivos y Aislamiento NTFS
* Estructura compartida en `C:\Empresa_Compartido` con subcarpetas departamentales (`Sistemas`, `Ventas`, `Finanzas`).
* Deshabilitación de herencia NTFS y aplicación del principio de mínimo privilegio: cada usuario solo accede a la carpeta de su grupo de seguridad (bloqueo verificado de acceso cruzado entre áreas).

### 3. Políticas de Grupo (GPO) y GPP
* **`GPO_Ventas_Bloquear_PanelControl`:** Vinculada a la OU `Ventas` para restringir el acceso al Panel de Control y Configuración.
* **`GPO_Mapear_Unidad_Departamental`:** Vinculada al dominio `empresa.local` usando *Group Policy Preferences* (Drive Maps) con **Item-Level Targeting** por grupo de seguridad y ejecución en contexto de usuario, montando automáticamente la unidad de red `Z:` según el área del usuario.
* **`Default Domain Policy`:** Configuración de directiva de seguridad con umbral de bloqueo en **3 intentos fallidos** (duración y restablecimiento de 30 minutos).

### 4. Resolución de Incidencias (Mesa de Ayuda Nivel 1)
Se simularon, auditaron y resolvieron 3 tickets operativos más un caso real de troubleshooting de GPO. El detalle paso a paso (síntoma, diagnóstico, comandos y solución) se encuentra en el **[Manual de Incidencias Nivel 1](docs/manual-incidencias-nivel1.md)**:
* **Ticket #01:** Cuenta bloqueada por intentos fallidos (auditoría de origen con **Visor de Eventos ID `4740`** y desbloqueo en AD).
* **Ticket #02:** Reactivación de cuenta deshabilitada y restablecimiento seguro de contraseña con cambio obligatorio al iniciar sesión (`Get-ADUser`).
* **Ticket #03:** Usuario nuevo sin unidad de red `Z:` por falta de pertenencia a grupo de seguridad (`whoami /groups`, `Add-ADGroupMember` y renovación de token Kerberos).
* **Caso de Troubleshooting:** Diagnóstico de fallo en mapeo GPP con `gpresult /scope:user /h` (código de error `0x80070035` por ruta UNC mal formada).

## Evidencias Destacadas

### Mapeo de Unidades por GPO (`Z:`) y Aislamiento NTFS
![Mapeo de unidades por GPO](evidencias/07-gpo-mapeo-unidades.png)
![Verificación de bloqueo NTFS en cliente](evidencias/08-pc01-verificacion-gpos-ntfs.png)

### Auditoría de Incidencias (Visor de Eventos y PowerShell)
![Auditoría de bloqueo Event ID 4740](evidencias/09-ticket1-evento-4740-bloqueo.png)
![Diagnóstico y asignación de grupos vía PowerShell](evidencias/11-ticket3-grupos-powershell.png)

## Competencias Técnicas Aplicadas
* Administración de Windows Server 2022, AD DS, DNS interno y unión de equipos a dominio.
* Diseño y depuración de GPO / GPP (`gpupdate`, `gpresult`, análisis de códigos de error).
* Seguridad de archivos NTFS y control de acceso basado en roles (RBAC con grupos).
* Diagnóstico de Nivel 1 con Visor de Eventos, CMD (`ping`, `nslookup`, `net use`, `whoami`) y PowerShell (`Get-ADUser`, `Add-ADGroupMember`, `Get-ADPrincipalGroupMembership`).