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
$first = $in('first_name'); $last = $in('last_name');
$first = preg_replace('/\s+/', ' ', $first);
$last  = preg_replace('/\s+/', ' ', $last);
$nameRx = '/^[\p{L}\p{M}]+(?: [\p{L}\p{M}]+)*$/u';
$phone = $in('phone');      $email = $in('email');
$street = $in('street');    $region = $in('region');
$province = $in('province'); $city = $in('city'); $barangay = $in('barangay');

$error = null;
if ($first === '' || $last === '')                           $error = 'First and last name are required.';
elseif (!preg_match($nameRx, $first) || !preg_match($nameRx, $last) || mb_strlen($first) > 50 || mb_strlen($last) > 50)
                                                             $error = 'Names may contain letters and spaces only (max 50 characters).';
elseif ($phone === '' && $email === '')                      $error = 'Phone or email is required.';
elseif ($phone !== '' && !preg_match('/^09\d{9}$/', $phone)) $error = 'Phone must be 11 digits starting with 09.';
elseif ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL))    $error = 'Email is not valid.';
elseif ($region === '' || $city === '' || $barangay === '' || $street === '') $error = 'Please complete the address.';

if ($error) {
    $_SESSION['flash_error'] = $error;
    header('Location: ' . $back);
    exit;
}

if ($phone !== '') $phone = normalize_ph_phone($phone);

$phone = $phone ?: '-';
$email = $email ?: '-';
$photo = null;

try {
    $photo = save_member_photo($_FILES['photo'] ?? []);

    $pdo = getDbConnection();
    $next = (int) $pdo->query('SELECT COALESCE(MAX(member_id), 0) + 1 FROM member')->fetchColumn();
    $code = 'M-' . str_pad((string) $next, 4, '0', STR_PAD_LEFT);

    $stmt = $pdo->prepare('CALL sp_create_member(:staff, :code, :first, :last, :phone, :email, :street, :region, :province, :city, :barangay, :photo)');
    $stmt->execute([
        ':staff' => current_staff_id($pdo), ':code' => $code,
        ':first' => $first, ':last' => $last, ':phone' => $phone, ':email' => $email,
        ':street' => $street, ':region' => $region, ':province' => $province,
        ':city' => $city, ':barangay' => $barangay, ':photo' => $photo,
    ]);

    $find = $pdo->prepare('SELECT member_id FROM member WHERE member_code = :code');
    $find->execute([':code' => $code]);

    $_SESSION['flash_member'] = [
        'id'   => (int) $find->fetchColumn(),
        'code' => $code,
        'name' => $first . ' ' . $last,
    ];
    header('Location: ' . $back);
} catch (RuntimeException $e) {
    $_SESSION['flash_error'] = $e->getMessage();
    header('Location: ' . $back);
} catch (PDOException $e) {
    delete_member_photo($photo);
    $_SESSION['flash_error'] = 'Could not save the member. Please try again.';
    header('Location: ' . $back);
}