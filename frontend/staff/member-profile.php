<?php
$role = 'staff';
$active = 'members';
$title = 'Member profile';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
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
$isTrashed = !empty($m['deleted_at']);

if (!$m) {
  http_response_code(404);
  echo 'Member not found.';
  exit;
}

$plans = $pdo->query('SELECT plan_name, price FROM fn_get_plans()')->fetchAll();
$paid = null;
if (isset($_GET['paid'])) {
  $stmt = $pdo->prepare(
    'SELECT p.amount, p.payment_method, p.payment_type, pl.plan_name, ms.expiration_date
         FROM payment p
         JOIN membership ms      ON ms.membership_id = p.membership_id
         JOIN membership_plan pl ON pl.plan_id = ms.plan_id
         WHERE ms.member_id = :id
         ORDER BY p.payment_datetime DESC, p.transaction_id DESC
         LIMIT 1'
  );
  $stmt->execute([':id' => $id]);
  $paid = $stmt->fetch() ?: null;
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

require __DIR__ . '/../includes/header.php';
?>
<a class="btn btn-link px-0 mb-3" href="members.php">&larr; Back to members</a>
<?php if ($paid): ?>
  <div class="alert alert-success">
    <strong>Payment recorded.</strong>
    <?= htmlspecialchars($paid['plan_name']) ?> (<?= htmlspecialchars($paid['payment_type']) ?>),
    &#8369;<?= number_format((float) $paid['amount']) ?> via <?= htmlspecialchars($paid['payment_method']) ?>.
    Membership now runs until <strong><?= date('m-d-Y', strtotime($paid['expiration_date'])) ?></strong>.
  </div>
<?php endif; ?>
<div class="card shadow-sm mb-4">
  <div class="card-body">
    <div class="row g-4 align-items-center">
      <div class="col-12 col-md order-2 order-md-1">
        <dl class="row mb-0">
          <dt class="col-sm-3">Name</dt>
          <dd class="col-sm-9"><?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?></dd>
          <dt class="col-sm-3">Phone</dt>
          <dd class="col-sm-9"><?= htmlspecialchars($phone ?: '—') ?></dd>
          <dt class="col-sm-3">Email</dt>
          <dd class="col-sm-9"><?= htmlspecialchars($email ?: '—') ?></dd>
          <dt class="col-sm-3">Address</dt>
          <dd class="col-sm-9"><?= htmlspecialchars($m['address']) ?></dd>
          <dt class="col-sm-3">Member since</dt>
          <dd class="col-sm-9"><?= date('m-d-Y', strtotime($m['registration_date'])) ?></dd>
          <dt class="col-sm-3">Status</dt>
          <dd class="col-sm-9"><?= $badge ?></dd>
          <dt class="col-sm-3">Expire</dt>
          <dd class="col-sm-9"><?= $exp ? date('m-d-Y', strtotime($exp)) : '—' ?></dd>
        </dl>
      </div>
      <div class="col-12 col-md-auto order-1 order-md-2 text-center"><img src="../assets/img/avatar.svg" alt="Member photo" class="rounded-3 border" width="160" height="160"></div>
    </div>
  </div>
</div>

<div class="card shadow-sm">
  <div class="card-body">
    <h2 class="h5 mb-3">Record payment</h2>
    <form class="row g-3" id="payForm" action="../actions/payment-add.php" method="post">
      <input type="hidden" name="member_id" value="<?= (int) $m['member_id'] ?>">
      <div class="col-12"><label class="form-label" for="payName">Name</label>
        <input class="form-control" id="payName" value="<?= htmlspecialchars($m['first_name'] . ' ' . $m['last_name']) ?>" readonly>
      </div>
      <div class="col-md-6"><label class="form-label" for="payType">Plan</label>
        <select class="form-select" id="payType" name="plan" required>
          <?php foreach ($plans as $p): ?>
            <option value="<?= htmlspecialchars($p['plan_name']) ?>"><?= htmlspecialchars($p['plan_name']) ?> (&#8369;<?= number_format((float) $p['price']) ?>)</option>
          <?php endforeach; ?>
        </select>
      </div>
      <div class="col-md-6"><label class="form-label" for="payMethod">Method</label>
        <select class="form-select" id="payMethod" name="method" required>
          <option>Cash</option>
          <option>Online</option>
        </select>
      </div>
      <div class="col-12 text-end"><button class="btn btn-primary px-4" type="button" id="payConfirmBtn" data-bs-toggle="modal" data-bs-target="#confirmPayModal">Submit</button></div>
    </form>
  </div>
</div>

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
<script>
  document.getElementById('payConfirmBtn').addEventListener('click', () => {
    const plan = document.getElementById('payType');
    const method = document.getElementById('payMethod');
    document.getElementById('confirmText').textContent =
      plan.options[plan.selectedIndex].text + ' \u2014 ' + method.value;
  });
  // so a refresh doesn't show the green message again
  if (location.search.includes('paid=1')) {
    history.replaceState(null, '', 'member-profile.php?id=<?= (int) $m['member_id'] ?>');
  }
</script>

<?php require __DIR__ . '/../includes/footer.php'; ?>