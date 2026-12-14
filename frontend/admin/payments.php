<?php
$role = 'admin';
$active = 'payments';
$title = 'Payments';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();
$rows = $pdo->query(
    "SELECT p.payment_datetime, p.amount, p.payment_method,
            m.first_name || ' ' || m.last_name AS member_name,
            pl.plan_name,
            s.first_name || ' ' || s.last_name AS staff_name
     FROM payment p
     JOIN membership ms   ON ms.membership_id = p.membership_id
     JOIN member m        ON m.member_id = ms.member_id
     JOIN membership_plan pl ON pl.plan_id = ms.plan_id
     JOIN staff s         ON s.staff_id = p.staff_id
     ORDER BY p.payment_datetime DESC"
)->fetchAll();
$total = array_sum(array_column($rows, 'amount'));

require __DIR__ . '/../includes/header.php';
?>
<form class="input-group mb-4" role="search" data-filter-table="#paymentsTable">
  <input type="search" class="form-control" placeholder="Search for a name or staff" aria-label="Search payments">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form>

<div class="card shadow-sm"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="paymentsTable">
    <thead class="table-light">
      <tr><th scope="col">Transactions</th><th scope="col">Sales</th><th scope="col">Type</th><th scope="col">Method</th><th scope="col">Date</th><th scope="col">Staff</th></tr>
    </thead>
    <tbody>
      <?php foreach ($rows as $r): ?>
        <tr>
          <td><?= htmlspecialchars($r['member_name']) ?></td>
          <td>&#8369;<?= number_format((float) $r['amount']) ?></td>
          <td><?= htmlspecialchars($r['plan_name']) ?></td>
          <td><?= htmlspecialchars($r['payment_method']) ?></td>
          <td><?= date('m-d-Y', strtotime($r['payment_datetime'])) ?></td>
          <td><?= htmlspecialchars($r['staff_name']) ?></td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$rows): ?>
        <tr><td colspan="6" class="text-center text-body-secondary py-4">No payments yet.</td></tr>
      <?php endif; ?>
    </tbody>
    <tfoot class="table-light">
      <tr><th scope="row" colspan="5" class="text-end">Total sale</th><td class="fw-semibold">&#8369;<?= number_format((float) $total) ?></td></tr>
    </tfoot>
  </table>
</div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>