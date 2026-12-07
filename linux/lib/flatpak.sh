#!/usr/bin/env bash

FLATHUB_USER_URL="https://flathub.org/repo/flathub.flatpakrepo"

ensure_flatpak() {
    if ! command -v flatpak > /dev/null 2>&1; then
        log_info "Flatpak no está instalado; instalándolo desde APT..."
        install_apt_package flatpak || return $?
    fi

    if ! flatpak remote-list --user --columns=name 2>/dev/null | grep -qx 'flathub'; then
        run_logged "Añadir Flathub al usuario actual" flatpak remote-add --user --if-not-exists flathub "$FLATHUB_USER_URL" || return $?
    fi
}

install_flatpak_app() {
    local app_id="$1"

    ensure_flatpak || return $?
    if flatpak info --user "$app_id" > /dev/null 2>&1 || flatpak info --system "$app_id" > /dev/null 2>&1; then
        log_success "La aplicación Flatpak '$app_id' ya está instalada"
        return 0
    fi

    run_logged "Instalación Flatpak de $app_id" flatpak install --user --assumeyes flathub "$app_id" || return $?
    log_success "Aplicación Flatpak '$app_id' instalada correctamente"
}