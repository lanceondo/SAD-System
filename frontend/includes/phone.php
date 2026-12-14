<?php
// Returns the number as 09XXXXXXXXX (mobile) or 0XXXXXXXXX (landline), or null if invalid.
function normalize_ph_phone(string $raw): ?string
{
    $d = preg_replace('/[\s\-().]/', '', $raw);

    // Mobile: 09xx xxx xxxx, +63 9xx xxx xxxx, 63 9xx...
    if (preg_match('/^(?:\+63|63|0)(9\d{9})$/', $d, $m)) {
        return '0' . $m[1];
    }
    // Landline: (02) 8xxx xxxx or area code + 7 digits (e.g. 049 xxx xxxx)
    if (preg_match('/^(?:\+63|63|0)([2-8]\d{8})$/', $d, $m)) {
        return '0' . $m[1];
    }
    return null;
}