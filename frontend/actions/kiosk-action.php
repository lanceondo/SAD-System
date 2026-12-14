<?php
session_start();
require __DIR__ . '/../backend/config/db.php';

$id     = (int) ($_POST['member_id'] ?? 0);
$action = $_POST['action'] ?? '';
$proc   = $action === 'out' ? 'sp_check_out' : 'sp_check_in';
$msg    = $action === 'out' ? 'out' : 'in';
$stay   = false; // true = keep the member on their welcome page
$name   = '';

try {
    $pdo = getDbConnection('kiosk');
    $stmt = $pdo->prepare("CALL $proc(:id)");
    $stmt->execute([':id' => $id]);

    $n = $pdo->prepare('SELECT first_name FROM fn_kiosk_member_info(:id)');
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
    $_SESSION['kiosk_photo_id'] = $id;   // lets kiosk.php show this member's photo once
    header('Location: ../kiosk.php?msg=' . $msg . '&id=' . $id . '&name=' . urlencode($name));
}