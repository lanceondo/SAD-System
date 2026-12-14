<?php
// Which database account is used depends on WHO is using the system.
// Every account has only the rights it needs (see database/06 and 18).
//
//   login  -> gym_login_user  (only the login functions)
//   kiosk  -> gym_kiosk_user  (check in / out, no table access)
//   staff  -> gym_staff_user  (read tables, write through procedures)
//   admin  -> gym_admin_user  (staff rights + staff / plan management)
//
// getDbConnection() with no argument follows the logged-in session.
// With no login at all it falls back to the weakest account (kiosk).
//
// Passwords can be set with environment variables (see docker-compose.yml);
// the defaults match database/06_roles_permissions.sql.
function getDbConnection(?string $as = null): PDO
{
    $accounts = [
        'login' => ['gym_login_user', getenv('GYM_DB_PASS_LOGIN') ?: 'gym_login_pass'],
        'kiosk' => ['gym_kiosk_user', getenv('GYM_DB_PASS_KIOSK') ?: 'gym_kiosk_pass'],
        'staff' => ['gym_staff_user', getenv('GYM_DB_PASS_STAFF') ?: 'gym_staff_pass'],
        'admin' => ['gym_admin_user', getenv('GYM_DB_PASS_ADMIN') ?: 'gym_admin_user_pass'],
    ];

    if ($as === null) {
        if (session_status() === PHP_SESSION_NONE) {
            session_start();
        }
        $as = $_SESSION['role'] ?? 'kiosk';
    }
    if (!isset($accounts[$as])) {
        $as = 'kiosk';
    }
    [$user, $password] = $accounts[$as];

    // High availability: tries SERVER1 first, then SERVER2.
    // Only the one that accepts writes is used.
    $hosts = getenv('GYM_DB_HOSTS') ?: '100.125.99.114,100.104.117.96,db';
    $dsn = "pgsql:host=$hosts;port=5432;dbname=gym_db;"
         . 'target_session_attrs=read-write;connect_timeout=3';

    return new PDO($dsn, $user, $password, [
        PDO::ATTR_ERRMODE            => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
    ]);
}
