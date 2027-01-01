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

    // Katalog publik (onboarding) — tanpa JWT.
    $routes->get('public/catalog', 'Api\V1\PublicController::catalog', ['filter' => 'throttle']);

    // Dilindungi JWT.
    $routes->group('', ['filter' => 'jwt'], static function (RouteCollection $routes): void {
        $routes->get('auth/me', 'Api\V1\AuthController::me');
        $routes->patch('auth/me', 'Api\V1\AuthController::updateMe');
        $routes->post('auth/me/password', 'Api\V1\AuthController::changePassword');
        $routes->post('auth/me/photo', 'Api\V1\AuthController::uploadPhoto');
        $routes->post('auth/logout-all', 'Api\V1\AuthController::logoutAll');

        // Katalog
        $routes->get('categories', 'Api\V1\CatalogController::categories');
        $routes->post('categories', 'Api\V1\CatalogController::createCategory');
        $routes->put('categories/(:num)', 'Api\V1\CatalogController::updateCategory/$1');
        $routes->delete('categories/(:num)', 'Api\V1\CatalogController::deleteCategory/$1');

        $routes->get('products', 'Api\V1\CatalogController::products');
        $routes->get('products/(:num)', 'Api\V1\CatalogController::product/$1');
        $routes->post('products', 'Api\V1\CatalogController::createProduct');
        $routes->put('products/(:num)', 'Api\V1\CatalogController::updateProduct/$1');
        // Mobile memakai PATCH untuk update penuh (form edit) maupun parsial
        // (toggle is_active); tanpa route ini permintaan berakhir 404.
        $routes->patch('products/(:num)', 'Api\V1\CatalogController::updateProduct/$1');
        $routes->delete('products/(:num)', 'Api\V1\CatalogController::deleteProduct/$1');
        $routes->post('products/(:num)/photo', 'Api\V1\CatalogController::uploadPhoto/$1');
        $routes->post('products/(:num)/stock-in', 'Api\V1\CatalogController::stockIn/$1');

        $routes->get('inventories', 'Api\V1\CatalogController::inventories');
        $routes->post('inventories', 'Api\V1\CatalogController::createInventory');

        // Resep / BOM
        $routes->get('products/(:num)/recipes', 'Api\V1\CatalogController::productRecipes/$1');
        $routes->put('products/(:num)/recipes', 'Api\V1\CatalogController::setProductRecipe/$1');

        // Sinkronisasi batch order offline
        $routes->post('sync/orders', 'Api\V1\SyncController::orders');

        // Pengaturan fitur modular
        $routes->get('settings', 'Api\V1\SettingsController::index');
        $routes->get('settings/catalog', 'Api\V1\SettingsController::catalog');
        $routes->post('settings/(:num)/activate', 'Api\V1\SettingsController::activate/$1');
        $routes->post('settings/(:num)/deactivate', 'Api\V1\SettingsController::deactivate/$1');
        $routes->post('settings/(:segment)/activate', 'Api\V1\SettingsController::activateKey/$1');
        $routes->post('settings/(:segment)/deactivate', 'Api\V1\SettingsController::deactivateKey/$1');

        // Dashboard merchant
        $routes->get('dashboard', 'Api\V1\DashboardController::index');

        // Penjualan: daftar riwayat, detail, void
        $routes->get('orders', 'Api\V1\OrderController::index');
        $routes->get('orders/(:num)', 'Api\V1\OrderController::show/$1');
        $routes->post('orders/(:num)/void', 'Api\V1\OrderController::voidOrder/$1');

        // Profil merchant, billing (saldo token), log mutasi
        $routes->get('merchants/me', 'Api\V1\MerchantController::me');
        $routes->patch('merchants/me', 'Api\V1\MerchantController::updateMe');
        $routes->get('merchants/me/billing', 'Api\V1\MerchantController::billing');
        $routes->get('merchants/me/logs', 'Api\V1\MerchantController::logs');
        $routes->post('merchants/me/logo', 'Api\V1\MerchantController::logo');
        $routes->get('merchants/me/receipt-template', 'Api\V1\MerchantController::receiptTemplate');
        $routes->patch('merchants/me/receipt-template', 'Api\V1\MerchantController::updateReceiptTemplate');

        // Statistik & log token (halaman Statistik / Log Mutasi)
        $routes->get('tokens/stats', 'Api\V1\TokenController::stats');
        $routes->get('tokens/logs', 'Api\V1\TokenController::logs');

        // Outlet & perangkat (bootstrap sesi mobile)
        $routes->get('outlets', 'Api\V1\OutletController::index');
        $routes->get('devices', 'Api\V1\OutletController::devices');
        $routes->post('devices', 'Api\V1\OutletController::createDevice');

        // Manajemen pengguna (kasir) — owner-only
        $routes->get('users', 'Api\V1\UserController::index');
        $routes->post('users', 'Api\V1\UserController::store');
        $routes->delete('users/(:num)', 'Api\V1\UserController::deactivate/$1');

        // Top-up token
        $routes->get('topup/packages', 'Api\V1\TopupController::packages');
        $routes->get('topup/invoices', 'Api\V1\TopupController::invoices');
        $routes->get('topup/invoices/(:any)', 'Api\V1\TopupController::show/$1');
        $routes->post('topup/request', 'Api\V1\TopupController::request');
        $routes->post('topup/invoices', 'Api\V1\TopupController::createInvoice');
        $routes->post('topup/invoices/(:any)/proof', 'Api\V1\TopupController::uploadProof/$1');
        $routes->post('topup/invoices/(:num)/verify', 'Api\V1\TopupController::verify/$1');

        // Laporan
        $routes->get('reports/sales', 'Api\V1\ReportController::sales');
        $routes->get('reports/products/(:num)/performance', 'Api\V1\ReportController::productPerformance/$1');
        $routes->get('reports/token-logs', 'Api\V1\ReportController::tokenLogs');
        $routes->get('reports/export/preview', 'Api\V1\ReportController::exportPreview');
        $routes->get('reports/export', 'Api\V1\ReportController::export');

        // Shift kasir (tbl_closings)
        $routes->get('reports/closings', 'Api\V1\ReportController::closings');
        $routes->post('reports/closings/open', 'Api\V1\ReportController::openClosing');
        $routes->post('reports/closings/(:num)/close', 'Api\V1\ReportController::closeClosing/$1');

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