<?php

use CodeIgniter\Router\RouteCollection;

/**
 * @var RouteCollection $routes
 */
$routes->get('/', 'Home::index');
$routes->get('panduan', 'Home::panduan');
$routes->get('lupa-password', 'PasswordController::forgotForm');
$routes->get('reset-password', 'PasswordController::resetForm');

// Spesifikasi OpenAPI (publik).
$routes->get('docs', 'DocsController::index');

// Preflight CORS: OPTIONS apa pun dikembalikan 204 oleh CorsFilter (global),
// jadi cukup sediakan route catch-all agar OPTIONS selalu match.
$routes->options('(.+)', static function () {
    return service('response')->setStatusCode(204);
});

// ---------------------------------------------------------------------------
// REST API v1
// ---------------------------------------------------------------------------
$routes->group('api/v1', static function (RouteCollection $routes): void {
    // Publik (throttle, tanpa JWT).
    $routes->post('auth/register', 'Api\V1\AuthController::register', ['filter' => 'throttle']);
    $routes->post('auth/login', 'Api\V1\AuthController::login', ['filter' => 'throttle']);
    $routes->post('auth/refresh', 'Api\V1\AuthController::refresh', ['filter' => 'throttle']);
    $routes->post('auth/forgot-password', 'Api\V1\AuthController::forgotPassword', ['filter' => 'throttle']);
    $routes->post('auth/reset-password', 'Api\V1\AuthController::resetPassword', ['filter' => 'throttle']);

    // Dilindungi JWT.
    $routes->group('', ['filter' => 'jwt'], static function (RouteCollection $routes): void {
        $routes->get('auth/me', 'Api\V1\AuthController::me');

        // Katalog
        $routes->get('categories', 'Api\V1\CatalogController::categories');
        $routes->post('categories', 'Api\V1\CatalogController::createCategory');
        $routes->put('categories/(:num)', 'Api\V1\CatalogController::updateCategory/$1');
        $routes->delete('categories/(:num)', 'Api\V1\CatalogController::deleteCategory/$1');

        $routes->get('products', 'Api\V1\CatalogController::products');
        $routes->get('products/(:num)', 'Api\V1\CatalogController::product/$1');
        $routes->post('products', 'Api\V1\CatalogController::createProduct');
        $routes->put('products/(:num)', 'Api\V1\CatalogController::updateProduct/$1');
        $routes->delete('products/(:num)', 'Api\V1\CatalogController::deleteProduct/$1');

        $routes->get('inventories', 'Api\V1\CatalogController::inventories');
        $routes->post('inventories', 'Api\V1\CatalogController::createInventory');

        // Resep / BOM
        $routes->get('products/(:num)/recipes', 'Api\V1\CatalogController::productRecipes/$1');
        $routes->put('products/(:num)/recipes', 'Api\V1\CatalogController::setProductRecipe/$1');

        // Sinkronisasi batch order offline
        $routes->post('sync/orders', 'Api\V1\SyncController::orders');

        // Pengaturan fitur modular
        $routes->get('settings', 'Api\V1\SettingsController::index');
        $routes->post('settings/(:num)/activate', 'Api\V1\SettingsController::activate/$1');
        $routes->post('settings/(:num)/deactivate', 'Api\V1\SettingsController::deactivate/$1');

        // Top-up token
        $routes->get('topup/packages', 'Api\V1\TopupController::packages');
        $routes->get('topup/invoices', 'Api\V1\TopupController::invoices');
        $routes->post('topup/invoices', 'Api\V1\TopupController::createInvoice');
        $routes->post('topup/invoices/(:num)/proof', 'Api\V1\TopupController::uploadProof/$1');
        $routes->post('topup/invoices/(:num)/verify', 'Api\V1\TopupController::verify/$1');

        // Laporan
        $routes->get('reports/sales', 'Api\V1\ReportController::sales');
        $routes->get('reports/token-logs', 'Api\V1\ReportController::tokenLogs');

        // Admin (Super Admin, role_id = 1)
        $routes->get('admin/dashboard', 'Api\V1\AdminController::dashboard');
        $routes->get('admin/merchants', 'Api\V1\AdminController::merchants');
        $routes->post('admin/merchants/(:num)/tokens', 'Api\V1\AdminController::adjustTokens/$1');
        $routes->get('admin/merchants/(:num)/logs', 'Api\V1\AdminController::merchantLogs/$1');
        $routes->get('admin/packages', 'Api\V1\AdminController::packages');
        $routes->post('admin/packages', 'Api\V1\AdminController::createPackage');
        $routes->put('admin/packages/(:num)', 'Api\V1\AdminController::updatePackage/$1');
        $routes->delete('admin/packages/(:num)', 'Api\V1\AdminController::deletePackage/$1');
        $routes->get('admin/invoices', 'Api\V1\AdminController::invoices');
        $routes->get('admin/sync-logs', 'Api\V1\AdminController::syncLogs');
        $routes->get('admin/notifications', 'Api\V1\AdminController::notifications');
        $routes->post('admin/notifications/broadcast', 'Api\V1\AdminController::broadcast');
    });

    // Webhook eksternal (throttle, tanpa JWT — diautentikasi lewat secret).
    $routes->post('webhooks/topup/verify', 'Api\V1\WebhookController::topupVerify', ['filter' => 'throttle']);
});