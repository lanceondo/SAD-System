<?php
$role = 'staff';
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

$plans = $pdo->query('SELECT plan_name, price FROM fn_get_plans()')->fetchAll();

// Receipt for the payment that was just recorded
$receipt = null;
if (isset($_GET['receipt'])) {
    $stmt = $pdo->prepare(
        "SELECT p.reference_number, p.payment_datetime, p.amount, p.payment_method, p.payment_type,
                pl.plan_name, ms.start_date, ms.expiration_date,
                s.first_name || ' ' || s.last_name AS staff_name
         FROM payment p
         JOIN membership ms      ON ms.membership_id = p.membership_id
         JOIN membership_plan pl ON pl.plan_id = ms.plan_id
         JOIN staff s            ON s.staff_id = p.staff_id
         WHERE p.transaction_id = :tid AND ms.member_id = :id"
    );
    $stmt->execute([':tid' => (int) $_GET['receipt'], ':id' => $id]);
    $receipt = $stmt->fetch() ?: null;
}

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

<div class="card shadow-sm"><div class="card-body"><h2 class="h5 mb-3">Record payment</h2>
<form class="row g-3" id="payForm" action="../actions/payment-add.php" method="post">
  <input type="hidden" name="member_id" value="<?= (int) $m['member_id'] ?>">
  <div class="col-12"><label class="form-label" for="payName">Name</label>
    <input class="form-control" id="payName" value="<?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?>" readonly></div>
  <div class="col-md-6"><label class="form-label" for="payType">Plan</label>
    <select class="form-select" id="payType" name="plan" required>
      <?php foreach ($plans as $p): ?>
        <option value="<?= htmlspecialchars($p['plan_name']) ?>"><?= htmlspecialchars($p['plan_name']) ?> (&#8369;<?= number_format((float) $p['price']) ?>)</option>
      <?php endforeach; ?>
    </select></div>
  <div class="col-md-6"><label class="form-label" for="payMethod">Method</label>
    <select class="form-select" id="payMethod" name="method" required><option>Cash</option><option>Online</option></select></div>
  <div class="col-12 text-end"><button class="btn btn-primary px-4" type="button" id="payConfirmBtn" data-bs-toggle="modal" data-bs-target="#confirmPayModal">Submit</button></div>
</form></div></div>

<div class="modal fade" id="confirmPayModal" tabindex="-1" aria-labelledby="confirmPayLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered">
    <div class="modal-content">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="confirmPayLabel">Confirm payment</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body">
        <p class="mb-1">Record this payment for <strong><?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?></strong>?</p>
        <p class="fs-5 fw-semibold mb-0" id="confirmText"></p>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" form="payForm" class="btn btn-primary">Yes, record payment</button>
      </div>
    </div>
  </div>
</div>

<?php if ($receipt): ?>
<div class="modal fade" id="receiptModal" tabindex="-1" aria-labelledby="receiptLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered" style="max-width:26rem">
    <div class="modal-content">
      <div class="modal-body p-4">
        <div class="text-center mb-3">
          <h2 class="h4 fw-bold mb-0" id="receiptLabel">SOUTH GYM</h2>
          <p class="text-body-secondary small mb-0">Payment receipt</p>
        </div>

        <div class="text-center py-3 mb-3" style="border-top:2px dashed #adb5bd;border-bottom:2px dashed #adb5bd">
          <p class="text-uppercase text-body-secondary small mb-1">Reference number</p>
          <p class="fs-5 fw-bold font-monospace mb-0"><?= htmlspecialchars($receipt['reference_number']) ?></p>
        </div>

        <dl class="mb-3">
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Member</dt><dd class="mb-0 fw-semibold text-end"><?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?></dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Member ID</dt><dd class="mb-0 text-end"><?= htmlspecialchars($m['member_code']) ?></dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Plan</dt><dd class="mb-0 text-end"><?= htmlspecialchars($receipt['plan_name']) ?> (<?= htmlspecialchars($receipt['payment_type']) ?>)</dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Valid from</dt><dd class="mb-0 text-end"><?= date('m-d-Y', strtotime($receipt['start_date'])) ?></dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Valid until</dt><dd class="mb-0 fw-semibold text-end"><?= date('m-d-Y', strtotime($receipt['expiration_date'])) ?></dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Method</dt><dd class="mb-0 text-end"><?= htmlspecialchars($receipt['payment_method']) ?></dd></div>
          <div class="d-flex justify-content-between mb-2"><dt class="fw-normal text-body-secondary">Paid on</dt><dd class="mb-0 text-end"><?= date('m-d-Y g:i A', strtotime($receipt['payment_datetime'])) ?></dd></div>
          <div class="d-flex justify-content-between"><dt class="fw-normal text-body-secondary">Received by</dt><dd class="mb-0 text-end"><?= htmlspecialchars($receipt['staff_name']) ?></dd></div>
        </dl>

        <div class="d-flex justify-content-between align-items-center py-3" style="border-top:2px dashed #adb5bd">
          <span class="fs-5 fw-semibold">Total paid</span>
          <span class="fs-3 fw-bold">&#8369;<?= number_format((float) $receipt['amount'], 2) ?></span>
        </div>

        <p class="text-center text-body-secondary small mb-0">Thank you! Please keep a screenshot of this receipt.</p>
      </div>
      <div class="modal-footer justify-content-center">
        <button type="button" class="btn btn-primary px-4" data-bs-dismiss="modal">Close</button>
      </div>
    </div>
  </div>
</div>
<?php endif; ?>

<script>
  document.getElementById('payConfirmBtn').addEventListener('click', () => {
    const plan = document.getElementById('payType');
    const method = document.getElementById('payMethod');
    document.getElementById('confirmText').textContent =
      plan.options[plan.selectedIndex].text + ' \u2014 ' + method.value;
  });
  <?php if ($receipt): ?>
  document.addEventListener('DOMContentLoaded', () => {
    new bootstrap.Modal(document.getElementById('receiptModal')).show();
  });
  <?php endif; ?>
</script>

<?php require __DIR__ . '/../includes/footer.php'; ?>