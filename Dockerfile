FROM ghcr.io/php/pie:1.6.4-bin AS pie
FROM wordpress:cli-2.12.0-php8.5 AS wp-cli

FROM wordpress:7.1.3-php8.5-apache

ENV APACHE_MAX_REQUEST_WORKERS=6

ARG PHPREDIS_VERSION=6.3.0

RUN --mount=from=pie,source=/pie,target=/usr/local/bin/pie \
    --mount=type=tmpfs,target=/tmp/pie-home \
    set -eux; \
    HOME=/tmp/pie-home pie install --no-interaction --no-cache \
        "phpredis/phpredis:${PHPREDIS_VERSION}"; \
    test "$(php -r 'echo phpversion("redis");')" = "$PHPREDIS_VERSION"

RUN set -eux; \
    sed -ri 's/^Listen 80$/Listen 8080/' /etc/apache2/ports.conf; \
    sed -ri 's/<VirtualHost \*:80>/<VirtualHost *:8080>/' /etc/apache2/sites-available/000-default.conf; \
    grep -Fx 'Listen 8080' /etc/apache2/ports.conf; \
    grep -Fx '<VirtualHost *:8080>' /etc/apache2/sites-available/000-default.conf; \
    sed -ri \
      -e 's/^[[:space:]]*StartServers[[:space:]]+[0-9]+$/StartServers 2/' \
      -e 's/^[[:space:]]*MinSpareServers[[:space:]]+[0-9]+$/MinSpareServers 2/' \
      -e 's/^[[:space:]]*MaxSpareServers[[:space:]]+[0-9]+$/MaxSpareServers 2/' \
      -e 's/^[[:space:]]*MaxRequestWorkers[[:space:]]+[0-9]+$/MaxRequestWorkers ${APACHE_MAX_REQUEST_WORKERS}/' \
      /etc/apache2/mods-available/mpm_prefork.conf; \
    grep -Fx 'MaxRequestWorkers ${APACHE_MAX_REQUEST_WORKERS}' /etc/apache2/mods-available/mpm_prefork.conf; \
    apache2ctl -t

COPY wordpress.ini $PHP_INI_DIR/conf.d/wordpress.ini
COPY healthz.html /usr/src/wordpress/healthz.html
COPY --from=wp-cli /usr/local/bin/wp /usr/local/bin/wp
COPY mu-plugins/hack4good-smtp.php /usr/src/wordpress/wp-content/mu-plugins/hack4good-smtp.php
COPY docker-entrypoint-hack4good.sh /usr/local/bin/

EXPOSE 8080

ENTRYPOINT ["docker-entrypoint-hack4good.sh"]
CMD ["apache2-foreground"]
