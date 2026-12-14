<?php
$role = 'admin';
$active = 'members';
$title = 'Member profile';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();

$id = (int) ($_GET['id'] ?? 0);
$stmt = $pdo->prepare(
    'SELECT m.*, ms.expiration_date
     FROM member m
     LEFT JOIN LATERAL (
         SELECT x.expiration_date FROM membership x
         WHERE x.member_id = m.member_id
         ORDER BY x.expiration_date DESC LIMIT 1
     ) ms ON true
     WHERE m.member_id = :id'
);
$stmt->execute([':id' => $id]);
$m = $stmt->fetch();

if (!$m) {
    http_response_code(404);
    echo 'Member not found.';
    exit;
}

$stmt = $pdo->prepare(
    "SELECT p.payment_datetime, p.amount, p.payment_method, pl.plan_name,
            s.first_name || ' ' || s.last_name AS staff_name
     FROM payment p
     JOIN membership ms      ON ms.membership_id = p.membership_id
     JOIN membership_plan pl ON pl.plan_id = ms.plan_id
     JOIN staff s            ON s.staff_id = p.staff_id
     WHERE ms.member_id = :id
     ORDER BY p.payment_datetime DESC"
);
$stmt->execute([':id' => $id]);
$history = $stmt->fetchAll();

$phone = $m['contact_number'] === '-' ? '' : $m['contact_number'];
$email = $m['email'] === '-' ? '' : $m['email'];
$exp   = $m['expiration_date'];
if ($exp === null) {
    $badge = '<span class="badge text-bg-secondary">No plan</span>';
} elseif ($exp < date('Y-m-d')) {
    $badge = '<span class="badge text-bg-danger">Expired</span>';
} else {
    $badge = '<span class="badge text-bg-success">Active</span>';
}

$photo = !empty($m['photo_path']) ? '../' . $m['photo_path'] : '../assets/img/avatar.svg';
require __DIR__ . '/../includes/header.php';
?>
<a class="btn btn-link px-0 mb-3" href="members.php">&larr; Back to members</a>
<div class="card shadow-sm mb-4"><div class="card-body">
  <div class="row g-4 align-items-center">
    <div class="col-12 col-md order-2 order-md-1">
      <dl class="row mb-0">
        <dt class="col-sm-3">Name</dt><dd class="col-sm-9"><?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?></dd>
        <dt class="col-sm-3">Phone</dt><dd class="col-sm-9"><?= htmlspecialchars($phone ?: '—') ?></dd>
        <dt class="col-sm-3">Email</dt><dd class="col-sm-9"><?= htmlspecialchars($email ?: '—') ?></dd>
        <dt class="col-sm-3">Address</dt><dd class="col-sm-9"><?= htmlspecialchars($m['address']) ?></dd>
        <dt class="col-sm-3">Member since</dt><dd class="col-sm-9"><?= date('m-d-Y', strtotime($m['registration_date'])) ?></dd>
        <dt class="col-sm-3">Status</dt><dd class="col-sm-9"><?= $badge ?></dd>
        <dt class="col-sm-3">Expire</dt><dd class="col-sm-9"><?= $exp ? date('m-d-Y', strtotime($exp)) : '—' ?></dd>
      </dl>
    </div>
    <div class="col-12 col-md-auto order-1 order-md-2 text-center"><img src="<?= htmlspecialchars($photo) ?>" alt="Member photo" class="rounded-3 border object-fit-cover" width="160" height="160"></div>
  </div>
</div></div>

<div class="card shadow-sm"><div class="card-body"><h2 class="h5 mb-3">Payment history</h2><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="historyTable">
    <thead class="table-light"><tr><th scope="col">Date</th><th scope="col">Type</th><th scope="col">Method</th><th scope="col">Amount</th><th scope="col">Staff</th></tr></thead>
    <tbody>
      <?php foreach ($history as $h): ?>
        <tr>
          <td><?= date('m-d-Y', strtotime($h['payment_datetime'])) ?></td>
          <td><?= htmlspecialchars($h['plan_name']) ?></td>
          <td><?= htmlspecialchars($h['payment_method']) ?></td>
          <td>&#8369;<?= number_format((float) $h['amount']) ?></td>
          <td><?= htmlspecialchars($h['staff_name']) ?></td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$history): ?>
        <tr><td colspan="5" class="text-center text-body-secondary py-4">No payments yet.</td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>