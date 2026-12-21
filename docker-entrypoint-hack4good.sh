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

# Use the same install mode as `wp core update-db` so fresh sites can reach PostSync.
"${wp[@]}" --exec='define("WP_INSTALLING", true);' eval '
    global $wp_db_version;
    if (!is_blog_installed()) {
        return;
    }

    require_once ABSPATH . "wp-admin/includes/upgrade.php";
    $current = __get_option("db_version"); // Read MySQL, not Redis.
    if (!$current || $current > $wp_db_version) {
        WP_CLI::error("Refusing WordPress schema change: database=$current image=$wp_db_version");
    }

    WP_CLI::runcommand("core update-db", ["launch" => false]);
    if ((int) __get_option("db_version") !== $wp_db_version) {
        WP_CLI::error("WordPress schema did not reach $wp_db_version");
    }
'

exec "$@"
