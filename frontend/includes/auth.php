<?php
date_default_timezone_set('Asia/Manila');

if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

// A login only lasts until midnight. After that, the person must log in again.
// (A forgotten log-out is NOT recorded, so the history shows "No logout".)
function expire_old_login(string $base = ''): void
{
    if (isset($_SESSION['role']) && ($_SESSION['login_date'] ?? '') !== date('Y-m-d')) {
        $_SESSION = [];
        session_destroy();
        header('Location: ' . $base . 'login.php?expired=1');
        exit;
    }
}

// A staff member who was archived is logged out on their next click
function ensure_account_active(string $base = ''): void
{
    if (($_SESSION['role'] ?? '') !== 'staff') {
        return;
    }
    try {
        $pdo = getDbConnection();
        $stmt = $pdo->prepare("SELECT 1 FROM staff WHERE staff_id = :id AND account_status = 'Active'");
        $stmt->execute([':id' => (int) $_SESSION['user_id']]);
        if (!$stmt->fetchColumn()) {
            $_SESSION = [];
            session_destroy();
            header('Location: ' . $base . 'login.php?archived=1');
            exit;
        }
    } catch (PDOException $e) {
    }
}

// Accepts one role ('admin') or several (['admin', 'staff'])
function require_role(string|array $roles, string $base = ''): void
{
    $roles = (array) $roles;

    expire_old_login($base);

    if (!isset($_SESSION['role'])) {
        header('Location: ' . $base . 'login.php');
        exit;
    }

    ensure_account_active($base);

    if (!in_array($_SESSION['role'], $roles, true)) {
        $_SESSION = [];
        session_destroy();
        header('Location: ' . $base . 'login.php?denied=1');
        exit;
    }
}

// Any logged-in staff or admin (used by the save files in /actions)
function require_login(string $base = ''): void
{
    expire_old_login($base);

    if (!isset($_SESSION['role'])) {
        header('Location: ' . $base . 'login.php');
        exit;
    }

    ensure_account_active($base);
}

// Who gets the credit for a change.
// Staff: themselves. Admin: the first active staff account.
function current_staff_id(PDO $pdo): int
{
    if (($_SESSION['role'] ?? '') === 'staff') {
        return (int) $_SESSION['user_id'];
    }
    return (int) $pdo->query("SELECT MIN(staff_id) FROM staff WHERE account_status = 'Active'")->fetchColumn();
}