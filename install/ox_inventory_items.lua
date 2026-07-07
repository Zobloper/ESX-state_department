-- ════════════════════════════════════════════════════════════════════
--  Add this entry to:  ox_inventory/data/items.lua
--  (place it inside the returned table, like any other item)
-- ════════════════════════════════════════════════════════════════════

['passport'] = {
    label = 'U.S. Passport',
    weight = 50,
    stack = false,        -- each passport is unique (carries metadata)
    close = true,         -- close the inventory when used
    consume = 0,          -- using it does NOT remove it
    description = 'United States of America passport',
    client = {
        -- opens the passport NUI from the state_department resource
        export = 'state_department.openPassport'
    }
},

-- ────────────────────────────────────────────────────────────────────
-- OPTIONAL: nicer metadata labels in the item tooltip.
-- Add this to a CLIENT script of your choice (e.g. ox_inventory's
-- client or your own), so custom fields render with friendly names:
--
--   exports.ox_inventory:displayMetadata({
--       passport_number = 'Passport No.',
--       firstname       = 'Given names',
--       lastname        = 'Surname',
--       dob             = 'Date of birth',
--       birthplace      = 'Place of birth',
--       expiry_date     = 'Expires',
--   })
-- ────────────────────────────────────────────────────────────────────
