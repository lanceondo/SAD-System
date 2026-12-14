<?php
$role = 'admin';
$active = 'dashboard';
$title = 'Dashboard';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();
$s = $pdo->query(
    "WITH latest AS (
         SELECT ms.member_id, MAX(ms.expiration_date) AS exp
         FROM membership ms
         JOIN member m ON m.member_id = ms.member_id
         WHERE m.archived_at IS NULL
         GROUP BY ms.member_id
     )
     SELECT
         (SELECT COUNT(*) FROM member WHERE archived_at IS NULL) AS total,
         (SELECT COUNT(*) FROM attendance WHERE check_in >= CURRENT_DATE AND check_in < CURRENT_DATE + 1) AS visits,
         (SELECT COUNT(*) FROM latest WHERE exp >= CURRENT_DATE) AS active,
         (SELECT COUNT(*) FROM latest WHERE exp < CURRENT_DATE) AS expired"
)->fetch();

require __DIR__ . '/../includes/header.php';
?>
<div class="row g-3">
  <div class="col-md-6"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
    <p class="text-uppercase text-body-secondary fw-medium mb-2">Total members</p>
    <p class="stat-value text-end mb-0"><?= (int) $s['total'] ?></p>
  </div></div></div>
  <div class="col-md-6"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
    <p class="text-uppercase text-body-secondary fw-medium mb-2">Today&rsquo;s visits</p>
    <p class="stat-value text-end mb-0"><?= (int) $s['visits'] ?></p>
    <p class="text-body-secondary small mb-0 text-end">as of <?= date('g:ia') ?></p>
  </div></div></div>
  <div class="col-md-6"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
    <p class="text-uppercase text-body-secondary fw-medium mb-2">Active members</p>
    <p class="stat-value text-end mb-0"><?= (int) $s['active'] ?></p>
  </div></div></div>
  <div class="col-md-6"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
    <p class="text-uppercase text-body-secondary fw-medium mb-2">Expired members</p>
    <p class="stat-value text-end mb-0"><?= (int) $s['expired'] ?></p>
  </div></div></div>
</div>

<?php require __DIR__ . '/../includes/footer.php'; ?>