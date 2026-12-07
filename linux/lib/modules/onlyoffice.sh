#!/usr/bin/env bash

install_onlyoffice() {
    configure_apt_repository \
        "onlyoffice" \
        "deb [signed-by=/usr/share/keyrings/onlyoffice.gpg] https://download.onlyoffice.com/repo/debian squeeze main" \
        "https://download.onlyoffice.com/GPG-KEY-ONLYOFFICE" || return $?
    install_apt_package onlyoffice-desktopeditors
}