<?php
require __DIR__ . '/../includes/auth.php';
require __DIR__ . '/../backend/config/db.php';
require __DIR__ . '/../includes/photo-upload.php';
require __DIR__ . '/../includes/phone.php';
require_login('../');

$back = $_SERVER['HTTP_REFERER'] ?? '../admin/members.php';

if ($_SERVER['REQUEST_METHOD'] !== 'POST') {
    header('Location: ' . $back);
    exit;
}

$in = fn(string $k) => trim($_POST[$k] ?? '');
$id = (int) ($_POST['member_id'] ?? 0);
$first = $in('first_name'); $last = $in('last_name');
$first = preg_replace('/\s+/', ' ', $first);
$last  = preg_replace('/\s+/', ' ', $last);
$nameRx = '/^[\p{L}\p{M}]+(?: [\p{L}\p{M}]+)*$/u';
$phone = $in('phone');      $email = $in('email');
$changeAddr = ($_POST['change_address'] ?? '') === '1';

$error = null;
if ($first === '' || $last === '')                           $error = 'First and last name are required.';
elseif ($phone === '' && $email === '')                      $error = 'Phone or email is required.';
elseif ($phone !== '' && !preg_match('/^09\d{9}$/', $phone)) $error = 'Phone must be 11 digits starting with 09.';
elseif ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL))    $error = 'Email is not valid.';
elseif ($changeAddr && ($in('region') === '' || $in('city') === '' || $in('barangay') === '' || $in('street') === ''))
                                                             $error = 'Please complete the address.';
if ($error) {
    $_SESSION['flash_error'] = $error;
    header('Location: ' . $back);
    exit;
}
if ($phone !== '') $phone = normalize_ph_phone($phone);

$addr = $changeAddr
    ? [$in('street'), $in('region'), $in('province'), $in('city'), $in('barangay')]
    : [null, null, null, null, null];
$newPhoto = null;

try {
    $newPhoto = save_member_photo($_FILES['photo'] ?? []);

    $pdo = getDbConnection();
    $old = $pdo->prepare('SELECT photo_path FROM member WHERE member_id = :id');
    $old->execute([':id' => $id]);
    $oldPhoto = $old->fetchColumn() ?: null;

    $stmt = $pdo->prepare('CALL sp_update_member(:id, :staff, :first, :last, :phone, :email, :street, :region, :province, :city, :barangay, :photo)');
    $stmt->execute([
        ':id' => $id, ':staff' => current_staff_id($pdo),
        ':first' => $first, ':last' => $last,
        ':phone' => $phone ?: '-', ':email' => $email ?: '-',
        ':street' => $addr[0], ':region' => $addr[1], ':province' => $addr[2],
        ':city' => $addr[3], ':barangay' => $addr[4], ':photo' => $newPhoto,
    ]);

    if ($newPhoto) delete_member_photo($oldPhoto); // replaced
    header('Location: ' . $back);
} catch (RuntimeException $e) {
    $_SESSION['flash_error'] = $e->getMessage();
    header('Location: ' . $back);
} catch (PDOException $e) {
    delete_member_photo($newPhoto);
    $_SESSION['flash_error'] = 'Could not save the member. Please try again.';
    header('Location: ' . $back);
}