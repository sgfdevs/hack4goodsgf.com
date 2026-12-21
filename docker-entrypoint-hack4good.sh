#!/bin/sh
set -eu

mkdir -p /var/www/html/wp-content/mu-plugins
cp /usr/src/wordpress/wp-content/mu-plugins/hack4good-*.php \
    /var/www/html/wp-content/mu-plugins/

if [ "${1:-}" = "apache2-foreground" ]; then
    docker-ensure-installed.sh

    if wp core is-installed; then
        wp --skip-plugins --skip-themes core update-db
    fi

    exec "$@"
fi

exec docker-entrypoint.sh "$@"
