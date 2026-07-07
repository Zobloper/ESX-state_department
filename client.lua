local ESX = exports['es_extended']:getSharedObject()
local uiOpen = false

-- Safety: never leave NUI focus stuck. Reset on start and on stop.
AddEventHandler('onClientResourceStart', function(res)
    if res == GetCurrentResourceName() then
        uiOpen = false
        SetNuiFocus(false, false)
    end
end)
AddEventHandler('onClientResourceStop', function(res)
    if res == GetCurrentResourceName() then
        SetNuiFocus(false, false)
    end
end)

-- Manual escape hatch if a cursor ever gets stuck: type /passportclose
RegisterCommand('passportclose', function()
    uiOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
end, false)

----------------------------------------------------------------------
-- Utility
----------------------------------------------------------------------
local function isEmployee()
    local job = ESX.GetPlayerData().job
    return job and job.name == Config.Job
end

local function getClosestPlayer(maxDist)
    maxDist = maxDist or 3.0
    local myPed = PlayerPedId()
    local myCoords = GetEntityCoords(myPed)
    local closestId, closestDist = nil, maxDist
    for _, pid in ipairs(GetActivePlayers()) do
        local ped = GetPlayerPed(pid)
        if ped ~= myPed then
            local d = #(myCoords - GetEntityCoords(ped))
            if d < closestDist then
                closestDist = d
                closestId = GetPlayerServerId(pid)
            end
        end
    end
    return closestId
end

----------------------------------------------------------------------
-- NUI: open / close the passport book
----------------------------------------------------------------------
local function openPassportUI(meta, viewOnly)
    if not meta then return end
    uiOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({
        action   = 'open',
        viewOnly = viewOnly == true,
        data     = meta,
    })
end

RegisterNUICallback('close', function(_, cb)
    uiOpen = false
    SetNuiFocus(false, false)
    cb({})
end)

-- Called by ox_inventory when the passport item is used.
exports('openPassport', function(_data, slot)
    openPassportUI(slot.metadata, false)
end)

-- Show your passport to the nearest player (read-only on their screen).
RegisterCommand('showpassport', function()
    local target = getClosestPlayer(4.0)
    if not target then return Config.Notify('No one nearby to show it to.', 'error') end
    local slots = exports.ox_inventory:Search('slots', Config.PassportItem)
    local meta = slots and slots[1] and slots[1].metadata
    if not meta then return Config.Notify('You have no passport.', 'error') end
    TriggerServerEvent('state_department:presentTo', target, meta)
end, false)

RegisterNetEvent('state_department:receivePresented', function(meta)
    openPassportUI(meta, true)
end)

----------------------------------------------------------------------
-- MENUS
----------------------------------------------------------------------
local function kioskFlow()
    local char = lib.callback.await('state_department:getMyCharacter', false)
    if not char then return Config.Notify('No character record found.', 'error') end

    local options = {}
    for _, place in ipairs(Config.BirthPlaces) do
        options[#options + 1] = { value = place, label = place }
    end

    local input = lib.inputDialog('Apply for a U.S. Passport', {
        { type = 'input',  label = 'Surname',      default = char.lastname,  disabled = true },
        { type = 'input',  label = 'Given names',  default = char.firstname, disabled = true },
        { type = 'input',  label = 'Date of birth',default = char.dob,       disabled = true },
        { type = 'select', label = 'Place of birth', options = options, required = true },
        { type = 'checkbox', label = ('I agree to pay the $%d processing fee'):format(Config.Fee) },
    })
    if not input then return end
    if not input[5] then return Config.Notify('Application cancelled — fee not accepted.', 'warning') end

    local ok, msg = lib.callback.await('state_department:issueSelf', false, input[4])
    Config.Notify(msg, ok and 'success' or 'error')
end

local function employeeIssueFlow()
    local target = getClosestPlayer(3.0)
    if not target then return Config.Notify('Stand next to the citizen first.', 'error') end

    local places = {}
    for _, place in ipairs(Config.BirthPlaces) do
        places[#places + 1] = { value = place, label = place }
    end

    local input = lib.inputDialog('Issue Passport — leave blank to use the citizen record', {
        { type = 'input',  label = 'Surname (override)' },
        { type = 'input',  label = 'Given names (override)' },
        { type = 'input',  label = 'Date of birth (override)', placeholder = 'MM/DD/YYYY' },
        { type = 'select', label = 'Sex', options = {
            { value = '', label = 'Use record' }, { value = 'M', label = 'M' }, { value = 'F', label = 'F' } } },
        { type = 'select', label = 'Place of birth', options = places, required = true },
    })
    if not input then return end

    local ok, msg = lib.callback.await('state_department:issueTo', false, {
        target    = target,
        lastname  = input[1] or '',
        firstname = input[2] or '',
        dob       = input[3] or '',
        sex       = input[4] or '',
        birthplace = input[5],
    })
    Config.Notify(msg, ok and 'success' or 'error')
end

local function inspectFlow()
    local target = getClosestPlayer(3.0)
    if not target then return Config.Notify('No one nearby to inspect.', 'error') end
    local meta = lib.callback.await('state_department:inspectTarget', false, target)
    if not meta then return Config.Notify('This person is not carrying a passport.', 'warning') end
    openPassportUI(meta, true)
end

local function revokeFlow()
    local target = getClosestPlayer(3.0)
    if not target then return Config.Notify('No one nearby.', 'error') end
    local confirm = lib.alertDialog({
        header = 'Revoke passport',
        content = 'Seize and invalidate this citizen\'s passport? This cannot be undone.',
        centered = true, cancel = true,
    })
    if confirm ~= 'confirm' then return end
    local ok, msg = lib.callback.await('state_department:revoke', false, target)
    Config.Notify(msg, ok and 'success' or 'error')
end

local function openMainMenu(loc)
    local opts = {}

    if loc.kiosk and (Config.IssueMode == 'self' or Config.IssueMode == 'both') then
        opts[#opts + 1] = {
            title = 'Apply for a passport',
            description = ('Self-service kiosk — $%d, valid %d years'):format(Config.Fee, Config.ValidYears),
            icon = 'passport', onSelect = kioskFlow,
        }
    end

    opts[#opts + 1] = {
        title = 'Inspect a passport',
        description = 'View the document of the person in front of you',
        icon = 'magnifying-glass', onSelect = inspectFlow,
    }

    if isEmployee() then
        if Config.IssueMode == 'employee' or Config.IssueMode == 'both' then
            opts[#opts + 1] = {
                title = 'Issue passport to citizen',
                description = 'Clerk-issued — fill out the application',
                icon = 'stamp', onSelect = employeeIssueFlow,
            }
        end
        opts[#opts + 1] = {
            title = 'Revoke a passport',
            description = 'Seize and invalidate a document',
            icon = 'ban', onSelect = revokeFlow,
        }
        if loc.boss then
            opts[#opts + 1] = {
                title = 'Management (boss menu)',
                description = 'Hire, fire, grades, society funds',
                icon = 'briefcase',
                onSelect = function()
                    TriggerEvent('esx_society:openBossMenu', Config.Job, function() end, { wash = false })
                end,
            }
        end
    end

    lib.registerContext({ id = 'statedept_main', title = loc.label, options = opts })
    lib.showContext('statedept_main')
end

----------------------------------------------------------------------
-- WORLD: spawn peds + blips, proximity interaction
----------------------------------------------------------------------
CreateThread(function()
    for _, loc in ipairs(Config.Locations) do
        if loc.blip then
            local blip = AddBlipForCoord(loc.coords.x, loc.coords.y, loc.coords.z)
            SetBlipSprite(blip, loc.blip.sprite)
            SetBlipColour(blip, loc.blip.color)
            SetBlipScale(blip, loc.blip.scale)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(loc.label)
            EndTextCommandSetBlipName(blip)
        end

        local model = joaat(loc.ped)
        RequestModel(model)
        while not HasModelLoaded(model) do Wait(10) end
        local ped = CreatePed(4, model, loc.coords.x, loc.coords.y, loc.coords.z - 1.0, loc.coords.w, false, true)
        SetEntityInvincible(ped, true)
        FreezeEntityPosition(ped, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        loc._ped = ped
    end
end)

CreateThread(function()
    while true do
        local sleep = 1000
        local coords = GetEntityCoords(PlayerPedId())
        for _, loc in ipairs(Config.Locations) do
            local d = #(coords - vector3(loc.coords.x, loc.coords.y, loc.coords.z))
            if d < 2.0 and not uiOpen then
                sleep = 0
                lib.showTextUI('[E] ' .. loc.label, { position = 'right-center' })
                if IsControlJustReleased(0, 38) then -- E
                    lib.hideTextUI()
                    openMainMenu(loc)
                end
            end
        end
        if sleep == 1000 then lib.hideTextUI() end
        Wait(sleep)
    end
end)
