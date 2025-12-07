# Use PHP + Apache base image (stable, includes Debian-based package manager)
FROM php:8.2-apache

# -----------------------------
# Environment variables
# -----------------------------
ENV TERM=xterm \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

ARG GITHUB_USERNAME
ARG REPOSITORY_NAME
ARG APPLICATION_CODE_FILE_NAME
ARG RDS_ENDPOINT
ARG RDS_DB_NAME
ARG RDS_DB_USERNAME
ARG DOMAIN_NAME

ENV GITHUB_USERNAME=$GITHUB_USERNAME
ENV REPOSITORY_NAME=$REPOSITORY_NAME
ENV APPLICATION_CODE_FILE_NAME=$APPLICATION_CODE_FILE_NAME
ENV RDS_ENDPOINT=$RDS_ENDPOINT
ENV RDS_DB_NAME=$RDS_DB_NAME
ENV RDS_DB_USERNAME=$RDS_DB_USERNAME
ENV DOMAIN_NAME=$DOMAIN_NAME

# -----------------------------
# Install system dependencies (FIXED: Added GD and Calendar dependencies)
# -----------------------------
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    curl \
    git-lfs \
    zip \
    libzip-dev \
    libpng-dev \
    libjpeg-dev \
    nano \
    # Added libraries required for PHP extensions
    libfreetype6-dev \
    libicu-dev \
    # Install PHP extensions required by Laravel (NOW INCLUDES GD and CALENDAR)
    && docker-php-ext-install pdo pdo_mysql zip exif pcntl gd calendar \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------
# Enable Apache mod_rewrite
# -----------------------------
RUN a2enmod rewrite

# -----------------------------
# Set Laravel DocumentRoot
# -----------------------------
RUN sed -i 's|DocumentRoot /var/www/html|DocumentRoot /var/www/html/public|' /etc/apache2/sites-available/000-default.conf

# -----------------------------
# Set working directory
# -----------------------------
WORKDIR /var/www/html

# -----------------------------
# Unzip application code (FIXED: Added explicit COPY to prevent file not found error)
# -----------------------------
COPY ${APPLICATION_CODE_FILE_NAME}.zip . 

RUN unzip ${APPLICATION_CODE_FILE_NAME}.zip && \
    cp -R ${APPLICATION_CODE_FILE_NAME}/. /var/www/html/ && \
    rm -rf ${APPLICATION_CODE_FILE_NAME} ${APPLICATION_CODE_FILE_NAME}.zip

# -----------------------------
# CRITICAL FIX: Install Composer and PHP Dependencies
# -----------------------------
# This step was failing due to missing extensions; it should now succeed.
RUN curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer && \
    composer install --no-dev --optimize-autoloader

# -----------------------------
# Ensure base .env file exists for sed to work
# -----------------------------
RUN cp .env.example .env

# -----------------------------
# Laravel permissions
# -----------------------------
RUN chown -R www-data:www-data /var/www/html && \
    find /var/www/html -type d -exec chmod 755 {} + && \
    find /var/www/html -type f -exec chmod 644 {} + && \
    chmod -R 777 /var/www/html/storage /var/www/html/bootstrap/cache

# -----------------------------
# Update .env with BuildKit secret & Generate App Key
# -----------------------------
RUN --mount=type=secret,id=rds_db_password \
    RDS_DB_PASSWORD=$(cat /run/secrets/rds_db_password) && \
    sed -i "/^APP_URL=/ s|=.*$|=https://${DOMAIN_NAME}/|" .env && \
    sed -i "/^DB_HOST=/ s|=.*$|=${RDS_ENDPOINT}|" .env && \
    sed -i "/^DB_DATABASE=/ s|=.*$|=${RDS_DB_NAME}|" .env && \
    sed -i "/^DB_USERNAME=/ s|=.*$|=${RDS_DB_USERNAME}|" .env && \
    sed -i "/^DB_PASSWORD=/ s|=.*$|=${RDS_DB_PASSWORD}|" .env && \
    # CRITICAL: Generate Laravel application key
    php artisan key:generate

# -----------------------------
# Replace AppServiceProvider.php
# -----------------------------
COPY AppServiceProvider.php app/Providers/AppServiceProvider.php

# -----------------------------
# Copy and configure start-services script
# -----------------------------
COPY start-services.sh /usr/local/bin/start-services.sh
RUN chmod +x /usr/local/bin/start-services.sh && sed -i 's/\r$//' /usr/local/bin/start-services.sh

# -----------------------------
# Expose HTTP port
# -----------------------------
EXPOSE 80

# -----------------------------
# Start Apache + PHP-FPM
# -----------------------------
CMD ["/usr/local/bin/start-services.sh"]