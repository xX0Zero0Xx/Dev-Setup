#!/usr/bin/env bash

install_brave_origin() {
    configure_apt_repository \
        "brave-browser-origin" \
        "deb [signed-by=/usr/share/keyrings/brave-browser-origin.gpg] https://brave-browser-apt-origin.s3.brave.com/ stable main" \
        "https://brave-browser-apt-origin.s3.brave.com/brave-browser-archive-keyring.gpg" \
        binary || return $?
    install_apt_package brave-origin
}