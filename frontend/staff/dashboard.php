<?php
$role = 'staff';
$active = 'dashboard';
$title = 'Dashboard';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();

$visits = (int) $pdo->query("SELECT COUNT(*) FROM attendance WHERE check_in >= CURRENT_DATE AND check_in < CURRENT_DATE + 1")->fetchColumn();

$expiring = $pdo->query(
    "SELECT m.member_id, m.first_name || ' ' || m.last_name AS full_name, t.exp
     FROM (SELECT member_id, MAX(expiration_date) AS exp FROM membership GROUP BY member_id) t
     JOIN member m ON m.member_id = t.member_id
          WHERE m.archived_at IS NULL AND t.exp BETWEEN CURRENT_DATE AND CURRENT_DATE + 3
     ORDER BY t.exp, m.member_id"
)->fetchAll();

require __DIR__ . '/../includes/header.php';
?>
<div class="row g-3">
  <div class="col-12"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
    <p class="text-uppercase text-body-secondary fw-medium mb-2">Today&rsquo;s visits</p>
    <p class="stat-value text-end mb-0"><?= $visits ?></p>
    <p class="text-body-secondary small mb-0 text-end">as of <?= date('g:ia') ?></p>
  </div></div></div>

  <div class="col-12"><div class="card shadow-sm"><div class="card-body">
    <h2 class="h5 text-uppercase mb-3">Expiring members <span class="text-body-secondary fs-6 text-lowercase">(next 3 days)</span></h2>
    <div class="table-responsive">
      <table class="table table-striped table-hover align-middle mb-0" id="expiringTable">
        <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Expires</th><th scope="col" class="text-end"></th></tr></thead>
        <tbody>
          <?php foreach ($expiring as $e): ?>
            <tr>
              <td><?= htmlspecialchars($e['full_name']) ?></td>
              <td><?= date('m-d-Y', strtotime($e['exp'])) ?></td>
              <td class="text-end"><a class="btn btn-primary btn-sm" href="member-profile.php?id=<?= (int) $e['member_id'] ?>">Profile</a></td>
            </tr>
          <?php endforeach; ?>
          <?php if (!$expiring): ?>
            <tr><td colspan="3" class="text-center text-body-secondary py-4">No one is expiring in the next 3 days.</td></tr>
          <?php endif; ?>
        </tbody>
      </table>
    </div>
  </div></div></div>
</div>

<?php require __DIR__ . '/../includes/footer.php'; ?>