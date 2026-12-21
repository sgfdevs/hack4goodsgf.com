<?php
/**
 * Plugin Name: Hack4Good Core Update Policy
 * Description: WordPress core is updated through container image releases.
 */

add_filter('map_meta_cap', static function (array $caps, string $cap): array {
    return $cap === 'update_core' ? ['do_not_allow'] : $caps;
}, PHP_INT_MAX, 2);

add_filter('auto_update_core', '__return_false', PHP_INT_MAX);
