Config = {}

-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  U.S. STATE DEPARTMENT - PASSPORT ISSUANCE                        ║
-- ╚══════════════════════════════════════════════════════════════════╝

Config.Locale = 'en'

-- The job name used by State Department employees (must match the SQL job).
Config.Job = 'statedept'

-- Item name registered in ox_inventory/data/items.lua
Config.PassportItem = 'passport'

----------------------------------------------------------------------
-- ISSUANCE RULES
----------------------------------------------------------------------
Config.Fee            = 75        -- cost (in $) for a citizen self-service passport
Config.PaymentAccount = 'bank'    -- 'money' (cash) or 'bank'
Config.ValidYears     = 10        -- passport validity (US adult passports = 10y)
Config.OneActiveOnly  = true      -- a citizen may only hold one active passport at a time
Config.SocietyDeposit = true      -- deposit the fee into the State Dept society account

-- Who may issue passports?
--   'self'     = citizens use the kiosk themselves
--   'employee' = only State Dept employees may issue (to a nearby player)
--   'both'     = both flows enabled
Config.IssueMode = 'both'

-- Passport number format. %d blocks are filled with random digits.
-- Real US format is a 9-digit number; the 'USA' prefix is cosmetic for RP.
Config.PassportPrefix = 'USA'
Config.PassportDigits = 9

----------------------------------------------------------------------
-- LOCATIONS  (peds + blips)
----------------------------------------------------------------------
-- Default spot is the Mission Row PD lobby annex; move anywhere you like.
Config.Locations = {
    {
        label   = 'U.S. State Department',
        coords  = vector4(-540.5, -204.5, 38.22, 207.0), -- ped position + heading
        ped     = 's_m_m_fiboffice_01',                  -- clerk model
        blip    = { sprite = 525, color = 38, scale = 0.8 },
        kiosk   = true,   -- show the citizen self-service kiosk here
        boss    = true,   -- show the boss menu for State Dept management here
    },
}

----------------------------------------------------------------------
-- PHOTO
----------------------------------------------------------------------
-- Optional headshot URL stored on the passport. If you run a mugshot
-- resource you can wire it in server-side (see server.lua > GetPhoto).
-- Leave as a placeholder seal if you have nothing.
Config.DefaultPhoto = 'https://i.imgur.com/8Km9tLL.png' -- generic silhouette

----------------------------------------------------------------------
-- PLACE OF BIRTH OPTIONS (shown when issuing)
----------------------------------------------------------------------
Config.BirthPlaces = {
    'Los Santos, SA',
    'Las Venturas, SA',
    'San Fierro, SA',
    'Liberty City',
    'Vice City',
    'Sandy Shores, SA',
    'Paleto Bay, SA',
}

----------------------------------------------------------------------
-- NOTIFICATIONS  (uses ox_lib notify)
----------------------------------------------------------------------
Config.Notify = function(msg, type)
    lib.notify({ title = 'State Department', description = msg, type = type or 'inform' })
end
