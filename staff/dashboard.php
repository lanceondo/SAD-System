<?php
$role = 'staff';
$active = 'dashboard';
$title = 'Dashboard';
$base = '../';
require __DIR__ . '/../includes/header.php';
?>
<div class="row g-3"><div class="col-12"><div class="card shadow-sm h-100"><div class="card-body d-flex flex-column">
  <p class="text-uppercase text-body-secondary fw-medium mb-2">Today&rsquo;s visits</p>
  <p class="stat-value text-end mb-0">46</p><p class="text-body-secondary small mb-0 text-end">as of 8:34am</p>
</div></div></div><div class="col-12"><div class="card shadow-sm"><div class="card-body"><h2 class="h5 text-uppercase mb-3">Expiring members</h2><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="expiringTable">
    <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Expires</th><th scope="col" class="text-end"></th></tr></thead>
    <tbody><tr><td>Maria Santos</td><td>12-13-2026</td><td class="text-end"><a class="btn btn-primary btn-sm" href="member-profile.php">Profile</a></td></tr><tr><td>Juan Dela Cruz</td><td>12-13-2026</td><td class="text-end"><a class="btn btn-primary btn-sm" href="member-profile.php">Profile</a></td></tr><tr><td>Ana Reyes</td><td>12-14-2026</td><td class="text-end"><a class="btn btn-primary btn-sm" href="member-profile.php">Profile</a></td></tr><tr><td>Carlo Mendoza</td><td>12-14-2026</td><td class="text-end"><a class="btn btn-primary btn-sm" href="member-profile.php">Profile</a></td></tr></tbody>
  </table>
</div></div></div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>
