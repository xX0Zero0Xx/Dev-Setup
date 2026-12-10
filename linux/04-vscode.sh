#!/usr/bin/env bash

set -e

# importar librerías
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/lib/common.sh"
source "$SCRIPT_DIR/lib/vscode.sh"

# validar que no se ejecute como root
if [ "$EUID" -eq 0 ]; then
    log_error "No ejecutes este script con sudo/root; las extensiones deben instalarse en tu perfil de usuario."
    exit 1
fi

echo "Configurando extensiones de VS Code"

install_vscode_extensions
configure_vscode_settings

log_success "¡Configuración de VS Code completada con éxito!"