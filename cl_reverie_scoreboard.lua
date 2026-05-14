--[[
    Reverie RP | Hope County - Professional Tab Scoreboard
    Beautiful, modern, dark-themed scoreboard with full SAM Admin support
    Job colors pulled from jobs.lua (DarkRP)
    Custom ranks with personal colors and icons
    Author: Grok for Reverie RP
    Version: 1.0
]]

if not DarkRP then return end -- Only for DarkRP

local SCOREBOARD = {}
SCOREBOARD.Frame = nil
SCOREBOARD.PlayerPanels = {}
SCOREBOARD.SearchText = ""

-- ==================== RANKS CONFIG ====================
-- Ранги SAM по убыванию. Super Admin = Reverie RP Team
-- Цвета профессиональные, темная тема RP
-- Иконки из icon16 (встроенные в GMod). Для кастомных иконок замените на Material("reverie/icons/xxx.png")
local RANK_DATA = {
    ["superadmin"] = {
        display = "Super Admin",
        color = Color(255, 200, 50),      -- Золотой (Reverie RP Team)
        icon = "icon16/star.png",
        priority = 100,
        tag = "Reverie RP Team"
    },
    ["vice"] = {
        display = "Vice",
        color = Color(138, 43, 226),      -- Фиолетовый
        icon = "icon16/shield.png",
        priority = 90,
        tag = ""
    },
    ["executive"] = {
        display = "Executive",
        color = Color(0, 206, 209),       -- Темно-бирюзовый
        icon = "icon16/award_star_gold_1.png",
        priority = 80,
        tag = ""
    },
    ["lead"] = {
        display = "Lead",
        color = Color(255, 69, 0),        -- Оранжево-красный
        icon = "icon16/award_star_silver_1.png",
        priority = 70,
        tag = ""
    },
    ["manager"] = {
        display = "Manager",
        color = Color(50, 205, 50),       -- Лайм
        icon = "icon16/user.png",
        priority = 60,
        tag = ""
    },
    ["officer"] = {
        display = "Officer",
        color = Color(30, 144, 255),      -- Dodger Blue
        icon = "icon16/shield.png",
        priority = 50,
        tag = ""
    },
    ["staff"] = {
        display = "Staff",
        color = Color(186, 85, 211),      -- Medium Orchid
        icon = "icon16/user_suit.png",
        priority = 40,
        tag = ""
    },
    ["intern"] = {
        display = "Intern",
        color = Color(128, 128, 128),     -- Серый
        icon = "icon16/user.png",
        priority = 30,
        tag = ""
    },
    ["user"] = {
        display = "Player",
        color = Color(200, 200, 200),
        icon = "icon16/user.png",
        priority = 10,
        tag = ""
    }
}

-- Функция получения ранга SAM / ULX / по умолчанию
local function GetPlayerRank(ply)
    if not IsValid(ply) then return "user", RANK_DATA["user"] end

    -- Приоритет SAM
    local samRank = ply:GetNWString("sam_rank", "")
    if samRank ~= "" and RANK_DATA[samRank] then
        return samRank, RANK_DATA[samRank]
    end

    -- ULX / стандартный UserGroup
    local group = ply:GetUserGroup and ply:GetUserGroup() or "user"
    if group ~= "user" and RANK_DATA[group] then
        return group, RANK_DATA[group]
    end

    -- Fallback
    return "user", RANK_DATA["user"]
end

-- Получение цвета должности из jobs.lua (DarkRP)
local function GetJobColor(ply)
    if not IsValid(ply) then return Color(150, 150, 150) end
    local jobTable = ply.getJobTable and ply:getJobTable() or nil
    if jobTable and jobTable.color then
        return jobTable.color
    end
    return Color(150, 150, 150)
end

-- Сортировка игроков: сначала по приоритету ранга (убывание), потом по нику
local function SortPlayers(plys)
    table.sort(plys, function(a, b)
        local _, rankA = GetPlayerRank(a)
        local _, rankB = GetPlayerRank(b)
        if rankA.priority ~= rankB.priority then
            return rankA.priority > rankB.priority
        end
        return a:Nick() < b:Nick()
    end)
    return plys
end

-- ==================== UI ====================
local function CreateFonts()
    surface.CreateFont("ReverieTitle", {
        font = "Roboto",
        size = 32,
        weight = 700,
        antialias = true,
        shadow = true
    })
    surface.CreateFont("ReverieSubtitle", {
        font = "Roboto",
        size = 18,
        weight = 500,
        antialias = true
    })
    surface.CreateFont("ReveriePlayerName", {
        font = "Roboto",
        size = 18,
        weight = 600,
        antialias = true
    })
    surface.CreateFont("ReverieSmall", {
        font = "Roboto",
        size = 14,
        weight = 400,
        antialias = true
    })
    surface.CreateFont("ReverieRank", {
        font = "Roboto",
        size = 15,
        weight = 700,
        antialias = true
    })
end

CreateFonts()

local function CreateScoreboard()
    if IsValid(SCOREBOARD.Frame) then
        SCOREBOARD.Frame:Remove()
    end

    local frame = vgui.Create("DFrame")
    SCOREBOARD.Frame = frame

    frame:SetSize(ScrW() * 0.65, ScrH() * 0.75)
    frame:Center()
    frame:SetTitle("")
    frame:ShowCloseButton(false)
    frame:SetDraggable(true)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(true)

    -- Красивый темный фон с градиентом
    frame.Paint = function(self, w, h)
        -- Основной фон
        draw.RoundedBox(12, 0, 0, w, h, Color(18, 18, 28, 250))
        
        -- Тонкая золотая рамка
        surface.SetDrawColor(255, 200, 50, 40)
        surface.DrawOutlinedRect(0, 0, w, h, 2)
        
        -- Верхняя декоративная линия
        surface.SetDrawColor(255, 200, 50, 180)
        surface.DrawRect(20, 65, w - 40, 2)
        
        -- Нижняя линия
        surface.SetDrawColor(60, 60, 80, 150)
        surface.DrawRect(20, h - 45, w - 40, 1)
    end

    -- ========== HEADER ==========
    local header = vgui.Create("DPanel", frame)
    header:SetPos(0, 0)
    header:SetSize(frame:GetWide(), 70)
    header.Paint = function(self, w, h)
        -- Градиентный верх
        draw.RoundedBoxEx(12, 0, 0, w, h, Color(25, 25, 40, 255), true, true, false, false)
        
        -- Название сервера
        draw.SimpleText("REVERIE RP", "ReverieTitle", 30, 12, Color(255, 200, 50), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText("| Hope County", "ReverieSubtitle", 195, 22, Color(200, 200, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        
        -- Количество игроков
        local plyCount = #player.GetAll()
        local maxPly = game.MaxPlayers()
        draw.SimpleText(string.format("ИГРОКОВ ОНЛАЙН: %d / %d", plyCount, maxPly), "ReverieSubtitle", w - 30, 25, Color(180, 180, 200), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    -- ========== SEARCH BAR ==========
    local searchPanel = vgui.Create("DPanel", frame)
    searchPanel:SetPos(25, 80)
    searchPanel:SetSize(frame:GetWide() - 50, 40)
    searchPanel.Paint = function(self, w, h)
        draw.RoundedBox(8, 0, 0, w, h, Color(30, 30, 45, 255))
        surface.SetDrawColor(80, 80, 100, 100)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local searchEntry = vgui.Create("DTextEntry", searchPanel)
    searchEntry:SetPos(15, 5)
    searchEntry:SetSize(searchPanel:GetWide() - 30, 30)
    searchEntry:SetFont("ReverieSmall")
    searchEntry:SetPlaceholderText("Поиск по имени, должности или рангу...")
    searchEntry:SetTextColor(Color(220, 220, 240))
    searchEntry:SetCursorColor(Color(255, 200, 50))
    searchEntry:SetDrawBackground(false)
    searchEntry.OnChange = function()
        SCOREBOARD.SearchText = string.lower(searchEntry:GetText())
        SCOREBOARD:RebuildPlayerList()
    end

    -- ========== COLUMNS HEADER ==========
    local colHeader = vgui.Create("DPanel", frame)
    colHeader:SetPos(25, 130)
    colHeader:SetSize(frame:GetWide() - 50, 35)
    colHeader.Paint = function(self, w, h)
        draw.RoundedBox(6, 0, 0, w, h, Color(35, 35, 55, 200))
        
        local x = 60
        draw.SimpleText("ИМЯ", "ReverieSmall", x, h/2, Color(200, 200, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        x = w * 0.38
        draw.SimpleText("ДОЛЖНОСТЬ", "ReverieSmall", x, h/2, Color(200, 200, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        x = w * 0.62
        draw.SimpleText("РАНГ АДМИНА", "ReverieSmall", x, h/2, Color(200, 200, 220), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        
        draw.SimpleText("ПИНГ", "ReverieSmall", w - 50, h/2, Color(200, 200, 220), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    -- ========== SCROLL PANEL ==========
    local scroll = vgui.Create("DScrollPanel", frame)
    scroll:SetPos(25, 170)
    scroll:SetSize(frame:GetWide() - 50, frame:GetTall() - 230)
    
    -- Стиль скролла
    local sbar = scroll:GetVBar()
    sbar:SetHideButtons(true)
    sbar.Paint = function(self, w, h) draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 60, 150)) end
    sbar.btnGrip.Paint = function(self, w, h) draw.RoundedBox(4, 2, 2, w-4, h-4, Color(255, 200, 50, 180)) end

    SCOREBOARD.Scroll = scroll
    SCOREBOARD.PlayerPanels = {}

    -- Функция пересборки списка игроков
    function SCOREBOARD:RebuildPlayerList()
        if not IsValid(scroll) then return end
        
        for _, panel in pairs(self.PlayerPanels) do
            if IsValid(panel) then panel:Remove() end
        end
        self.PlayerPanels = {}

        local plys = player.GetAll()
        plys = SortPlayers(plys)

        local y = 5
        local panelHeight = 52

        for _, ply in ipairs(plys) do
            if not IsValid(ply) then continue end

            local nick = string.lower(ply:Nick())
            local jobTable = ply.getJobTable and ply:getJobTable() or {}
            local jobName = jobTable.name or "Unknown"
            local jobNameLower = string.lower(jobName)

            local rankKey, rankInfo = GetPlayerRank(ply)
            local rankName = rankInfo.display or rankKey

            -- Фильтр поиска
            if SCOREBOARD.SearchText ~= "" then
                if not string.find(nick, SCOREBOARD.SearchText, 1, true) and
                   not string.find(jobNameLower, SCOREBOARD.SearchText, 1, true) and
                   not string.find(string.lower(rankName), SCOREBOARD.SearchText, 1, true) then
                    continue
                end
            end

            -- ===== ROW =====
            local row = vgui.Create("DPanel", scroll)
            row:SetPos(0, y)
            row:SetSize(scroll:GetWide(), panelHeight)
            row.Player = ply

            local jobColor = GetJobColor(ply)
            local rankColor = rankInfo.color

            row.Paint = function(self, w, h)
                if not IsValid(ply) then return end

                -- Фон строки
                local bgColor = Color(28, 28, 42, 230)
                if self:IsHovered() then
                    bgColor = Color(40, 40, 60, 240)
                end
                draw.RoundedBox(8, 0, 0, w, h, bgColor)

                -- Левая цветная полоска по рангу (приоритет)
                draw.RoundedBox(0, 0, 0, 5, h, rankColor)

                -- Аватар (круглая маска имитируется)
                -- (AvatarImage рисуется отдельно ниже)

                -- Имя
                local nameX = 65
                draw.SimpleText(ply:Nick(), "ReveriePlayerName", nameX, 8, Color(240, 240, 250), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                -- SteamID (маленький)
                draw.SimpleText(ply:SteamID(), "ReverieSmall", nameX, 30, Color(140, 140, 160), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

                -- Должность (цветная pill)
                local jobX = w * 0.38
                local jobW = 160
                draw.RoundedBox(12, jobX, 12, jobW, 28, Color(jobColor.r, jobColor.g, jobColor.b, 40))
                surface.SetDrawColor(jobColor)
                surface.DrawOutlinedRect(jobX, 12, jobW, 28, 1.5)
                draw.SimpleText(jobName, "ReverieSmall", jobX + jobW/2, 26, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

                -- Ранг админа
                local rankX = w * 0.62
                draw.SimpleText(rankInfo.display, "ReverieRank", rankX, 18, rankColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                
                if rankInfo.tag and rankInfo.tag ~= "" then
                    draw.SimpleText(rankInfo.tag, "ReverieSmall", rankX, 35, Color(255, 200, 50, 200), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                end

                -- Пинг
                local ping = ply:Ping()
                local pingColor = Color(100, 255, 100)
                if ping > 80 then pingColor = Color(255, 200, 50) end
                if ping > 150 then pingColor = Color(255, 80, 80) end
                draw.SimpleText(ping .. " ms", "ReverieSmall", w - 45, h/2, pingColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end

            -- Аватар
            local avatar = vgui.Create("AvatarImage", row)
            avatar:SetPlayer(ply, 64)
            avatar:SetPos(12, 8)
            avatar:SetSize(36, 36)
            avatar:SetMouseInputEnabled(false)

            -- При клике на строку — копируем SteamID или открываем профиль
            row.OnMousePressed = function()
                if IsValid(ply) then
                    SetClipboardText(ply:SteamID())
                    chat.AddText(Color(100, 255, 100), "[Reverie Scoreboard] ", Color(255,255,255), "SteamID скопирован: " .. ply:SteamID())
                end
            end

            table.insert(SCOREBOARD.PlayerPanels, row)
            y = y + panelHeight + 4
        end

        scroll:InvalidateLayout(true)
    end

    -- Кнопка закрытия (крестик)
    local closeBtn = vgui.Create("DButton", frame)
    closeBtn:SetPos(frame:GetWide() - 45, 15)
    closeBtn:SetSize(30, 30)
    closeBtn:SetText("✕")
    closeBtn:SetFont("ReverieSubtitle")
    closeBtn:SetTextColor(Color(200, 200, 200))
    closeBtn.Paint = function(self, w, h)
        if self:IsHovered() then
            draw.RoundedBox(6, 0, 0, w, h, Color(200, 50, 50, 150))
        end
    end
    closeBtn.DoClick = function()
        frame:Close()
    end

    -- Первоначальная сборка
    SCOREBOARD:RebuildPlayerList()

    -- Обновление каждые 2 секунды (пинг, новые игроки)
    timer.Create("ReverieScoreboardUpdate", 2, 0, function()
        if IsValid(frame) and frame:IsVisible() then
            SCOREBOARD:RebuildPlayerList()
        end
    end)

    return frame
end

-- ==================== HOOKS ====================
hook.Add("ScoreboardShow", "ReverieRP_Scoreboard", function()
    if not IsValid(SCOREBOARD.Frame) then
        CreateScoreboard()
    else
        SCOREBOARD.Frame:Show()
        SCOREBOARD:RebuildPlayerList()
    end
    return true -- Блокируем стандартный скорборд
end)

hook.Add("ScoreboardHide", "ReverieRP_Scoreboard", function()
    if IsValid(SCOREBOARD.Frame) then
        SCOREBOARD.Frame:Hide()
    end
    timer.Remove("ReverieScoreboardUpdate")
end)

-- Очистка при отключении
hook.Add("ShutDown", "ReverieRP_ScoreboardCleanup", function()
    timer.Remove("ReverieScoreboardUpdate")
end)

print("[Reverie RP] Professional Tab Scoreboard loaded successfully!")
print("[Reverie RP] SAM ranks supported: Super Admin, Vice, Executive, Lead, Manager, Officer, Staff, Intern")
print("[Reverie RP] Job colors automatically pulled from jobs.lua")