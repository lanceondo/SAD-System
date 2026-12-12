<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_login('../');

$role = $_SESSION['role'] ?? 'admin';
$fallback = "../$role/trash.php";

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ' . $fallback);
    exit;
}

$id = (int) ($_POST['member_id'] ?? 0);

try {
    $pdo = getDbConnection();
    $stmt = $pdo->prepare('CALL sp_restore_member(:id, :staff)');
    $stmt->execute([
        ':id'    => $id,
        ':staff' => current_staff_id($pdo),
    ]);
    header('Location: ' . $fallback . '?msg=restored');
    exit;
} catch (PDOException $e) {
    echo 'Could not restore member: ' . htmlspecialchars($e->getMessage());
}