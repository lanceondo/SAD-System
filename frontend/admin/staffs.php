<?php
$role = 'admin';
$active = 'staffs';
$title = 'Staffs';
$base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();

$staff = $pdo->query(
    "SELECT staff_id, first_name || ' ' || last_name AS full_name, username
     FROM staff WHERE account_status = 'Active' ORDER BY staff_id"
)->fetchAll();

$archivedStaff = $pdo->query(
    "SELECT staff_id, first_name || ' ' || last_name AS full_name, username
     FROM staff WHERE account_status = 'Inactive' ORDER BY staff_id"
)->fetchAll();

$current = $pdo->query(
    "SELECT s.first_name || ' ' || s.last_name AS full_name, l.logged_at
     FROM staff s
     JOIN LATERAL (
         SELECT activity_type, logged_at FROM activity_log
         WHERE staff_id = s.staff_id AND activity_type IN ('LOGIN', 'LOGOUT')
         ORDER BY logged_at DESC, log_id DESC LIMIT 1
     ) l ON true
     WHERE l.activity_type = 'LOGIN' AND l.logged_at::date = CURRENT_DATE
       AND s.account_status = 'Active'
     ORDER BY l.logged_at"
)->fetchAll();

$history = $pdo->query(
    "SELECT full_name, description, logged_at FROM (
         SELECT s.first_name || ' ' || s.last_name AS full_name, a.description, a.logged_at, a.log_id
         FROM activity_log a
         JOIN staff s ON s.staff_id = a.staff_id

         UNION ALL

         SELECT s.first_name || ' ' || s.last_name,
                'No logout (forgot to log out)',
                l.logged_at::date + TIME '23:59:59',
                0
         FROM activity_log l
         JOIN staff s ON s.staff_id = l.staff_id
         WHERE l.activity_type = 'LOGIN'
           AND l.logged_at::date < CURRENT_DATE
           AND l.log_id = (SELECT MAX(x.log_id) FROM activity_log x
                           WHERE x.staff_id = l.staff_id AND x.activity_type = 'LOGIN'
                             AND x.logged_at::date = l.logged_at::date)
           AND NOT EXISTS (SELECT 1 FROM activity_log o
                           WHERE o.staff_id = l.staff_id AND o.activity_type = 'LOGOUT'
                             AND o.logged_at > l.logged_at
                             AND o.logged_at::date = l.logged_at::date)
     ) t
     ORDER BY logged_at DESC, log_id DESC
     LIMIT 300"
)->fetchAll();

$messages = [
    'added'    => ['success', 'Staff member added.'],
    'reset'    => ['success', 'Password reset.'],
    'taken'    => ['danger',  'That username is already taken. Please choose another.'],
    'archived' => ['success', 'Staff archived. They can no longer log in.'],
    'restored' => ['success', 'Staff restored. They can log in again.'],
    'last'     => ['danger',  'You cannot archive the last active staff account.'],
];
$note = $messages[$_GET['msg'] ?? ''] ?? null;

require __DIR__ . '/../includes/header.php';
?>
<?php if ($note): ?>
  <div class="alert alert-<?= $note[0] ?>"><?= htmlspecialchars($note[1]) ?></div>
<?php endif; ?>

<section class="card shadow-sm mb-4"><div class="card-body">
  <div class="d-flex flex-column flex-sm-row gap-3 justify-content-between mb-3">
    <h2 class="h5 mb-0">Staffs</h2>
    <div class="d-flex gap-2 flex-grow-1 justify-content-sm-end">
      <form class="input-group" style="max-width:28rem" role="search" data-filter-table="#staffTable">
        <input type="search" class="form-control" placeholder="Search staff" aria-label="Search staff">
        <button class="btn btn-outline-secondary" type="submit">Search</button>
      </form>
      <button class="btn btn-primary text-nowrap" type="button" data-bs-toggle="modal" data-bs-target="#addStaffModal">Add staff</button>
    </div>
  </div>
  <div class="table-responsive">
    <table class="table table-striped table-hover align-middle mb-0" id="staffTable">
      <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Username</th><th scope="col" class="text-end"></th></tr></thead>
      <tbody>
        <?php foreach ($staff as $s): ?>
          <tr>
            <td><?= htmlspecialchars($s['full_name']) ?></td>
            <td><?= htmlspecialchars($s['username']) ?></td>
            <td class="text-end text-nowrap">
              <button class="btn btn-outline-secondary btn-sm me-1" type="button" data-bs-toggle="modal" data-bs-target="#resetModal"
                data-id="<?= (int) $s['staff_id'] ?>" data-name="<?= htmlspecialchars($s['full_name']) ?>">Reset password</button>
              <button class="btn btn-outline-danger btn-sm" type="button" data-bs-toggle="modal" data-bs-target="#archiveStaffModal"
                data-id="<?= (int) $s['staff_id'] ?>" data-name="<?= htmlspecialchars($s['full_name']) ?>">Archive</button>
            </td>
          </tr>
        <?php endforeach; ?>
      </tbody>
    </table>
  </div>
</div></section>

<section class="card shadow-sm mb-4"><div class="card-body"><h2 class="h5 mb-3">Current (<?= date('m-d-Y') ?>)</h2>
  <div class="table-responsive">
    <table class="table table-striped table-hover align-middle mb-0" id="currentTable">
      <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Login</th></tr></thead>
      <tbody>
        <?php foreach ($current as $c): ?>
          <tr><td><?= htmlspecialchars($c['full_name']) ?></td><td><?= date('g:i A', strtotime($c['logged_at'])) ?></td></tr>
        <?php endforeach; ?>
        <?php if (!$current): ?>
          <tr><td colspan="2" class="text-center text-body-secondary py-4">No staff are logged in.</td></tr>
        <?php endif; ?>
      </tbody>
    </table>
  </div>
</div></section>

<section class="card shadow-sm mb-4"><div class="card-body">
  <div class="d-flex flex-column flex-sm-row gap-3 justify-content-between mb-3"><h2 class="h5 mb-0">History</h2>
    <form class="input-group" style="max-width:28rem" role="search" data-filter-table="#historyTable">
      <input type="search" class="form-control" placeholder="Search history" aria-label="Search history">
      <button class="btn btn-outline-secondary" type="submit">Search</button>
    </form>
  </div>
  <div class="table-responsive">
    <table class="table table-striped table-hover align-middle mb-0" id="historyTable">
      <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Activity</th><th scope="col">Date</th><th scope="col">Time</th></tr></thead>
      <tbody>
        <?php foreach ($history as $h): ?>
          <tr>
            <td><?= htmlspecialchars($h['full_name']) ?></td>
            <td><?= htmlspecialchars($h['description']) ?></td>
            <td><?= date('m-d-Y', strtotime($h['logged_at'])) ?></td>
            <td><?= date('g:i A', strtotime($h['logged_at'])) ?></td>
          </tr>
        <?php endforeach; ?>
        <?php if (!$history): ?>
          <tr><td colspan="4" class="text-center text-body-secondary py-4">No activity yet.</td></tr>
        <?php endif; ?>
      </tbody>
    </table>
  </div>
</div></section>

<?php if ($archivedStaff): ?>
<section class="card shadow-sm mb-4"><div class="card-body"><h2 class="h5 mb-3">Archived staff</h2>
  <div class="table-responsive">
    <table class="table table-striped table-hover align-middle mb-0">
      <thead class="table-light"><tr><th scope="col">Name</th><th scope="col">Username</th><th scope="col" class="text-end"></th></tr></thead>
      <tbody>
        <?php foreach ($archivedStaff as $a): ?>
          <tr>
            <td><?= htmlspecialchars($a['full_name']) ?></td>
            <td><?= htmlspecialchars($a['username']) ?></td>
            <td class="text-end">
              <form action="../actions/staff-archive.php" method="post" class="d-inline">
                <input type="hidden" name="staff_id" value="<?= (int) $a['staff_id'] ?>">
                <input type="hidden" name="action" value="restore">
                <button class="btn btn-outline-secondary btn-sm" type="submit">Restore</button>
              </form>
            </td>
          </tr>
        <?php endforeach; ?>
      </tbody>
    </table>
  </div>
</div></section>
<?php endif; ?>

<div class="modal fade" id="addStaffModal" tabindex="-1" aria-labelledby="addStaffLabel" aria-hidden="true">
  <div class="modal-dialog">
    <form class="modal-content" action="../actions/staff-add.php" method="post">
      <div class="modal-header"><h2 class="modal-title fs-5" id="addStaffLabel">Add staff</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button></div>
      <div class="modal-body vstack gap-3">
        <div><label class="form-label" for="asName">Full name</label><input class="form-control" id="asName" name="name" required></div>
        <div><label class="form-label" for="asUser">Username</label><input class="form-control" id="asUser" name="username" autocomplete="off" required></div>
        <div><label class="form-label" for="asPass">Temporary password</label><input class="form-control" id="asPass" name="password" type="password" minlength="6" autocomplete="new-password" required>
          <div class="form-text">At least 6 characters.</div></div>
      </div>
      <div class="modal-footer"><button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Save staff</button></div>
    </form>
  </div>
</div>

<div class="modal fade" id="resetModal" tabindex="-1" aria-labelledby="resetLabel" aria-hidden="true">
  <div class="modal-dialog">
    <form class="modal-content" action="../actions/staff-reset.php" method="post">
      <input type="hidden" name="staff_id" id="resetId">
      <div class="modal-header"><h2 class="modal-title fs-5" id="resetLabel">Reset password</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button></div>
      <div class="modal-body vstack gap-3">
        <p class="mb-0">Set a new password for <strong id="resetName"></strong>.</p>
        <div><label class="form-label" for="resetPass">New password</label><input class="form-control" id="resetPass" name="password" type="password" minlength="6" autocomplete="new-password" required></div>
      </div>
      <div class="modal-footer"><button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Reset password</button></div>
    </form>
  </div>
</div>

<div class="modal fade" id="archiveStaffModal" tabindex="-1" aria-labelledby="archiveStaffLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered">
    <form class="modal-content" action="../actions/staff-archive.php" method="post">
      <input type="hidden" name="staff_id" id="archiveStaffId">
      <input type="hidden" name="action" value="archive">
      <div class="modal-header"><h2 class="modal-title fs-5" id="archiveStaffLabel">Archive staff</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button></div>
      <div class="modal-body">
        <p class="mb-2">Archive <strong id="archiveStaffName"></strong>?</p>
        <p class="small text-body-secondary mb-0">They will no longer be able to log in. Their past payments and history stay on record, and you can restore them anytime.</p>
      </div>
      <div class="modal-footer"><button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-danger">Yes, archive.</button></div>
    </form>
  </div>
</div>
<script>
  document.getElementById('resetModal').addEventListener('show.bs.modal', (e) => {
    document.getElementById('resetId').value = e.relatedTarget.dataset.id;
    document.getElementById('resetName').textContent = e.relatedTarget.dataset.name;
    document.getElementById('resetPass').value = '';
  });
  document.getElementById('archiveStaffModal').addEventListener('show.bs.modal', (e) => {
    document.getElementById('archiveStaffId').value = e.relatedTarget.dataset.id;
    document.getElementById('archiveStaffName').textContent = e.relatedTarget.dataset.name;
  });
  if (location.search.includes('msg=')) history.replaceState(null, '', 'staffs.php');
</script>
<?php require __DIR__ . '/../includes/footer.php'; ?>