</div>
  </main>

  </div><!-- /.row -->
</div>

<div class="modal fade" id="addMemberModal" tabindex="-1" aria-labelledby="addMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-scrollable">
    <form class="modal-content" action="<?= $base ?>actions/member-add.php" method="post" enctype="multipart/form-data" data-contact-group>
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="addMemberLabel">Add a member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body vstack gap-3">
        <?php $p = 'am'; $contact = true; require __DIR__ . '/member-fields.php'; ?>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Save member</button>
      </div>
    </form>
  </div>
</div>

<div class="modal fade" id="editMemberModal" tabindex="-1" aria-labelledby="editMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-scrollable">
    <form class="modal-content" action="<?= $base ?>actions/member-edit.php" method="post" enctype="multipart/form-data" data-contact-group>
      <input type="hidden" name="member_id" id="emId">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="editMemberLabel">Edit member</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body vstack gap-3">
        <?php $p = 'em'; $contact = true; require __DIR__ . '/member-fields.php'; ?>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-primary">Save changes</button>
      </div>
    </form>
  </div>
</div>

<?php
// Shows once, right after a member is registered
$flash = $_SESSION['flash_member'] ?? null;
unset($_SESSION['flash_member']);
if ($flash): ?>
<div class="modal fade" id="memberAddedModal" tabindex="-1" aria-labelledby="memberAddedLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered" style="max-width:26rem">
    <div class="modal-content text-center">
      <div class="modal-body p-4">
        <div class="mx-auto mb-3 d-flex align-items-center justify-content-center rounded-circle bg-success-subtle text-success fs-2" style="width:4rem;height:4rem">&#10003;</div>
        <h2 class="h4 fw-bold mb-1" id="memberAddedLabel">Member registered</h2>
        <p class="fs-5 fw-semibold mb-0"><?= htmlspecialchars($flash['name']) ?></p>
        <p class="text-body-secondary mb-3">Member ID: <span class="font-monospace"><?= htmlspecialchars($flash['code']) ?></span></p>
        <?php if (($role ?? '') === 'staff'): ?>
          <p class="small text-body-secondary mb-0">Next step: record their first payment so they can check in at the kiosk.</p>
        <?php endif; ?>
      </div>
      <div class="modal-footer justify-content-center">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Close</button>
        <?php if (($role ?? '') === 'staff'): ?>
          <a class="btn btn-primary" href="member-profile.php?id=<?= (int) $flash['id'] ?>">Record payment</a>
        <?php else: ?>
          <a class="btn btn-primary" href="member-profile.php?id=<?= (int) $flash['id'] ?>">View profile</a>
        <?php endif; ?>
      </div>
    </div>
  </div>
</div>
<?php endif; ?>

<?php
$flashError = $_SESSION['flash_error'] ?? null;
unset($_SESSION['flash_error']);
if ($flashError): ?>
<div class="modal fade" id="errorModal" tabindex="-1" aria-labelledby="errorLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered" style="max-width:26rem">
    <div class="modal-content text-center">
      <div class="modal-body p-4">
        <div class="mx-auto mb-3 d-flex align-items-center justify-content-center rounded-circle bg-danger-subtle text-danger fs-2" style="width:4rem;height:4rem">!</div>
        <h2 class="h5 fw-bold mb-2" id="errorLabel">Couldn't save</h2>
        <p class="mb-0"><?= htmlspecialchars($flashError) ?></p>
      </div>
      <div class="modal-footer justify-content-center">
        <button type="button" class="btn btn-primary px-4" data-bs-dismiss="modal">OK</button>
      </div>
    </div>
  </div>
</div>
<?php endif; ?>

<?php require __DIR__ . '/scripts.php'; ?>
<script>
  document.addEventListener('DOMContentLoaded', () => {
    const BASE = '<?= $base ?>';
    const API = 'https://psgc.gitlab.io/api';

    const getList = async (path) => {
      try { const r = await fetch(API + path); return r.ok ? await r.json() : []; }
      catch { return []; }
    };
    const fill = (sel, items, label) => {
      sel.replaceChildren(new Option(label, ''));
      items.sort((a, b) => a.name.localeCompare(b.name)).forEach(i => {
        const o = new Option(i.name, i.name);
        o.dataset.code = i.code;
        sel.add(o);
      });
      sel.disabled = items.length === 0;
    };
    const reset = (sel, label) => { sel.replaceChildren(new Option(label, '')); sel.disabled = true; };
    const codeOf = (sel) => sel.selectedOptions[0]?.dataset.code;

    // Cascading Philippine address (Region > Province > City > Barangay)
    const groups = new Map();
    document.querySelectorAll('[data-ph-address]').forEach(g => {
      const [reg, prov, city, brgy] = ['region', 'province', 'city', 'barangay']
        .map(n => g.querySelector(`[name=${n}]`));
      let loaded = false;
      groups.set(g, async () => {
        if (loaded) return;
        loaded = true;
        fill(reg, await getList('/regions/'), 'Select region');
      });

      reg.addEventListener('change', async () => {
        reset(prov, 'Select province'); reset(city, 'Select city / municipality'); reset(brgy, 'Select barangay');
        const c = codeOf(reg);
        if (!c) return;
        const provs = await getList(`/regions/${c}/provinces/`);
        if (provs.length) {
          fill(prov, provs, 'Select province');
        } else { // e.g. Metro Manila has no provinces
          prov.replaceChildren(new Option('None for this region', ''));
          fill(city, await getList(`/regions/${c}/cities-municipalities/`), 'Select city / municipality');
        }
      });
      prov.addEventListener('change', async () => {
        reset(city, 'Select city / municipality'); reset(brgy, 'Select barangay');
        const c = codeOf(prov);
        if (c) fill(city, await getList(`/provinces/${c}/cities-municipalities/`), 'Select city / municipality');
      });
      city.addEventListener('change', async () => {
        reset(brgy, 'Select barangay');
        const c = codeOf(city);
        if (c) fill(brgy, await getList(`/cities-municipalities/${c}/barangays/`), 'Select barangay');
      });
    });

    // Add form loads right away
    const addGroup = document.getElementById('amAddrFields');
    if (addGroup) groups.get(addGroup)();

    // Edit form: address only changes if "Change address" is ticked
    const editGroup = document.getElementById('emAddrFields');
    const changeBox = document.getElementById('emChangeAddr');
    if (editGroup && changeBox) {
      changeBox.addEventListener('change', () => {
        editGroup.classList.toggle('d-none', !changeBox.checked);
        editGroup.querySelectorAll('select, input').forEach(el => el.required = changeBox.checked);
        if (changeBox.checked) groups.get(editGroup)();
      });
    }

    // Fill the edit modal
    const modal = document.getElementById('editMemberModal');
    if (modal) {
      modal.addEventListener('show.bs.modal', (e) => {
        const b = e.relatedTarget;
        if (!b) return;
        const set = (id, val) => { const el = document.getElementById(id); if (el) el.value = val || ''; };
        set('emId', b.dataset.id);
        set('emFirst', b.dataset.first);
        set('emLast', b.dataset.last);
        set('emPhone', b.dataset.phone);
        set('emEmail', b.dataset.email);
        set('emPhoto', '');
        document.querySelectorAll('#editMemberModal .is-invalid').forEach(el => el.classList.remove('is-invalid'));
        document.getElementById('emCurrentAddress').textContent = b.dataset.address || '—';
        document.getElementById('emPhotoPreview').src =
          BASE + (b.dataset.photo || 'assets/img/avatar.svg');
        if (changeBox.checked) { changeBox.checked = false; changeBox.dispatchEvent(new Event('change')); }
        modal.querySelector('form').dispatchEvent(new Event('input'));
      });
    }

    const added = document.getElementById('memberAddedModal');
    if (added) new bootstrap.Modal(added).show();
  });

  // Names: letters and spaces only, max 50
  const nameOk = (v) => /^[\p{L}\p{M}]+(?: [\p{L}\p{M}]+)*$/u.test(v.trim());
  document.querySelectorAll('[data-ph-name]').forEach(inp => {
    inp.addEventListener('input', () => {
      const cleaned = inp.value.replace(/[^\p{L}\p{M} ]/gu, '').replace(/^ +/, '').replace(/ {2,}/g, ' ').slice(0, 50);
      inp.classList.toggle('is-invalid', cleaned !== inp.value);   // flash red if something was stripped
      inp.value = cleaned;
      if (!inp.classList.contains('is-invalid')) return;
      setTimeout(() => { if (nameOk(inp.value) || inp.value === '') inp.classList.remove('is-invalid'); }, 1500);
    });
  });

  document.querySelectorAll('form[data-contact-group]').forEach(form => {
    form.addEventListener('submit', (e) => {
      for (const inp of form.querySelectorAll('[data-ph-name]')) {
        if (!nameOk(inp.value)) {
          e.preventDefault();
          e.stopImmediatePropagation();
          inp.classList.add('is-invalid');
          inp.focus();
          return;
        }
      }
    });
  });

  // Phone: digits only, max 11, must start with 09
  const phoneOk = (v) => /^09\d{9}$/.test(v);
  document.querySelectorAll('[data-ph-phone]').forEach(inp => {
    const msg = inp.nextElementSibling;
    const defaultMsg = msg ? msg.textContent : '';
    inp.addEventListener('input', () => {
      inp.value = inp.value.replace(/\D/g, '').slice(0, 11);
      if (msg) msg.textContent = defaultMsg
      inp.classList.toggle('is-invalid', inp.value !== '' && !'09'.startsWith(inp.value.slice(0, 2)));
    });
    inp.addEventListener('blur', () => {
      inp.classList.toggle('is-invalid', inp.value !== '' && !phoneOk(inp.value));
    });
  });

  document.querySelectorAll('form[data-contact-group]').forEach(form => {
    form.addEventListener('submit', (e) => {
      const phone = form.querySelector('[data-ph-phone]');
      const email = form.querySelector('[name=email]');
      if (!phone) return;
      const msg = phone.nextElementSibling;
      let bad = null;
      if (phone.value === '' && email.value.trim() === '') bad = 'Phone or email is required.';
      else if (phone.value !== '' && !phoneOk(phone.value)) bad = 'Enter 11 digits starting with 09.';
      if (bad) {
        e.preventDefault();
        e.stopImmediatePropagation();
        msg.textContent = bad;
        phone.classList.add('is-invalid');
        phone.focus();
      }
    });
  });

  const errorModal = document.getElementById('errorModal');
  if (errorModal) new bootstrap.Modal(errorModal).show();
</script>