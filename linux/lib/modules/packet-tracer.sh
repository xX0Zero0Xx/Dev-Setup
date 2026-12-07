#!/usr/bin/env bash

install_packet_tracer() {
    local download_dir="$HOME/Downloads"
    local candidate=""
    local deb_path=""
    local package_name

    if [ -d "$download_dir" ]; then
        candidate="$(find "$download_dir" -maxdepth 1 -type f \( -iname '*packettracer*.deb' -o -iname '*packet-tracer*.deb' \) -print -quit)"
    fi

    if [ -n "$candidate" ]; then
        read -r -p "Ruta del .deb de Packet Tracer [${candidate}]: " deb_path
        deb_path="${deb_path:-$candidate}"
    else
        read -r -p "Ruta del archivo .deb oficial de Packet Tracer: " deb_path
    fi

    if [ ! -f "$deb_path" ]; then
        log_error "No se encontró el archivo .deb: $deb_path"
        return 1
    fi

    package_name="$(dpkg-deb -f "$deb_path" Package 2>/dev/null)" || {
        log_error "El archivo indicado no es un paquete .deb válido"
        return 1
    }
    if [[ "${package_name,,}" != *packettracer* ]]; then
        log_error "El paquete '$package_name' no parece ser Cisco Packet Tracer"
        return 1
    fi

    if ! run_root_logged "Instalación del paquete Cisco Packet Tracer" dpkg -i "$deb_path"; then
        log_warning "Resolviendo dependencias pendientes de Packet Tracer..."
        run_root_logged "Resolver dependencias de Packet Tracer" apt-get install -f -y || return $?
    fi

    if apt_package_installed "$package_name"; then
        log_success "Cisco Packet Tracer está instalado"
    else
        log_error "No se pudo completar la instalación de Cisco Packet Tracer"
        return 1
    fi
}