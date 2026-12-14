<?php
$role = 'admin'; $active = 'plans'; $title = 'Edit plans'; $base = '../';

require __DIR__ . '/../backend/config/db.php';
require_once __DIR__ . '/../includes/auth.php';
require_role($role, $base);   // check the login first, then connect as that role
$pdo = getDbConnection();
$plans = $pdo->query('SELECT * FROM fn_get_plans()')->fetchAll();

function duration_label(int $days): string {
    if ($days === 1)    return '1 day';
    if ($days % 365 === 0) return ($days / 365 * 12) . ' months';
    if ($days % 30 === 0)  return ($days / 30) . ($days === 30 ? ' month' : ' months');
    return $days . ' days';
}

require __DIR__ . '/../includes/header.php';
?>
<?php if (isset($_GET['saved'])): ?>
  <div class="alert alert-success">Prices saved.</div>
<?php endif; ?>
<div class="card shadow-sm">
  <div class="card-body">
    <form action="../actions/plans-save.php" method="post">
      <div class="table-responsive">
        <table class="table align-middle mb-0">
          <thead class="table-light">
            <tr><th scope="col">Plan</th><th scope="col">Duration</th><th scope="col" style="width:16rem">Price</th></tr>
          </thead>
          <tbody>
            <?php foreach ($plans as $plan): ?>
              <tr>
                <td class="fw-medium"><?= htmlspecialchars($plan['plan_name']) ?></td>
                <td><?= duration_label((int) $plan['duration_days']) ?></td>
                <td>
                  <label class="visually-hidden" for="price-<?= (int) $plan['plan_id'] ?>"><?= htmlspecialchars($plan['plan_name']) ?> price</label>
                  <div class="input-group">
                    <span class="input-group-text">&#8369;</span>
                    <input class="form-control" id="price-<?= (int) $plan['plan_id'] ?>" name="prices[<?= (int) $plan['plan_id'] ?>]"
                           type="number" min="0" step="0.01" value="<?= htmlspecialchars((string) $plan['price']) ?>" required>
                  </div>
                </td>
              </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>
      <div class="text-end mt-4">
        <button type="submit" class="btn btn-primary px-4">Save prices</button>
      </div>
    </form>
  </div>
</div>
<?php require __DIR__ . '/../includes/footer.php'; ?>