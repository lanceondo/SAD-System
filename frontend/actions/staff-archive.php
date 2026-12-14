<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require_role('admin', '../');

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ../admin/staffs.php');
    exit;
}

$id      = (int) ($_POST['staff_id'] ?? 0);
$restore = ($_POST['action'] ?? '') === 'restore';

try {
    $pdo = getDbConnection();

    // The procedure refuses to archive the last active staff account
    $stmt = $pdo->prepare('CALL sp_set_staff_status(:id, :active)');
    $stmt->bindValue(':id', $id, PDO::PARAM_INT);
    $stmt->bindValue(':active', $restore, PDO::PARAM_BOOL);
    $stmt->execute();

    header('Location: ../admin/staffs.php?msg=' . ($restore ? 'restored' : 'archived'));
} catch (PDOException $e) {
    if (strpos($e->getMessage(), 'LAST_STAFF') !== false) {
        header('Location: ../admin/staffs.php?msg=last');
        exit;
    }
    echo 'Could not update the staff account: ' . htmlspecialchars($e->getMessage());
}