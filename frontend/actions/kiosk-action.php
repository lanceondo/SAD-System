<?php
require __DIR__ . '/../backend/config/db.php';

$id     = (int) ($_POST['member_id'] ?? 0);
$action = $_POST['action'] ?? '';
$proc   = $action === 'out' ? 'sp_check_out' : 'sp_check_in';
$msg    = $action === 'out' ? 'out' : 'in';
$stay   = false; // true = keep the member on their welcome page
$name   = '';

try {
    $pdo = getDbConnection();
    $stmt = $pdo->prepare("CALL $proc(:id)");
    $stmt->execute([':id' => $id]);

    $n = $pdo->prepare('SELECT first_name FROM member WHERE member_id = :id');
    $n->execute([':id' => $id]);
    $name = (string) $n->fetchColumn();
} catch (PDOException $e) {
    $text = $e->getMessage();
    $stay = true;
    if (strpos($text, 'EXPIRED') !== false)     $msg = 'expired';
    elseif (strpos($text, 'ALREADY') !== false) $msg = 'already';
    elseif (strpos($text, 'NOT_IN') !== false)  $msg = 'notin';
    else                                        $msg = 'error';
}

if ($stay) {
    header('Location: ../kiosk-welcome.php?id=' . $id . '&msg=' . $msg);
} else {
    header('Location: ../kiosk.php?msg=' . $msg . '&name=' . urlencode($name));
}