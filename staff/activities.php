<?php
$role = 'staff';
$active = 'activities';
$title = 'Activities';
$base = '../';
require __DIR__ . '/../includes/header.php';
?>
<form class="input-group mb-4" role="search" data-filter-table="#activitiesTable">
  <input type="search" class="form-control" placeholder="Search for a member, date or time" aria-label="Search activities">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form><div class="card shadow-sm "><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="activitiesTable">
    <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Login</th><th scope="col">Logout</th><th scope="col">Date</th></tr></thead>
    <tbody><tr><td>Maria Santos</td><td>6:00 AM</td><td>&mdash;</td><td>12-11-2026</td></tr><tr><td>Juan Dela Cruz</td><td>7:07 AM</td><td>9:11 PM</td><td>12-10-2026</td></tr><tr><td>Ana Reyes</td><td>8:14 AM</td><td>10:22 PM</td><td>12-09-2026</td></tr><tr><td>Carlo Mendoza</td><td>9:21 AM</td><td>11:33 PM</td><td>12-08-2026</td></tr><tr><td>Liza Ramos</td><td>10:28 AM</td><td>8:44 PM</td><td>12-11-2026</td></tr><tr><td>Miguel Torres</td><td>6:35 AM</td><td>&mdash;</td><td>12-10-2026</td></tr><tr><td>Grace Bautista</td><td>7:42 AM</td><td>10:06 PM</td><td>12-09-2026</td></tr><tr><td>Paolo Garcia</td><td>8:49 AM</td><td>11:17 PM</td><td>12-08-2026</td></tr><tr><td>Nina Cruz</td><td>9:56 AM</td><td>8:28 PM</td><td>12-11-2026</td></tr><tr><td>Rafael Aquino</td><td>10:03 AM</td><td>9:39 PM</td><td>12-10-2026</td></tr><tr><td>Sofia Lim</td><td>6:10 AM</td><td>&mdash;</td><td>12-09-2026</td></tr><tr><td>Daniel Flores</td><td>7:17 AM</td><td>11:01 PM</td><td>12-08-2026</td></tr></tbody>
  </table>
</div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>
