#!/data/data/com.termux/files/usr/bin/bash

# === CONFIGURACIÓN PARCHADA ===
CACHE_DIR="$HOME/cachebug"
FILE="$CACHE_DIR/dominios.txt"
CICLOS=8
INTERVALO=2700
REINTENTOS=3
BUGCACHE="$HOME/.bugcache"
LIC_FILE="$CACHE_DIR/licencia.enc"
HOSTS_FILE="$CACHE_DIR/dominios.txt.enc"
API_URL="http://bug.oscar-rd.eu.org:81/api.php"
ENC_KEY="ClaveSecretaHardcoded123!"
DOMINIO_HOST="http://bug.oscar-rd.eu.org:81/dominios.txt"

# === COLORES ===
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# === FUNCIONES DE ENCRIPTACIÓN ===
encriptar() {
    echo -n "$1" | openssl enc -aes-256-cbc -a -salt -pass pass:"$ENC_KEY" 2>/dev/null
}

desencriptar() {
    echo -n "$1" | openssl enc -d -aes-256-cbc -a -salt -pass pass:"$ENC_KEY" 2>/dev/null
}

guardar_encriptado() {
    datos="$1"
    archivo="$2"
    encriptado=$(encriptar "$datos")
    echo "$encriptado" > "$archivo"
}

leer_encriptado() {
    archivo="$1"
    if [ -f "$archivo" ]; then
        contenido=$(cat "$archivo")
        desencriptar "$contenido"
    fi
}

# === GENERAR HWID ÚNICO DE 12 CARACTERES ===
generar_hwid() {
    CPU=$(getprop ro.hardware 2>/dev/null || echo "unknown")
    MODELO=$(getprop ro.product.model 2>/dev/null || echo "unknown")
    ARQ=$(uname -m 2>/dev/null || echo "unknown")
    echo -n "${CPU}${MODELO}${ARQ}" | sha256sum | cut -c1-12
}

# === VERIFICAR CONEXIÓN A INTERNET ===
verificar_internet() {
    if curl -s --max-time 5 https://google.com >/dev/null; then
        return 0
    else
        return 1
    fi
}

# === VALIDAR LICENCIA CON SERVIDOR ===
validar_licencia_online() {
    HWID="$1"
    
    respuesta=$(curl -s -G "$API_URL" \
        --data-urlencode "hwid=$HWID")
    
    status=$(echo "$respuesta" | grep -o '"status":"[^"]*"' | cut -d'"' -f4)
    expira=$(echo "$respuesta" | grep -o '"expira":"[^"]*"' | cut -d'"' -f4)
    motivo=$(echo "$respuesta" | grep -o '"motivo":"[^"]*"' | cut -d'"' -f4)
    
    if [ "$status" = "permitido" ]; then
        licencia_data="${HWID}|${expira}"
        guardar_encriptado "$licencia_data" "$LIC_FILE"
        echo "$expira"
        return 0
    else
        echo "$motivo"
        return 1
    fi
}

# === CARGAR LICENCIA DESDE CACHÉ ===
cargar_licencia_cache() {
    if [ -f "$LIC_FILE" ]; then
        licencia_data=$(leer_encriptado "$LIC_FILE")
        IFS='|' read -ra partes <<< "$licencia_data"
        
        if [ "${#partes[@]}" -eq 2 ]; then
            HWID_CACHE="${partes[0]}"
            EXPIRA="${partes[1]}"
            
            fecha_actual=$(date +%s)
            fecha_expiracion=$(date -d "$EXPIRA" +%s 2>/dev/null)
            
            if [[ "$fecha_expiracion" =~ ^[0-9]+$ ]] && [ "$fecha_expiracion" -gt "$fecha_actual" ]; then
                echo "$EXPIRA"
                return 0
            fi
        fi
    fi
    return 1
}

# === VERIFICAR LICENCIA (MEJORADA) ===
verificar_licencia() {
    HWID=$(generar_hwid)
    
    # Primero intentar con licencia offline
    if cargar_licencia_cache; then
        LIC_EXPIRA="$resultado"
        echo -e "${GREEN}[✔] Licencia offline válida hasta: $LIC_EXPIRA${NC}"
        return 0
    fi
    
    # Si hay internet, validar online
    if verificar_internet; then
        echo -e "${YELLOW}[*] Validando licencia en servidor...${NC}"
        resultado=$(validar_licencia_online "$HWID")
        
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}[✔] Licencia válida hasta: $resultado ${NC}"
            LIC_EXPIRA="$resultado"
            return 0
        else
            echo -e "${RED}[✘] Error: $resultado${NC}"
            return 1
        fi
    fi
    
    echo -e "${YELLOW}[!] Sin conexión - Usando licencia offline${NC}"
    return 0
}

# === DESCARGAR ARCHIVO DE HOSTS ===
descargar_hosts() {
    echo -e "${YELLOW}[*] Descargando archivo de hosts...${NC}"
    if curl -s -o "$FILE" "$DOMINIO_HOST"; then
        guardar_encriptado "$(cat "$FILE")" "$HOSTS_FILE"
        echo -e "${GREEN}[✔] Archivo descargado y guardado en caché${NC}"
        return 0
    else
        echo -e "${RED}[✘] Error al descargar el archivo${NC}"
        return 1
    fi
}

# === CARGAR ARCHIVO DE HOSTS DESDE CACHÉ ===
cargar_hosts_cache() {
    if [ -f "$HOSTs_FILE" ]; then
        contenido=$(leer_encriptado "$HOSTs_FILE")
        echo "$contenido" > "$FILE"
        echo -e "${GREEN}[✔] Archivo cargado${NC}"
        return 0
    fi
    return 1
}

# === ELIMINAR TODO EN CASO DE LICENCIA INVÁLIDA ===
eliminar_todo() {
    echo -e "${RED}[✘] Eliminando todos los datos y saliendo...${NC}"
    rm -rf "$CACHE_DIR"
    exit 1
}

# === BANNER MEJORADO ===
banner() {
    clear
    echo -e "${GREEN}╔════════════════════════════════════════════╗"
    echo -e "║             🔥 NET FREE RD 🔥              ║"
    echo -e "║             t.me/freenet_rd                ║"
    echo -e "╚════════════════════════════════════════════╝"
    echo -e "${YELLOW} @Gliranzo - @kick946 - @chipox43 - @Dxxlvy17 ${NC}"

    # Obtener información del sistema
    CPU=$(getprop ro.hardware 2>/dev/null)
    MARCA=$(getprop ro.product.brand 2>/dev/null)
    MODELO=$(getprop ro.product.model 2>/dev/null)
    ANDROID=$(getprop ro.build.version.release 2>/dev/null)
    ARQ=$(uname -m 2>/dev/null)
    HWID=$(generar_hwid)

    # Licencia text
    if [ -n "$LIC_EXPIRA" ]; then
        lic_display="${GREEN}Válida hasta: $LIC_EXPIRA${NC}"
        lic_clean="Válida hasta: $LIC_EXPIRA"
    else
        lic_display="${RED}NO VALIDADA${NC}"
        lic_clean="NO VALIDADA"
    fi

    # Calcular longitud máxima para alineación
    max_label=15
    lines=(
        "🧠 CPU          : ${CPU:-Desconocido}"
        "🏷  Marca        : ${MARCA:-Desconocido}"
        "📦 Modelo       : ${MODELO:-Desconocido}"
        "🤖 Android      : ${ANDROID:-Desconocido}"
        "🧬 Arquitectura : ${ARQ:-Desconocido}"
        "🔑 HWID         : $HWID"
        "📜 Licencia     : $lic_clean"
    )

    # Imprimir el cuadro de información
    echo -e "${BLUE}╔════════════════════════════════════════════╗"

    for line in "${lines[@]}"; do
        # Eliminar códigos de color para calcular longitud
        clean_line=$(echo -e "$line" | sed -r "s/\x1B\[[0-9;]*[mGK]//g")
        clean_length=${#clean_line}
        padding=$((42 - clean_length))
        printf "${BLUE}║${NC}  %s%${padding}s${BLUE}║${NC}\n" "$line" " "
    done

    echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
    echo
}

# === INSTALAR DEPENDENCIAS ===
instalar_dependencias() {
    if [ -f "$BUGCACHE" ]; then
        return
    fi

    echo -e "${YELLOW}[*] Verificando dependencias...${NC}"
    
    DEPENDENCIAS=(curl openssl)
    FALTAN=()
    
    for dep in "${DEPENDENCIAS[@]}"; do
        command -v "$dep" >/dev/null 2>&1 || FALTAN+=("$dep")
    done

    if [ ${#FALTAN[@]} -eq 0 ]; then
        touch "$BUGCACHE"
        return
    fi

    echo -e "${YELLOW}[*] Instalando dependencias necesarias...${NC}"
    pkg update -y >/dev/null 2>&1
    pkg install -y "${FALTAN[@]}" >/dev/null 2>&1
    
    if [ $? -ne 0 ]; then
        echo -e "${RED}[✘] Error al instalar dependencias${NC}"
        exit 1
    fi

    touch "$BUGCACHE"
}

# === OBTENER LICENCIA ===
obtener_licencia() {
    banner
    echo -e "${YELLOW}============================================"
    echo -e " Se requiere licencia para usar este software"
    echo -e " Envía tu HWID al administrador para acceso"
    echo -e " HWID: ${HWID}"
    echo -e "============================================${NC}"
    echo
    
    while true; do
        if verificar_internet; then
            if verificar_licencia; then
                return
            fi
        else
            echo -e "${YELLOW}[!] Esperando conexión a internet para validar licencia...${NC}"
        fi
        sleep 30
    done
}

# === DOMINIOS CLAVE ===
DOMINIOS_CLAVE=(
"web.claro.gameloftstore.com"
"do.portal.shop"
"web.claro.gameloftstore.com"
"omicron.banreservas.com:5443"
"miclaroempresas.claro.com.do"
"contenedor.smapps.mx"
"apk.ctn.smapps.mx"
"claro.clubapps.com.do"
"clarovr.com"
)

# === FUNCIÓN PARA TOCAR UN DOMINIO (CORREGIDA) ===
tocar_dominio() {
    local host="$1"

    {
        curl -s -I -m 2 "http://$host" -H "User-Agent: Mozilla" >/dev/null 2>&1
        curl -s -I -m 2 "https://$host" -H "User-Agent: Mozilla" >/dev/null 2>&1
    } 2>/dev/null &

    {
        {
            printf "CONNECT google.com:443 HTTP/1.1\r\n" 2>/dev/null
            printf "Host: google.com\r\n" 2>/dev/null
            printf "User-Agent: curl/7.68.0\r\n" 2>/dev/null
            printf "Proxy-Connection: Keep-Alive\r\n\r\n" 2>/dev/null
            sleep 1
        } | nc -w 1 "$host" 443 >/dev/null 2>&1
    } 2>/dev/null &

    nc -z -w1 "$host" 80 >/dev/null 2>&1 &
    nc -z -w1 "$host" 443 >/dev/null 2>&1 &
    { echo "ping" | nc -u -w1 "$host" 80 >/dev/null 2>&1; } 2>/dev/null &
    { echo "ping" | nc -u -w1 "$host" 443 >/dev/null 2>&1; } 2>/dev/null &
}

# === ACTUALIZAR LICENCIA SI ES POSIBLE ===
intentar_actualizar_licencia() {
    if verificar_internet; then
        echo -e "${YELLOW}[*] Actualizando estado de licencia...${NC}"
        HWID=$(generar_hwid)
        resultado=$(validar_licencia_online "$HWID")
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}[✔] Licencia actualizada: $resultado${NC}"
        else
            echo -e "${YELLOW}[!] Estado de licencia sigue vigente${NC}"
        fi
    fi
}

# === ACTIVAR INTERNET SI NO HAY CONEXIÓN ===
activar_internet() {
    echo -e "${RED}📡 Red bloqueada. Intentando desbloquear...${NC}"
    echo -e "${YELLOW}=============================================${NC}"

    for intento in $(seq 1 "$REINTENTOS"); do
        echo -e "${YELLOW}🔁 Intento $intento de $REINTENTOS${NC}"
        for ciclo in $(seq 1 "$CICLOS"); do
            echo -e "${BLUE}🔄 Ciclo $ciclo/$CICLOS${NC}"
            for host in "${ALL_DOMAINS[@]}"; do
                tocar_dominio "$host"
                sleep 0.2
            done
            sleep 2

            if curl -s --max-time 4 https://google.com | grep -q "html"; then
                echo -e "${GREEN}✅ Desbloqueada en el ciclo $ciclo. ¡Internet activo!${NC}"
                echo -e "${YELLOW}=============================================${NC}"
                
                # Intentar actualizar licencia ahora que hay conexión
                intentar_actualizar_licencia
                return
            fi
        done
        echo -e "${RED}✘ Aún bloqueado. Reintentando...${NC}"
        sleep 5
    done

    echo -e "${RED}[✘] No se logró desbloquear. Intenta modo avión y vuelve a correr.${NC}"
}

# === LOOP PRINCIPAL ===
main_loop() {
    while true; do
        echo -e "${BLUE}🔍 Verificando si hay internet...${NC}"
        if curl -s --max-time 5 https://google.com | grep -q "html"; then
            echo -e "${GREEN}✔ Internet activo.${NC}"
            
            # Validar licencia solo si hay conexión
            if ! verificar_licencia; then
                eliminar_todo
            fi
            
            # Mantener conexión
            while true; do
                echo -e "${YELLOW}📡 Monitoreando red...${NC}"
                if ! curl -s --max-time 2 https://google.com | grep -q "html"; then
                    echo -e "${RED}✘ Conexión perdida. Intentando ciclos...${NC}"
                    break
                fi
                sleep 150
            done
        else
            activar_internet
        fi
    done
}

# === INICIO DEL SCRIPT ===

# Crear directorio de caché
mkdir -p "$CACHE_DIR"

# Paso 1: Instalar dependencias
instalar_dependencias

# Generar HWID
HWID=$(generar_hwid)

# Paso 2: Verificar licencia
if ! verificar_licencia; then
    obtener_licencia
fi

# Paso 3: Obtener archivo de hosts
if [ ! -f "$FILE" ]; then
    if ! cargar_hosts_cache; then
        if verificar_internet; then
            if ! descargar_hosts; then
                echo -e "${RED}[✘] Error: No se pudo obtener el archivo.${NC}"
                eliminar_todo
            fi
        else
            echo -e "${YELLOW}[!] Sin conexión para descargar hosts.${NC}"
        fi
    fi
fi

# Preparar dominios únicos
ALL_DOMAINS=()
if [ -f "$FILE" ]; then
    while read -r host; do
        host=$(echo "$host" | tr -d '\r' | xargs)
        [[ -n "$host" ]] && ALL_DOMAINS+=("$host")
    done < "$FILE"
fi

# Añadir dominios clave si no están presentes
for extra in "${DOMINIOS_CLAVE[@]}"; do
    if ! printf '%s\n' "${ALL_DOMAINS[@]}" | grep -qx "$extra"; then
        ALL_DOMAINS+=("$extra")
    fi
done

# Mostrar banner
banner

# Iniciar loop principal
main_loop