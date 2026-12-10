#!/usr/bin/env bash

install_lemp_stack() {
    log_info "Instalando componentes LEMP: PHP-FPM, MariaDB y Nginx..."
    install_apt_package "php${PHP_REQUIRED_VERSION}-fpm" "php${PHP_REQUIRED_VERSION}-mysql" mariadb-server nginx
}