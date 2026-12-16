local Ascend = exports['ascend-base']:GetCoreObject({ 'Functions' })
local sharedItems = exports['ascend-base']:GetShared('Items')

local function exploitBan(id, reason)
    MySQL.insert('INSERT INTO bans (name, license, discord, ip, reason, expire, bannedby) VALUES (?, ?, ?, ?, ?, ?, ?)',
        {
            GetPlayerName(id),
            Ascend.Functions.GetIdentifier(id, 'license'),
            Ascend.Functions.GetIdentifier(id, 'discord'),
            Ascend.Functions.GetIdentifier(id, 'ip'),
            reason,
            2147483647,
            'ascend-pawnshop'
        })
    TriggerEvent('ascend-log:server:CreateLog', 'pawnshop', 'Player Banned', 'red',
        string.format('%s was banned by %s for %s', GetPlayerName(id), 'ascend-pawnshop', reason), true)
    DropPlayer(id, 'You were permanently banned by the server for: Exploiting')
end

RegisterNetEvent('ascend-pawnshop:server:sellPawnItems', function(itemName, itemAmount, itemPrice)
    local src = source
    local Player = exports['ascend-base']:GetPlayer(src)
    local totalPrice = (tonumber(itemAmount) * itemPrice)
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local dist
    for _, value in pairs(Config.PawnLocation) do
        dist = #(playerCoords - value.coords)
        if #(playerCoords - value.coords) < 2 then
            dist = #(playerCoords - value.coords)
            break
        end
    end
    if dist > 5 then
        exploitBan(src, 'sellPawnItems Exploiting')
        return
    end
    if exports['ascend-inventory']:RemoveItem(src, itemName, tonumber(itemAmount), false, 'ascend-pawnshop:server:sellPawnItems') then
        if Config.BankMoney then
            Player.AddMoney('bank', totalPrice, 'ascend-pawnshop:server:sellPawnItems')
        else
            Player.AddMoney('cash', totalPrice, 'ascend-pawnshop:server:sellPawnItems')
        end
        TriggerClientEvent('Ascend:Notify', src, Lang:t('success.sold', { value = tonumber(itemAmount), value2 = sharedItems[itemName].label, value3 = totalPrice }), 'success')
        TriggerClientEvent('ascend-inventory:client:ItemBox', src, sharedItems[itemName], 'remove')
    else
        TriggerClientEvent('Ascend:Notify', src, Lang:t('error.no_items'), 'error')
    end
    TriggerClientEvent('ascend-pawnshop:client:openMenu', src)
end)

RegisterNetEvent('ascend-pawnshop:server:meltItemRemove', function(itemName, itemAmount, item)
    local src = source
    local Player = exports['ascend-base']:GetPlayer(src)
    if exports['ascend-inventory']:RemoveItem(src, itemName, itemAmount, false, 'ascend-pawnshop:server:meltItemRemove') then
        TriggerClientEvent('ascend-inventory:client:ItemBox', src, sharedItems[itemName], 'remove')
        local meltTime = (tonumber(itemAmount) * item.time)
        TriggerClientEvent('ascend-pawnshop:client:startMelting', src, item, tonumber(itemAmount), (meltTime * 60000 / 1000))
        TriggerClientEvent('Ascend:Notify', src, Lang:t('info.melt_wait', { value = meltTime }), 'primary')
    else
        TriggerClientEvent('Ascend:Notify', src, Lang:t('error.no_items'), 'error')
    end
end)

RegisterNetEvent('ascend-pawnshop:server:pickupMelted', function(item)
    local src = source
    local Player = exports['ascend-base']:GetPlayer(src)
    local playerCoords = GetEntityCoords(GetPlayerPed(src))
    local dist
    for _, value in pairs(Config.PawnLocation) do
        dist = #(playerCoords - value.coords)
        if #(playerCoords - value.coords) < 2 then
            dist = #(playerCoords - value.coords)
            break
        end
    end
    if dist > 5 then
        exploitBan(src, 'pickupMelted Exploiting')
        return
    end
    for _, v in pairs(item.items) do
        local meltedAmount = v.amount
        for _, m in pairs(v.item.reward) do
            local rewardAmount = m.amount
            if exports['ascend-inventory']:AddItem(src, m.item, (meltedAmount * rewardAmount), false, false, 'ascend-pawnshop:server:pickupMelted') then
                TriggerClientEvent('ascend-inventory:client:ItemBox', src, sharedItems[m.item], 'add')
                TriggerClientEvent('Ascend:Notify', src, Lang:t('success.items_received', { value = (meltedAmount * rewardAmount), value2 = sharedItems[m.item].label }), 'success')
                TriggerClientEvent('ascend-pawnshop:client:resetPickup', src)
            else
                TriggerClientEvent('Ascend:Notify', src, Lang:t('error.inventory_full', { value = sharedItems[m.item].label }), 'warning', 7500)
            end
        end
    end
    TriggerClientEvent('ascend-pawnshop:client:openMenu', src)
end)

Ascend.Functions.CreateCallback('ascend-pawnshop:server:getInv', function(source, cb)
    local Player = exports['ascend-base']:GetPlayer(source)
    local inventory = Player.PlayerData.items
    return cb(inventory)
end)
