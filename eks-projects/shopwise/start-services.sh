#!/bin/bash
set -e

# -----------------------------
# Create necessary directory for PHP-FPM
# -----------------------------
mkdir -p /run/php-fpm

# -----------------------------
# Start PHP-FPM in foreground but redirect logs to stdout
# -----------------------------
php-fpm -F -R -O &

# -----------------------------
# Start Apache in foreground (stdout + stderr captured by ECS)
# -----------------------------
exec apache2-foreground

