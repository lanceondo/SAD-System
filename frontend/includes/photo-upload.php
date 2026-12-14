<?php
const MEMBER_PHOTO_DIR = 'uploads/members';
const MEMBER_PHOTO_MAX = 8 * 1024 * 1024;

// Returns a relative path like "uploads/members/abc.jpg", or null if no file was chosen.
function save_member_photo(array $f): ?string
{
    $err = $f['error'] ?? UPLOAD_ERR_NO_FILE;
    if ($err === UPLOAD_ERR_NO_FILE) {
        return null;
    }
    if ($err === UPLOAD_ERR_INI_SIZE || $err === UPLOAD_ERR_FORM_SIZE) {
        throw new RuntimeException('The photo is too large (max 8 MB).');
    }
    if ($err !== UPLOAD_ERR_OK) {
        throw new RuntimeException('The photo could not be uploaded.');
    }
    if ($f['size'] > MEMBER_PHOTO_MAX) {
        throw new RuntimeException('The photo is too large (max 8 MB).');
    }

    $info = @getimagesize($f['tmp_name']);
    $ext  = [IMAGETYPE_JPEG => 'jpg', IMAGETYPE_PNG => 'png', IMAGETYPE_WEBP => 'webp'][$info[2] ?? 0] ?? null;
    if (!$ext) {
        throw new RuntimeException('Photo must be a JPG, PNG or WebP image.');
    }

    $dir = __DIR__ . '/../' . MEMBER_PHOTO_DIR;
    if (!is_dir($dir) && !mkdir($dir, 0775, true)) {
        throw new RuntimeException('Photo folder is not writable.');
    }

    $name = bin2hex(random_bytes(16)) . '.' . $ext;
    if (!move_uploaded_file($f['tmp_name'], $dir . '/' . $name)) {
        throw new RuntimeException('Photo folder is not writable.');
    }
    return MEMBER_PHOTO_DIR . '/' . $name;
}

function delete_member_photo(?string $rel): void
{
    if ($rel && str_starts_with($rel, MEMBER_PHOTO_DIR . '/') && !str_contains($rel, '..')) {
        @unlink(__DIR__ . '/../' . $rel);
    }
}