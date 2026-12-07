#!/usr/bin/env bash

install_lemp_stack() {
    log_info "Instalando componentes LEMP: PHP-FPM, MariaDB y Nginx..."
    install_apt_package php-fpm php-mysql mariadb-server nginx
}