<?php
$role = 'staff';
$active = 'payments';
$title = 'Payments';
$base = '../';
require __DIR__ . '/../includes/header.php';
?>
<form class="input-group mb-4" role="search" data-filter-table="#paymentsTable">
  <input type="search" class="form-control" placeholder="Search for a name" aria-label="Search payments">
  <button class="btn btn-outline-secondary" type="submit">Search</button>
</form><div class="card shadow-sm "><div class="card-body p-0"><div class="table-responsive">
  <table class="table table-striped table-hover align-middle mb-0" id="paymentsTable">
    <thead class="table-light"><tr><th scope="col">Transactions</th><th scope="col">Sales</th><th scope="col">Type</th><th scope="col">Method</th><th scope="col">Date</th></tr></thead>
    <tbody><tr><td>Maria Santos</td><td>&#8369;1,000</td><td>Monthly</td><td>Cash</td><td>12-11-2026</td></tr><tr><td>Juan Dela Cruz</td><td>&#8369;2,700</td><td>Quarterly</td><td>Online</td><td>12-10-2026</td></tr><tr><td>Ana Reyes</td><td>&#8369;9,600</td><td>Annually</td><td>Cash</td><td>12-09-2026</td></tr><tr><td>Carlo Mendoza</td><td>&#8369;1,000</td><td>Monthly</td><td>Online</td><td>12-08-2026</td></tr><tr><td>Liza Ramos</td><td>&#8369;2,700</td><td>Quarterly</td><td>Cash</td><td>12-11-2026</td></tr><tr><td>Miguel Torres</td><td>&#8369;9,600</td><td>Annually</td><td>Online</td><td>12-10-2026</td></tr><tr><td>Grace Bautista</td><td>&#8369;1,000</td><td>Monthly</td><td>Cash</td><td>12-09-2026</td></tr><tr><td>Paolo Garcia</td><td>&#8369;2,700</td><td>Quarterly</td><td>Online</td><td>12-08-2026</td></tr><tr><td>Nina Cruz</td><td>&#8369;9,600</td><td>Annually</td><td>Cash</td><td>12-11-2026</td></tr><tr><td>Rafael Aquino</td><td>&#8369;1,000</td><td>Monthly</td><td>Online</td><td>12-10-2026</td></tr><tr><td>Sofia Lim</td><td>&#8369;2,700</td><td>Quarterly</td><td>Cash</td><td>12-09-2026</td></tr><tr><td>Daniel Flores</td><td>&#8369;9,600</td><td>Annually</td><td>Online</td><td>12-08-2026</td></tr></tbody><tfoot class="table-light"><tr><th scope="row" colspan="4" class="text-end">Total sale</th><td class="fw-semibold">&#8369;53,200</td></tr></tfoot>
  </table>
</div></div></div>

<?php require __DIR__ . '/../includes/footer.php'; ?>
