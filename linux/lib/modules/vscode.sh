#!/usr/bin/env bash

install_vscode_application() {
    configure_apt_repository \
        "vscode" \
        "deb [arch=amd64,arm64,armhf signed-by=/usr/share/keyrings/vscode.gpg] https://packages.microsoft.com/repos/code stable main" \
        "https://packages.microsoft.com/keys/microsoft.asc" || return $?
    install_apt_package code
}