#!/usr/bin/env bash

APPLICATIONS_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APPLICATIONS_MODULE_DIR="$APPLICATIONS_LIB_DIR/modules"

source "$APPLICATIONS_LIB_DIR/install.sh"
source "$APPLICATIONS_LIB_DIR/flatpak.sh"
load_config
source "$APPLICATIONS_MODULE_DIR/brave-origin.sh"
source "$APPLICATIONS_MODULE_DIR/vscode.sh"
source "$APPLICATIONS_MODULE_DIR/onlyoffice.sh"
source "$APPLICATIONS_MODULE_DIR/gnome-boxes.sh"
source "$APPLICATIONS_MODULE_DIR/packet-tracer.sh"
source "$APPLICATIONS_MODULE_DIR/minecraft-bedrock-launcher.sh"
source "$APPLICATIONS_MODULE_DIR/teams-for-linux.sh"
source "$APPLICATIONS_MODULE_DIR/zapzap.sh"
source "$APPLICATIONS_MODULE_DIR/juk.sh"
source "$APPLICATIONS_MODULE_DIR/mariadb.sh"
source "$APPLICATIONS_MODULE_DIR/nginx.sh"
source "$APPLICATIONS_MODULE_DIR/apache2.sh"
source "$APPLICATIONS_MODULE_DIR/lemp.sh"

APPLICATION_IDS=(
    "brave-origin"
    "vscode"
    "onlyoffice"
    "gnome-boxes"
    "packet-tracer"
    "minecraft-bedrock-launcher"
    "teams-for-linux"
    "zapzap"
    "juk"
    "mariadb"
    "nginx"
    "apache2"
    "lemp"
)

APPLICATION_LABELS=(
    "Brave Origin (brave-origin)"
    "Visual Studio Code"
    "ONLYOFFICE Desktop Editors"
    "GNOME Boxes"
    "Cisco Packet Tracer (.deb oficial)"
    "Minecraft Bedrock Launcher (Flatpak)"
    "Microsoft Teams (Flatpak)"
    "ZapZap / WhatsApp (Flatpak)"
    "Juk (Flatpak)"
    "MariaDB"
    "Nginx"
    "Apache2"
    "Stack LEMP (PHP-FPM + MariaDB + Nginx)"
)

APPLICATION_INSTALLERS=(
    "install_brave_origin"
    "install_vscode_application"
    "install_onlyoffice"
    "install_gnome_boxes"
    "install_packet_tracer"
    "install_minecraft_bedrock_launcher"
    "install_teams_for_linux"
    "install_zapzap"
    "install_juk"
    "install_mariadb"
    "install_nginx"
    "install_apache2"
    "install_lemp_stack"
)

run_additional_applications() {
    local -a selected=()
    local -a choices=()
    local selection choice index selected_count=0 failed_count=0

    for ((index = 0; index < ${#APPLICATION_IDS[@]}; index++)); do
        selected[index]=0
    done

    while true; do
        echo "Aplicaciones adicionales (escribe números separados por coma para alternar):"
        for ((index = 0; index < ${#APPLICATION_IDS[@]}; index++)); do
            if [ "${selected[index]}" -eq 1 ]; then
                printf '  [%s] %2d) %s\n' 'x' "$((index + 1))" "${APPLICATION_LABELS[index]}"
            else
                printf '  [ ] %2d) %s\n' "$((index + 1))" "${APPLICATION_LABELS[index]}"
            fi
        done
        read -r -p "Selección [a=todo, i=instalar, q=cancelar]: " selection

        case "${selection,,}" in
            a|all)
                for ((index = 0; index < ${#APPLICATION_IDS[@]}; index++)); do
                    selected[index]=1
                done
                ;;
            i|install|0)
                break
                ;;
            q|quit|salir)
                log_info "Selección de aplicaciones cancelada."
                return 0
                ;;
            *)
                IFS=',' read -r -a choices <<< "$selection"
                for choice in "${choices[@]}"; do
                    choice="${choice//[[:space:]]/}"
                    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#APPLICATION_IDS[@]}" ]; then
                        index=$((choice - 1))
                        selected[index]=$((1 - selected[index]))
                    else
                        log_warning "Selección ignorada: '$choice'"
                    fi
                done
                ;;
        esac
        echo ""
    done

    for ((index = 0; index < ${#APPLICATION_IDS[@]}; index++)); do
        if [ "${selected[index]}" -eq 1 ]; then
            selected_count=$((selected_count + 1))
            log_info "Instalando ${APPLICATION_LABELS[index]}..."
            if "${APPLICATION_INSTALLERS[index]}"; then
                log_success "${APPLICATION_LABELS[index]} completado"
            else
                failed_count=$((failed_count + 1))
                log_error "Falló la instalación de ${APPLICATION_LABELS[index]}; continúa con la siguiente aplicación"
            fi
        fi
    done

    if [ "$selected_count" -eq 0 ]; then
        log_info "No se seleccionaron aplicaciones."
    elif [ "$failed_count" -gt 0 ]; then
        log_warning "Instalaciones completadas con $failed_count error(es) de $selected_count aplicación(es)."
        return 1
    else
        log_success "Todas las aplicaciones seleccionadas están instaladas."
    fi
}