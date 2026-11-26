--[[====================================================[==[
    The 'Pearl' - modification software for
    the game 'Don't Starve Together' by Klei Entertainment.

    Copyright (c) 2023-2024 Fi7iP
    All rights reserved.

    This file is part of the 'Pearl' software shared under
    the terms of RECEX SHARED SOURCE LICENSE (version 1.0).
    See LICENSE and AUTHORS for more details.
--]==]====================================================]]


--[[
    Periodically checks for new versions of mods and automatically updates the server,
    when an mod update happens.

    This is partly in the game already but it's quite poorly implemented,
    it will spam the server with "mod-out-of-date" messages every 2 minutes
    and it's not even configurable at all. Also it doesn't work when the server
    is paused due to how the built-in scheduler is designed.

    This module fixes these problems, making it less annoying. It's basically an extension
    but I am keeping it in modules cuz of it's high configurablity.
--]]

-------------------------------------
-- [[ Local Functions ]]
-------------------------------------

local function OnModOutdated(mod_fancy_name)
    PEARL.debug("ModVersionChecker: Detected outdated mod: " .. mod_fancy_name)

    if PEARL.ServerNetwork:GetConnectedClientsCount() <= 0 then
        PEARL.debug("ModVersionChecker: No players connected, rebooting server to update outdated mods...")
        TheNet:SystemMessage(STRINGS.PEARL.LOGS.MOD_AUTO_UPDATE_START)

        -- Make sure the world is saved at this point.
        TheWorld:PushEvent("ms_save")

        PEARL.WallScheduler:ExecuteInTime(2, function()
            PEARL.BroadcastRPCToAllShards(PEARL.RPC.BroadcastLua, "PEARL.Reboot()")
        end)
    else
        -- TODO: Implement some scheduled reboot, also provide it in the /reboot slash command.
    end
end

local function DoVersionCheckTask(mods_to_verify)
    -- The actual checking and announcing part is done in the engine.
    TheSim:VerifyModVersions(mods_to_verify)
end

local function GetModsToVerify()
    local mods_to_verify = {}
    for _, modname in ipairs(ModManager:GetEnabledServerModNames()) do
        if not modname:blank() then
            local modinfo = KnownModIndex:GetModInfo(modname)
            if modinfo.all_clients_require_mod then
                mods_to_verify[#mods_to_verify + 1] = {
                    name = modname,
                    version = modinfo.version,
                    version_compatible = modinfo.version_compatible,
                }
            end
        end
    end

    return mods_to_verify
end

--------------------------------------
-- [[ Callbacks ]]
--------------------------------------

-- Called directly by the engine when it detects a version mismatch.
assert(PEARL.AddGlobalFunctionPostCall( --- @type function
    "Networking_ModOutOfDateAnnouncement", OnModOutdated
) ~= nil, "Failed to override Networking_ModOutOfDateAnnouncement!")

PEARL.AddSimPostInit(function()
    DoVersionCheckTask(GetModsToVerify())
end)

--------------------------------------
-- [[ Exposing Local Functions ]]
--------------------------------------

--- Expose these in case someone wants to add custom behaviour to them.
return {
    OnModOutdated = OnModOutdated,
}
