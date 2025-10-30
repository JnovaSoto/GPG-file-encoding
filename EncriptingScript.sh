#!/usr/bin/env bash
# Juan David Nova

#-e -> Hace que si hay un error salga inmediatamente
#-u -> Error si no hay una variable definida
# -o -> Si un comando falla en pipeline, todo el pipeline falla
set -euo pipefail
#Manejar nombres con espacios
IFS=$'\n\t'
#Evitar bucles infinitos 
shopt -s nullglob

salir=0

#Funciones para las acciones
crear_carpeta() {

  #-r -> Raw Input, evita que / sea interpretado como un escape
  #-p -> Prompt, muestra un mensaje antes de leer
  read -rp "Nombre de la carpeta a crear: " carpeta
  #-z -> Verifica si la variable esta vacia o no definida (VERDADERO)
  if [ -z "$carpeta" ]; then
    echo "Nombre vacío. Cancelado."
    return
  fi
  #-p -> Parents, crea carpeta anidadas sin errores si ya existe
  mkdir -p -- "$carpeta" && echo "Carpeta '$carpeta' creada."
}

crear_archivo_prueba() {
  read -rp "Ruta/nombre del archivo a crear: " archivo
  if [ -z "$archivo" ]; then
    echo "Nombre vacío. Cancelado."
    return
  fi
  echo "Archivo de prueba - $(date)" > "$archivo"
  echo "Archivo '$archivo' creado con contenido de prueba."
}

verificar_contenido() {
  read -rp "Archivo a mostrar: " archivo
  #-e -> Si el directorio existe
  #! -> Negacion 
  if [ ! -e "$archivo" ]; then
    echo "El archivo no existe."
    return
  fi
  echo "---- contenido de $archivo ----"
  # Imprimir contenido del archivo
  #-- ->Importante ya que interpreta la entrada como arg, nunca como opcion
  cat -- "$archivo"
  echo "-------------------------------"
}

cifrar_aes256() {
  read -rp "Archivo a cifrar: " archivo
  #-f -> Verificar que es un archivo regular (no directorio,enlace,etc...)
  if [ ! -f "$archivo" ]; then
    echo "No existe el archivo."
    return
  fi
  #-s -> NO se puede leer lo que escribas
  # read -rsp "Contraseña para cifrar: " pass; 
  gpg --symmetric --cipher-algo AES256 "$archivo"
  echo "Archivo cifrado -> ${archivo}.enc"
}

eliminar_archivo() {
  read -rp "Archivo a eliminar: " archivo
  if [ -f "$archivo" ]; then

   #-i ->Interactivo, pide confirmacion 
    rm -i -- "$archivo" && echo "Archivo eliminado."
  else
    echo "No existe el archivo."
  fi
}

esta_cifrado() {
  read -rp "Archivo a comprobar: " archivo
  if [ ! -f "$archivo" ]; then
    echo "No existe el archivo."
    return
  fi
  cat -- "$archivo"
}

descifrar_archivo() {
  read -rp "Archivo .enc a descifrar: " archivo
  if [ ! -f "$archivo" ]; then
    echo "No existe el archivo."
    return
  fi
   gpg --pinentry-mode loopback --decrypt  "$archivo"

  echo "Archivo descifrado -> ${archivo}"
}

permiso_755() {
  read -rp "Archivo o carpeta para chmod 755: " objetivo
  if [ -e "$objetivo" ]; then
    chmod 755 -- "$objetivo" && echo "Permisos 755 aplicados a $objetivo rwx r-x"
  else
    echo "No existe $objetivo"
  fi
}

permiso_644() {
  read -rp "Archivo para chmod 644: " objetivo
  if [ -e "$objetivo" ]; then
    chmod 644 -- "$objetivo" && echo "Permisos 644 aplicados a $objetivo rw- r--"
  else
    echo "No existe $objetivo"
  fi
}

resetear_700() {
  read -rp "Archivo/carpeta para chmod 700: " objetivo
  if [ -e "$objetivo" ]; then
    chmod 700 -- "$objetivo" && echo "Permisos 700 aplicados a $objetivo rwx solo el dueño"
  else
    echo "No existe $objetivo"
  fi
}

verificar_permisos() {
  read -rp "Archivo o carpeta para ver permisos: " objetivo
  if [ -e "$objetivo" ]; then
    ls -ld -- "$objetivo"
  else
    echo "No existe $objetivo"
  fi
}

crear_usuario() {
  read -rp "Nombre del nuevo usuario: " usuario
  if [ -z "$usuario" ]; then
    echo "Nombre vacío. Cancelado."
    return
  fi
  # usamos adduser si está disponible (interactivo y seguro), si no, useradd
  if command -v adduser >/dev/null 2>&1; then
    sudo adduser "$usuario"
  else
    sudo useradd -m -s /bin/bash "$usuario" && sudo passwd "$usuario"
  fi
}

cambiar_usuario() {
  read -rp "Nombre del usuario al que cambiar (su - usuario): " usuario
  if [ -z "$usuario" ]; then
    echo "Nombre vacío. Cancelado."
    return
  fi
  exec su - "$usuario"
}

eliminar_usuario() {
  read -rp "Nombre del usuario a eliminar: " usuario
  if [ -z "$usuario" ]; then
    echo "Nombre vacío. Cancelado."
    return
  fi
  sudo deluser --remove-home "$usuario" || sudo userdel -r "$usuario"
  echo "Intentado eliminar usuario $usuario (si existía)."
}

verificar_usuarios() {
  read -rp "Usuario del sistema :" user
  id "$user"
}

eliminar_cache() {
  # Limpiar apt cache
  sudo apt-get clean && echo "Cache de apt limpiada."
  # Limpiar cache gpg  
  gpgconf --kill gpg-agent
}

# --- loop del menú ---
while [ "$salir" -eq 0 ]; do
  cat <<'MENU'
Elige qué quieres hacer
--------------------------------
1. Crear carpeta
2. Crear archivo de prueba
3. Verificar contenido
4. Cifrar archivo con AES256 (openssl)
5. Eliminar archivo
6. Demostrar si un archivo está cifrado (detecta "Salted__")
7. Descifrar archivo (.enc)
8. Acceso a archivo nivel 755
9. Acceso a archivo nivel 644
10. Resetear permisos 700
11. Verificar permisos
12. Crear un nuevo usuario
13. Cambiar usuario (su - usuario)
14. Eliminar usuario
15. Verificar usuarios
16. Eliminar cache (apt)
-------------------------------
20. SALIR
MENU

  read -rp "Opción: " eleccion

  # validar que eleccion sea entero
  if ! [[ "$eleccion" =~ ^[0-9]+$ ]]; then
    echo "Introduce un número válido."
    continue
  fi

  case "$eleccion" in
    1) crear_carpeta ;;
    2) crear_archivo_prueba ;;
    3) verificar_contenido ;;
    4) cifrar_aes256 ;;
    5) eliminar_archivo ;;
    6) esta_cifrado ;;
    7) descifrar_archivo ;;
    8) permiso_755 ;;
    9) permiso_644 ;;
    10) resetear_700 ;;
    11) verificar_permisos ;;
    12) crear_usuario ;;
    13) cambiar_usuario ;;
    14) eliminar_usuario ;;
    15) verificar_usuarios ;;
    16) eliminar_cache ;;
    20)
      echo "Saliendo..."
      salir=1
      ;;
    *)
      echo "Opción no válida."
      ;;
  esac

  echo
done

