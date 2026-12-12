<?php
$role   = $role ?? 'staff';
$active = $active ?? '';
$title  = $title ?? 'Gym';
$base   = $base ?? '';

$nav = [
    'dashboard'  => 'Dashboard',
    'members'    => 'Members',
    'activities' => 'Activities',
    'payments'   => 'Payments',
    'trash'      => 'Trash Bin',
];
if ($role === 'admin') {
    $nav['staffs'] = 'Staffs';
    $nav['plans'] = 'Plans';
}
$brand = $role === 'admin' ? 'Admin' : ($_SESSION['name'] ?? 'Staff');

require_once __DIR__ . '/auth.php';
require_role($role, $base);

require __DIR__ . '/head.php';
?>
<body>
<div class="container-fluid p-0 vh-100 d-flex flex-column overflow-hidden">

  <!-- Mobile top bar -->
  <header class="navbar bg-body border-bottom d-lg-none px-3">
    <button class="btn btn-outline-secondary" type="button" data-bs-toggle="offcanvas" data-bs-target="#sidebar" aria-controls="sidebar" aria-label="Open menu">&#9776;</button>
    <span class="navbar-brand mb-0 ms-3 fw-semibold"><?= htmlspecialchars($brand) ?></span>
  </header>

  <div class="row g-0 flex-grow-1 min-h-0">

  <!-- Fixed navigation (offcanvas below lg) -->
  <aside class="col-lg-3 col-xl-2 offcanvas-lg offcanvas-start app-sidebar bg-body border-end" tabindex="-1" id="sidebar" aria-labelledby="sidebarLabel">
    <div class="offcanvas-header border-bottom">
      <h2 class="offcanvas-title fs-5 fw-semibold mx-auto ms-lg-0" id="sidebarLabel"><?= htmlspecialchars($brand) ?></h2>
      <button type="button" class="btn-close d-lg-none" data-bs-dismiss="offcanvas" data-bs-target="#sidebar" aria-label="Close"></button>
    </div>
    <div class="offcanvas-body d-flex flex-column p-3">
      <nav aria-label="Main">
        <ul class="nav nav-pills flex-column gap-1">
          <?php foreach ($nav as $key => $label): ?>
            <li class="nav-item">
              <a class="nav-link<?= $key === $active ? ' active' : '' ?>" href="<?= $key ?>.php"<?= $key === $active ? ' aria-current="page"' : '' ?>><?= $label ?></a>
            </li>
          <?php endforeach; ?>
          <li class="nav-item">
            <button type="button" class="nav-link w-100 text-start" data-bs-toggle="modal" data-bs-target="#addMemberModal">Add a member</button>
          </li>
        </ul>
      </nav>
      <a class="btn btn-outline-secondary mt-auto" href="<?= $base ?>logout.php">Log out</a>
    </div>
  </aside>

  <!-- Scrollable right column -->
  <main class="col h-100 overflow-y-auto">
    <div class="container-xl py-4 px-3 px-lg-4">
      <h1 class="h4 mb-4"><?= htmlspecialchars($title) ?></h1>
