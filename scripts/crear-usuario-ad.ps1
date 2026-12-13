# Importar el modulo de Active Directory
Import-Module ActiveDirectory

# Definir contraseña segura para el laboratorio
$Clave = ConvertTo-SecureString "Empresa2026!" -AsPlainText -Force

# Crear el 5to usuario dentro de la OU Finanzas
New-ADUser `
    -Name "Sofía Vargas" `
    -GivenName "Sofía" `
    -Surname "Vargas" `
    -SamAccountName "svargas" `
    -UserPrincipalName "svargas@empresa.local" `
    -Path "OU=Finanzas,DC=empresa,DC=local" `
    -AccountPassword $Clave `
    -Enabled $true `
    -PasswordNeverExpires $true

# Agregar el usuario al grupo de seguridad de Finanzas
Add-ADGroupMember -Identity "GRP_Finanzas" -Members "svargas"

# Confirmar en pantalla que se creo correctamente
Get-ADUser -Identity "svargas" -Properties Department, MemberOf | Select-Object Name, SamAccountName, Enabled