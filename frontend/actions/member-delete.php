<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_login('../');

$role = $_SESSION['role'] ?? 'admin';
$fallback = "../$role/members.php";

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ' . $fallback);
    exit;
}

$id = (int) ($_POST['member_id'] ?? 0);

try {
    $pdo = getDbConnection();
    $stmt = $pdo->prepare('CALL sp_delete_member(:id, :staff)');
    $stmt->execute([
        ':id'    => $id,
        ':staff' => current_staff_id($pdo),
    ]);
    header('Location: ' . $fallback . '?msg=trashed');
    exit;
} catch (PDOException $e) {
    echo 'Could not move member to trash: ' . htmlspecialchars($e->getMessage());
}