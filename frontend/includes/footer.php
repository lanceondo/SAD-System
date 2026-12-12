<?php $base = $base ?? ''; ?>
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

<div class="modal fade" id="deleteMemberModal" tabindex="-1" aria-labelledby="deleteMemberLabel" aria-hidden="true">
  <div class="modal-dialog modal-dialog-centered">
    <form class="modal-content" action="<?= $base ?>actions/member-delete.php" method="post">
      <input type="hidden" name="member_id" id="dmId">
      <div class="modal-header">
        <h2 class="modal-title fs-5" id="deleteMemberLabel">Move member to Trash Bin</h2>
        <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
      </div>
      <div class="modal-body">
        <p class="mb-2">Move <strong id="dmName"></strong> to the Trash Bin?</p>
        <p class="text-body-secondary small mb-0">
          They will be hidden from active lists and kiosk check-ins. You can restore them anytime within 30 days.
        </p>
      </div>
      <div class="modal-footer">
        <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
        <button type="submit" class="btn btn-danger">Move to Trash</button>
      </div>
    </form>
  </div>
</div>

<?php require __DIR__ . '/scripts.php'; ?>
<script>
  document.addEventListener('DOMContentLoaded', () => {
    const modal = document.getElementById('editMemberModal');
    if (modal) {
      modal.addEventListener('show.bs.modal', (e) => {
        const b = e.relatedTarget;
        if (!b) return;
        const set = (id, val) => {
          const el = document.getElementById(id);
          if (el) el.value = val || '';
        };
        set('emId', b.dataset.id);
        set('emName', b.dataset.name);
        set('emPhone', b.dataset.phone);
        set('emEmail', b.dataset.email);
        set('emAddress', b.dataset.address);
      });
    }

    const delModal = document.getElementById('deleteMemberModal');
    if (delModal) {
      delModal.addEventListener('show.bs.modal', (e) => {
        const b = e.relatedTarget;
        if (!b) return;
        document.getElementById('dmId').value = b.dataset.id || '';
        document.getElementById('dmName').textContent = b.dataset.name || '';
      });
    }
  });
</script>

