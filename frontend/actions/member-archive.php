<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_role(['admin', 'staff'], '../');

$home = ($_SESSION['role'] === 'admin') ? '../admin/' : '../staff/';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ' . $home . 'members.php');
    exit;
}

$id      = (int) ($_POST['member_id'] ?? 0);
$restore = ($_POST['action'] ?? '') === 'restore';

try {
    $pdo = getDbConnection();
    $proc = $restore ? 'sp_restore_member' : 'sp_archive_member';
    $stmt = $pdo->prepare("CALL $proc(:id, :staff)");
    $stmt->execute([':id' => $id, ':staff' => current_staff_id($pdo)]);

    header('Location: ' . $home . 'members.php?' . ($restore ? 'archived=1&msg=restored' : 'msg=archived'));
} catch (PDOException $e) {
    echo 'Could not update the member: ' . htmlspecialchars($e->getMessage());
}