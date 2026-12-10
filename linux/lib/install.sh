#!/usr/bin/env bash

APT_INDEX_UPDATED=0

run_root_logged() {
    local cmd_desc="$1"
    shift

    if [ "$EUID" -eq 0 ]; then
        run_logged "$cmd_desc" "$@"
    elif command -v sudo > /dev/null 2>&1; then
        run_logged "$cmd_desc" sudo "$@"
    else
        log_error "Se necesitan permisos de administrador para: $cmd_desc"
        return 1
    fi
}

ensure_apt_updated() {
    if [ "$APT_INDEX_UPDATED" -eq 0 ]; then
        run_root_logged "Actualización de índices apt" apt-get update -y || return $?
        APT_INDEX_UPDATED=1
    fi
}

apt_package_installed() {
    dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null | grep -qx 'installed'
}

install_apt_package() {
    local package
    local pending=()

    for package in "$@"; do
        if apt_package_installed "$package"; then
            log_success "El paquete '$package' ya está instalado"
        else
            pending+=("$package")
        fi
    done

    if [ "${#pending[@]}" -eq 0 ]; then
        return 0
    fi

    ensure_apt_updated || return $?
    run_root_logged "Instalación de paquetes: ${pending[*]}" apt-get install -y "${pending[@]}" || return $?
    for package in "${pending[@]}"; do
        log_success "Paquete '$package' instalado correctamente"
    done
}

configure_apt_repository() {
    local name="$1"
    local source_line="$2"
    local key_url="$3"
    local key_format="${4:-ascii}"
    local keyring_path="/usr/share/keyrings/${name}.gpg"
    local source_path="/etc/apt/sources.list.d/${name}.list"
    local temp_dir

    if [ -f "$keyring_path" ] && [ -f "$source_path" ]; then
        log_success "El repositorio $name ya está configurado"
        return 0
    fi

    temp_dir="$(mktemp -d)" || return 1
    if ! run_logged "Descarga de clave GPG de $name" curl -fsSL "$key_url" -o "$temp_dir/repository.key"; then
        rm -rf "$temp_dir"
        return 1
    fi

    if [ "$key_format" = "binary" ]; then
        cp "$temp_dir/repository.key" "$temp_dir/repository.gpg" || {
            rm -rf "$temp_dir"
            return 1
        }
    elif ! run_logged "Conversión de clave GPG de $name" gpg --dearmor --yes --output "$temp_dir/repository.gpg" "$temp_dir/repository.key"; then
        rm -rf "$temp_dir"
        return 1
    fi

    printf '%s\n' "$source_line" > "$temp_dir/repository.list" || {
        rm -rf "$temp_dir"
        return 1
    }
    run_root_logged "Instalación de clave GPG de $name" install -D -m 0644 "$temp_dir/repository.gpg" "$keyring_path" || {
        rm -rf "$temp_dir"
        return 1
    }
    run_root_logged "Configuración del repositorio $name" install -D -m 0644 "$temp_dir/repository.list" "$source_path" || {
        rm -rf "$temp_dir"
        return 1
    }
    rm -rf "$temp_dir"
    APT_INDEX_UPDATED=0
    ensure_apt_updated
}

install_apt_packages() {
    log_info "Actualizando índices de paquetes (apt update)..."
    run_logged "Actualización de índices apt" apt-get update -y

    log_info "Instalando paquetes base del sistema..."
    for pkg in "${SYSTEM_PACKAGES[@]}"; do
        if dpkg -l | grep -q "^ii  $pkg "; then
            log_success "El paquete '$pkg' ya está instalado"
        else
            log_info "Instalando $pkg..."
            run_logged "Instalación de paquete $pkg" apt-get install -y "$pkg"
            log_success "Paquete '$pkg' instalado correctamente"
        fi
    done
}

setup_php_repository() {
    log_info "Verificando repositorio PPA Ondřej Surý para PHP..."
    if ! grep -q "^deb.*ondrej/php" /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null; then
        log_info "Añadiendo repositorio ppa:ondrej/php..."
        run_logged "Añadir repositorio ppa:ondrej/php" add-apt-repository -y ppa:ondrej/php
        run_logged "Actualización tras añadir PPA PHP" apt-get update -y
        log_success "Repositorio de PHP añadido."
    else
        log_success "El repositorio ppa:ondrej/php ya está configurado"
    fi
}

install_php_packages() {
    log_info "Instalando PHP $PHP_REQUIRED_VERSION y sus extensiones..."
    for pkg in "${PHP_PACKAGES[@]}"; do
        if dpkg -l | grep -q "^ii  $pkg "; then
            log_success "El paquete '$pkg' ya está instalado."
        else
            log_info "Instalando $pkg..."
            run_logged "Instalación de paquete PHP $pkg" apt-get install -y "$pkg"
            log_success "Paquete '$pkg' instalado correctamente."
        fi
    done
}

setup_nodejs_repository() {
    local node_major="${NODE_REQUIRED_VERSION:-24}"
    log_info "Verificando repositorio NodeSource para Node.js ${node_major}.x..."
    if ! grep -qE "nodesource.*node_${node_major}\.x|node_${node_major}\.x.*nodesource" \
        /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null; then
        log_info "Configurando repositorio NodeSource (${node_major}.x)..."
        local setup_script="/tmp/nodesource_setup_${node_major}.sh"
        run_logged "Descarga del instalador NodeSource $node_major.x" \
            curl -fsSL "https://deb.nodesource.com/setup_${node_major}.x" -o "$setup_script" || return $?
        if ! run_logged "Ejecutar script NodeSource $node_major.x" bash "$setup_script"; then
            rm -f "$setup_script"
            return 1
        fi
        rm -f "$setup_script"
        log_success "Repositorio NodeSource configurado."
    else
        log_success "El repositorio NodeSource ya está configurado"
    fi
}

install_nodejs_packages() {
    local node_version=""
    local npm_version=""

    if command -v node > /dev/null 2>&1; then
        node_version="$(node -p 'process.versions.node' 2>/dev/null || true)"
    fi
    if command -v npm > /dev/null 2>&1; then
        npm_version="$(npm -v 2>/dev/null || true)"
    fi

    if [ -z "$node_version" ] || ! version_ge "$node_version" "$NODE_REQUIRED_VERSION"; then
        log_info "Instalando/actualizando Node.js a la versión mínima $NODE_REQUIRED_VERSION..."
        run_root_logged "Instalación de Node.js" apt-get install -y nodejs || return $?
        node_version="$(node -p 'process.versions.node' 2>/dev/null || true)"
        npm_version="$(npm -v 2>/dev/null || true)"
    fi

    if [ -z "$npm_version" ] || ! version_ge "$npm_version" "$NPM_REQUIRED_VERSION"; then
        if ! command -v npm > /dev/null 2>&1; then
            log_error "Node.js se instaló, pero el comando npm no está disponible"
            return 1
        fi
        log_info "Actualizando npm a la versión mínima $NPM_REQUIRED_VERSION..."
        run_logged "Actualización global de npm" npm install --global "npm@${NPM_REQUIRED_VERSION}" || return $?
        npm_version="$(npm -v 2>/dev/null || true)"
    fi

    if [ -z "$node_version" ] || ! version_ge "$node_version" "$NODE_REQUIRED_VERSION"; then
        log_error "Node.js instalado ($node_version) no cumple el mínimo $NODE_REQUIRED_VERSION"
        return 1
    fi
    if [ -z "$npm_version" ] || ! version_ge "$npm_version" "$NPM_REQUIRED_VERSION"; then
        log_error "npm instalado ($npm_version) no cumple el mínimo $NPM_REQUIRED_VERSION"
        return 1
    fi

    log_success "Node.js $node_version y npm $npm_version están instalados"
}

install_composer() {
    local installed_version=""
    local clean_version=""

    if command -v composer > /dev/null 2>&1; then
        installed_version="$(composer --version 2>/dev/null | awk '{print $3}' | head -n 1)"
        clean_version="$(printf '%s' "$installed_version" | grep -oE '[0-9]+(\.[0-9]+)*' | head -n 1)"
        if [ -n "$clean_version" ] && version_ge "$clean_version" "$COMPOSER_REQUIRED_VERSION"; then
            log_success "Composer $clean_version ya cumple el mínimo requerido"
            return 0
        fi
        log_warning "Composer instalado ($installed_version) no cumple el mínimo $COMPOSER_REQUIRED_VERSION"
    fi

    log_info "Instalando/actualizando Composer..."
    local temp_installer="/tmp/composer-setup.php"
    local expected_sig actual_sig

    if ! expected_sig="$(curl -fsSL https://composer.github.io/installer.sig)"; then
        log_error "No se pudo descargar la firma oficial del instalador de Composer"
        return 1
    fi
    if [[ ! "$expected_sig" =~ ^[[:xdigit:]]{96}$ ]]; then
        log_error "La firma descargada del instalador de Composer no tiene un formato válido"
        return 1
    fi
    if ! run_logged "Descarga del instalador de Composer" \
        curl -fsSL https://getcomposer.org/installer -o "$temp_installer"; then
        rm -f "$temp_installer"
        return 1
    fi

    actual_sig="$(php -r "echo hash_file('sha384', '$temp_installer');" 2>/dev/null || true)"
    if [ "$expected_sig" != "$actual_sig" ]; then
        log_error "Firma de verificación de Composer inválida."
        rm -f "$temp_installer"
        return 1
    fi

    if ! run_logged "Instalación de Composer binario" php "$temp_installer" --quiet --install-dir=/usr/local/bin --filename=composer; then
        rm -f "$temp_installer"
        return 1
    fi
    rm -f "$temp_installer"
    chmod +x /usr/local/bin/composer
    log_success "Composer instalado correctamente en /usr/local/bin/composer."
}