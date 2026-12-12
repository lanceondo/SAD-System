// Client-side filtering for any <form data-filter-table="#tableId">
document.querySelectorAll("form[data-filter-table]").forEach((form) => {
  const table = document.querySelector(form.dataset.filterTable);
  const input = form.querySelector("input");
  if (!table || !input) return;
  const filter = () => {
    const q = input.value.trim().toLowerCase();
    table.querySelectorAll("tbody tr").forEach((tr) => {
      tr.hidden = q !== "" && !tr.textContent.toLowerCase().includes(q);
    });
  };
  form.addEventListener("submit", (e) => { e.preventDefault(); filter(); });
  input.addEventListener("input", filter);
});

// Prefill the edit-member modal from the clicked button's data-* attributes
const editModal = document.getElementById("editMemberModal");
if (editModal) {
  editModal.addEventListener("show.bs.modal", (e) => {
    const b = e.relatedTarget;
    if (!b) return;
    const set = (sel, val) => {
      const el = editModal.querySelector(sel);
      if (el) el.value = val || "";
    };
    set("#emId", b.dataset.id);
    set("#emName", b.dataset.name);
    set("#emPhone", b.dataset.phone);
    set("#emEmail", b.dataset.email);
    set("#emAddress", b.dataset.address);
    set("#emPhoto", "");
    const prev = editModal.querySelector("#emPhotoPreview");
    if (prev) prev.src = b.dataset.photo || prev.dataset.default || prev.src;
    editModal.querySelector("form").dispatchEvent(new Event("input"));
  });
}

// Photo preview for any <input type="file" data-preview="#imgSelector">
document.querySelectorAll("input[type=file][data-preview]").forEach((input) => {
  const img = document.querySelector(input.dataset.preview);
  if (!img) return;
  img.dataset.default = img.getAttribute("src");
  input.addEventListener("change", () => {
    const file = input.files && input.files[0];
    img.src = file ? URL.createObjectURL(file) : img.dataset.default;
  });
});

// Phone or email: at least one is required
document.querySelectorAll("form[data-contact-group]").forEach((form) => {
  const phone = form.querySelector("input[name=phone]");
  const email = form.querySelector("input[name=email]");
  if (!phone || !email) return;
  const sync = () => {
    const none = phone.value.trim() === "" && email.value.trim() === "";
    phone.required = none;
    email.required = none;
  };
  form.addEventListener("input", sync);
  sync();
});