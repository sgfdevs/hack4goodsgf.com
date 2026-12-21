#!/usr/bin/env bash
set -eu

mkdir -p /var/www/html/wp-content/mu-plugins
cp /usr/src/wordpress/wp-content/mu-plugins/hack4good-*.php /var/www/html/wp-content/mu-plugins/

if [ "${1:-}" != apache2-foreground ]; then
    exec docker-entrypoint.sh "$@"
fi

docker-ensure-installed.sh

wp=(wp --url="${WORDPRESS_HOME:-http://localhost}" --skip-plugins --skip-themes)
if [ "$EUID" = 0 ]; then
    wp=(setpriv --reuid=www-data --regid=www-data --init-groups "${wp[@]}")
fi

if "${wp[@]}" core is-installed; then
    "${wp[@]}" core update-db
fi

exec "$@"
