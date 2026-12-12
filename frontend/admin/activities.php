<?php
$role = 'admin';
$active = 'activities';
$title = 'Activities';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
$pdo = getDbConnection();
$rows = $pdo->query(
    "SELECT m.first_name || ' ' || m.last_name AS full_name, a.check_in, a.check_out
     FROM attendance a
     JOIN member m ON m.member_id = a.member_id
     ORDER BY a.check_in DESC
     LIMIT 300"
)->fetchAll();

require __DIR__ . '/../includes/header.php';
?>
<form class="input-group mb-4" role="search" data-filter-table="#activitiesTable">
  <input type="search" class="form-control" placeholder="Search for a member, date or time" aria-label="Search activities">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form>

<div class="card shadow-sm"><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="activitiesTable">
    <thead class="table-light">
      <tr><th scope="col">Name</th><th scope="col">Login</th><th scope="col">Logout</th><th scope="col">Date</th></tr>
    </thead>
    <tbody>
      <?php foreach ($rows as $r): ?>
        <tr>
          <td><?= htmlspecialchars($r['full_name']) ?></td>
          <td><?= date('g:i A', strtotime($r['check_in'])) ?></td>
          <td><?= $r['check_out'] ? date('g:i A', strtotime($r['check_out'])) : '&mdash;' ?></td>
          <td><?= date('m-d-Y', strtotime($r['check_in'])) ?></td>
        </tr>
      <?php endforeach; ?>
      <?php if (!$rows): ?>
        <tr><td colspan="4" class="text-center text-body-secondary py-4">No check-ins yet.</td></tr>
      <?php endif; ?>
    </tbody>
  </table>
</div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>