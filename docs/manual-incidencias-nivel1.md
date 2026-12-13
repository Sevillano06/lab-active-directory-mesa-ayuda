# Manual de Resolución de Incidencias — Mesa de Ayuda Nivel 1

Registro técnico de tickets resueltos sobre el entorno `empresa.local` (`DC01` / `PC01`), siguiendo un flujo estándar: **Síntoma → Diagnóstico → Causa Raíz → Solución → Validación**.

---

## Ticket #01: Cuenta de usuario bloqueada (`Event ID 4740`)

* **Usuario afectado:** `atorres` (Ana Torres — Área de Ventas)
* **Síntoma reportado:** El usuario no puede iniciar sesión en `PC01` y recibe el mensaje *"La cuenta a la que se hace referencia está bloqueada y no se puede iniciar sesión"*.
* **Diagnóstico:**
  1. Se ingresa al **Visor de Eventos** (`eventvwr.msc`) en `DC01`.
  2. En **Registros de Windows → Seguridad**, se filtra por el **Evento ID `4740`** (*Se bloqueó una cuenta de usuario*).
  3. El evento confirma la cuenta `atorres` y señala como **Equipo de llamada:** `PC01`.
* **Causa raíz:** Se superó el umbral de 3 intentos fallidos configurado en la `Default Domain Policy` desde `PC01`.
* **Solución:** Desbloqueo de cuenta desde **Usuarios y equipos de Active Directory** (`dsa.msc`) → OU `Ventas` → Propiedades de `atorres` → pestaña **Cuenta** → marcar **Desbloquear cuenta** (equivalente en PowerShell: `Unlock-ADAccount -Identity atorres`).
* **Validación:** Inicio de sesión exitoso de `atorres` en `PC01` con acceso a su escritorio y unidad `Z:`.
* **Evidencia:**

![Evento 4740](../evidencias/09-ticket1-evento-4740-bloqueo.png)

---

## Ticket #02: Cuenta deshabilitada y restablecimiento de contraseña

* **Usuario afectado:** `mrojas` (María Rojas — Reincorporación tras licencia)
* **Síntoma reportado:** Al intentar entrar a `PC01`, Windows indica *"Tu cuenta se ha deshabilitado"* y la usuaria no recuerda su clave anterior.
* **Diagnóstico:** Se consulta el estado real de la cuenta en `DC01` mediante PowerShell para diferenciar entre bloqueo temporal y cuenta deshabilitada:

```powershell
Get-ADUser mrojas -Properties Enabled, LockedOut, PasswordExpired | Select-Object Name, SamAccountName, Enabled, LockedOut, PasswordExpired
```

El resultado devuelve `Enabled : False` y `LockedOut : False`.
* **Causa raíz:** Cuenta deshabilitada administrativamente por ausencia prolongada y pérdida de credenciales.
* **Solución:**
  1. En `dsa.msc`, clic derecho sobre `mrojas` → **Habilitar cuenta**.
  2. Clic derecho → **Restablecer contraseña...**, asignando una clave temporal y marcando **El usuario debe cambiar la contraseña en el siguiente inicio de sesión**.
* **Validación:** La usuaria ingresa con la clave temporal en `PC01`, Windows exige definir una contraseña personal y carga el escritorio correctamente.
* **Evidencia:**

![Habilitación y reset de contraseña](../evidencias/10-ticket2-habilitar-reset-password.png)

---

## Ticket #03: Usuario de nuevo ingreso sin unidad de red departamental (`Z:`)

* **Usuario afectado:** `svargas` (Usuario aprovisionado por script)
* **Síntoma reportado:** El usuario inicia sesión en el dominio, pero en **Este equipo** no se monta su unidad de red `Z:` y no tiene acceso a la carpeta de su área.
* **Diagnóstico:**
  1. En `PC01` se inspeccionan los grupos cargados en la sesión actual:

```cmd
whoami /groups | findstr /i GRP_
```

*Resultado:* Vacío (no tiene ningún grupo departamental asignado).

  2. En `DC01` se verifica su membresía en Active Directory:

```powershell
Get-ADPrincipalGroupMembership svargas | Select-Object Name
```

*Resultado:* Solo aparece `Usuarios del dominio`.
* **Causa raíz:** Alta incompleta (*onboarding*): la cuenta no fue añadida a su grupo de seguridad departamental (`GRP_*`), por lo que el filtro *Item-Level Targeting* de la GPO no se cumplía y NTFS denegaba el acceso.
* **Solución:**
  1. En `DC01` se agrega al grupo correspondiente vía PowerShell:

```powershell
Add-ADGroupMember -Identity GRP_Sistemas -Members svargas
```

  2. En `PC01` se actualizan directivas y se cierra sesión para renovar el **Access Token (Kerberos)**:

```cmd
gpupdate /force
logoff
```

* **Validación:** Al volver a iniciar sesión, `whoami /groups` muestra el grupo departamental y la unidad `Z:` aparece montada automáticamente en **Este equipo**.
* **Evidencia:**

![Corrección de grupos con PowerShell](../evidencias/11-ticket3-grupos-powershell.png)

---

## Caso Adicional de Troubleshooting: Error `0x80070035` en mapeo de unidad por GPO

* **Síntoma:** Tras aplicar `gpupdate /force` sin errores y validar manualmente el acceso con `net use Z: \\DC01\Empresa_Compartido\Ventas`, la directiva `GPO_Mapear_Unidad_Departamental` seguía sin montar la unidad `Z:` en `PC01`.
* **Diagnóstico:** Se generó un informe HTML de directivas a nivel de usuario en `PC01`:

```cmd
gpresult /scope:user /h "%USERPROFILE%\Desktop\gpo.html"
```

El reporte mostró que la GPO sí aplicaba al usuario, pero fallaba con el código **`0x80070035`** (*No se ha encontrado la ruta de acceso de la red*) debido a un error tipográfico en el campo *Ubicación* (`\\DC\Empresa_Compartido\\Ventas`).
* **Solución:** Se corrigió la ruta UNC en `gpmc.msc` a `\\DC01\Empresa_Compartido\Ventas` con acción **Reemplazar**, reconexión habilitada y ejecución en el contexto de seguridad del usuario.
* **Validación:** Tras ejecutar `gpupdate /force` y `logoff`, la unidad `Z:` se montó automáticamente al iniciar sesión.