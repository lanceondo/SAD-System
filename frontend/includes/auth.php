<?php
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

function require_role(string $role, string $base = ''): void
{
    if (!isset($_SESSION['role'])) {
        header('Location: ' . $base . 'login.php');
        exit;
    }

    if ($_SESSION['role'] !== $role) {
        http_response_code(403);
        echo 'You do not have access to this page (this page expects: ' . htmlspecialchars($role)
           . ', you are logged in as: ' . htmlspecialchars($_SESSION['role']) . '). '
           . '<a href="' . $base . 'logout.php">Log out</a>';
        exit;
    }
}

// Any logged-in staff or admin (used by the save files in /actions)
function require_login(string $base = ''): void
{
    if (!isset($_SESSION['role'])) {
        header('Location: ' . $base . 'login.php');
        exit;
    }
}

// Who gets the credit for a change.
// Staff: themselves. Admin: the first active staff account (see note below).
function current_staff_id(PDO $pdo): int
{
    if (($_SESSION['role'] ?? '') === 'staff') {
        return (int) $_SESSION['user_id'];
    }
    return (int) $pdo->query("SELECT MIN(staff_id) FROM staff WHERE account_status = 'Active'")->fetchColumn();
}