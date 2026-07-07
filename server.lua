local ESX = exports['es_extended']:getSharedObject()

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------

local function genPassportNumber()
    local digits = ''
    for _ = 1, Config.PassportDigits do
        digits = digits .. tostring(math.random(0, 9))
    end
    return Config.PassportPrefix .. digits
end

local function uniquePassportNumber()
    for _ = 1, 25 do
        local num = genPassportNumber()
        local row = MySQL.scalar.await(
            'SELECT 1 FROM state_passports WHERE passport_number = ?', { num })
        if not row then return num end
    end
    -- extremely unlikely fallback
    return Config.PassportPrefix .. tostring(os.time())
end

-- Pull the registered character info from the ESX users table.
local function getCharacter(identifier)
    local row = MySQL.single.await(
        'SELECT firstname, lastname, dateofbirth, sex FROM users WHERE identifier = ?',
        { identifier })
    if not row then return nil end
    return {
        firstname = row.firstname or 'JOHN',
        lastname  = row.lastname  or 'DOE',
        dob       = row.dateofbirth or '01/01/1990',
        sex       = (row.sex == 'f' or row.sex == 'F') and 'F' or 'M',
    }
end

-- Override this to plug in a mugshot resource if you have one.
local function getPhoto(_source, _identifier)
    return Config.DefaultPhoto
end

local function hasActivePassport(identifier)
    local row = MySQL.scalar.await([[
        SELECT 1 FROM state_passports
        WHERE identifier = ? AND revoked = 0 AND expiry_date > NOW()
        LIMIT 1
    ]], { identifier })
    return row ~= nil
end

local function depositToSociety(amount)
    if not Config.SocietyDeposit then return end
    TriggerEvent('esx_addonaccount:getSharedAccount', 'society_' .. Config.Job, function(account)
        if account then account.addMoney(amount) end
    end)
end

-- Build the metadata table that lives on the ox_inventory item.
local function buildMetadata(char, birthplace, photo, number)
    local issue  = os.time()
    local expiry = issue + (Config.ValidYears * 365 * 24 * 60 * 60)
    return {
        passport_number = number,
        firstname       = char.firstname,
        lastname        = char.lastname,
        dob             = char.dob,
        sex             = char.sex,
        nationality     = 'United States of America',
        birthplace      = birthplace or 'Los Santos, SA',
        authority       = 'United States Department of State',
        photo           = photo,
        issue_ts        = issue,
        expiry_ts       = expiry,
        issue_date      = os.date('%d %b %Y', issue),
        expiry_date     = os.date('%d %b %Y', expiry),
        -- shows up as the item description/label in the inventory tooltip
        description     = ('No. %s  •  %s, %s'):format(number, char.lastname, char.firstname),
    }
end

local function persist(identifier, meta)
    MySQL.insert([[
        INSERT INTO state_passports
            (passport_number, identifier, firstname, lastname, dob, sex,
             birthplace, issue_date, expiry_date, revoked)
        VALUES (?, ?, ?, ?, ?, ?, ?, FROM_UNIXTIME(?), FROM_UNIXTIME(?), 0)
    ]], {
        meta.passport_number, identifier, meta.firstname, meta.lastname,
        meta.dob, meta.sex, meta.birthplace, meta.issue_ts, meta.expiry_ts
    })
end

-- Core issuance. Returns success, message.
local function issuePassport(targetSrc, char, birthplace, charge, payerSrc)
    local xTarget = ESX.GetPlayerFromId(targetSrc)
    if not xTarget then return false, 'Recipient is not online.' end

    if Config.OneActiveOnly and hasActivePassport(xTarget.identifier) then
        return false, 'This person already holds a valid passport.'
    end

    -- payment (only for the self-service / charged flow)
    if charge and Config.Fee > 0 then
        local xPayer = ESX.GetPlayerFromId(payerSrc or targetSrc)
        if not xPayer then return false, 'Payer not found.' end
        local acc = xPayer.getAccount(Config.PaymentAccount)
        if not acc or acc.money < Config.Fee then
            return false, ('Insufficient funds. Fee is $%d (%s).'):format(Config.Fee, Config.PaymentAccount)
        end
        xPayer.removeAccountMoney(Config.PaymentAccount, Config.Fee, 'Passport fee')
        depositToSociety(Config.Fee)
    end

    local number = uniquePassportNumber()
    local photo  = getPhoto(targetSrc, xTarget.identifier)
    local meta   = buildMetadata(char, birthplace, photo, number)

    local ok = exports.ox_inventory:AddItem(targetSrc, Config.PassportItem, 1, meta)
    if not ok then
        return false, 'No inventory space for the passport.'
    end

    persist(xTarget.identifier, meta)
    return true, ('Passport %s issued to %s %s.'):format(number, char.firstname, char.lastname)
end

----------------------------------------------------------------------
-- Callbacks
----------------------------------------------------------------------

-- Kiosk preview: returns the requesting player's own character data.
lib.callback.register('state_department:getMyCharacter', function(source)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return nil end
    return getCharacter(xPlayer.identifier)
end)

-- Citizen self-service (kiosk).
lib.callback.register('state_department:issueSelf', function(source, birthplace)
    if Config.IssueMode == 'employee' then
        return false, 'Passports here are issued by a clerk only.'
    end
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return false, 'Player error.' end
    local char = getCharacter(xPlayer.identifier)
    if not char then return false, 'No character record found.' end
    return issuePassport(source, char, birthplace, true, source)
end)

-- Employee issues to a nearby citizen, possibly with edited details.
lib.callback.register('state_department:issueTo', function(source, data)
    local xClerk = ESX.GetPlayerFromId(source)
    if not xClerk or xClerk.getJob().name ~= Config.Job then
        return false, 'You are not a State Department employee.'
    end
    if Config.IssueMode == 'self' then
        return false, 'Employee issuance is disabled.'
    end

    local targetSrc = tonumber(data.target)
    local xTarget = ESX.GetPlayerFromId(targetSrc)
    if not xTarget then return false, 'No valid citizen selected.' end

    -- start from the citizen's real record, let the clerk override fields
    local char = getCharacter(xTarget.identifier) or
        { firstname = 'JOHN', lastname = 'DOE', dob = '01/01/1990', sex = 'M' }
    char.firstname = (data.firstname ~= '' and data.firstname) or char.firstname
    char.lastname  = (data.lastname  ~= '' and data.lastname)  or char.lastname
    char.dob       = (data.dob       ~= '' and data.dob)       or char.dob
    char.sex       = (data.sex == 'F' or data.sex == 'M') and data.sex or char.sex

    -- clerk-issued passports are charged to the citizen unless free
    return issuePassport(targetSrc, char, data.birthplace, Config.Fee > 0, targetSrc)
end)

-- Inspect a nearby person's passport (police / State Dept / anyone you allow).
lib.callback.register('state_department:inspectTarget', function(source, targetSrc)
    local xTarget = ESX.GetPlayerFromId(tonumber(targetSrc))
    if not xTarget then return nil end
    local items = exports.ox_inventory:GetInventoryItems(xTarget.source)
    for _, item in pairs(items or {}) do
        if item.name == Config.PassportItem and item.metadata then
            return item.metadata
        end
    end
    return nil
end)

-- Revoke a citizen's passport (State Dept only).
lib.callback.register('state_department:revoke', function(source, targetSrc)
    local xClerk = ESX.GetPlayerFromId(source)
    if not xClerk or xClerk.getJob().name ~= Config.Job then
        return false, 'Only State Department staff may revoke passports.'
    end
    local xTarget = ESX.GetPlayerFromId(tonumber(targetSrc))
    if not xTarget then return false, 'Citizen not online.' end

    local removed = exports.ox_inventory:RemoveItem(xTarget.source, Config.PassportItem, 1)
    MySQL.update([[
        UPDATE state_passports SET revoked = 1
        WHERE identifier = ? AND revoked = 0
    ]], { xTarget.identifier })

    return true, removed and 'Passport revoked and seized.' or 'Records flagged as revoked.'
end)

-- Relay: show your passport to a specific nearby player.
RegisterNetEvent('state_department:presentTo', function(targetSrc, meta)
    local src = source
    local xSrc = ESX.GetPlayerFromId(src)
    local xTgt = ESX.GetPlayerFromId(tonumber(targetSrc))
    if not xSrc or not xTgt then return end
    -- distance guard to stop spoofed remote sends
    local a = GetEntityCoords(GetPlayerPed(src))
    local b = GetEntityCoords(GetPlayerPed(targetSrc))
    if #(a - b) > 8.0 then return end
    -- verify the sender actually owns a passport (anti-spoof of metadata)
    local items = exports.ox_inventory:GetInventoryItems(src)
    local owns = false
    for _, item in pairs(items or {}) do
        if item.name == Config.PassportItem then owns = true break end
    end
    if not owns then return end
    TriggerClientEvent('state_department:receivePresented', targetSrc, meta)
end)

----------------------------------------------------------------------
-- ox_inventory: open passport on use (server registers usable item)
----------------------------------------------------------------------
-- The actual NUI open happens client-side; this just forwards metadata.
-- (Registration of the usable item is done via items.lua client export.)
