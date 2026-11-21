--[[ Carrier v12
  Четыре задачи, каждая делается отдельно и понятно:
    ПРЕДМЕТЫ   перенос предметов в точку на карте (Grabby и похожие инструменты или рука).
               Точка двигается кнопками по осям (мировым или по камере), на карте виден маркер.
    ТЕЛЕПОРТ   к игрокам, к базам игроков, по локациям из таблицы LOCATIONS в начале файла.
    МИР        постоянная высокая яркость (и свет на персонаже).
    НАСТРОЙКИ  ВСЕ параметры, по подкатегориям. На остальных вкладках только действия.

  Перед первым переносом Grabby в сессии ОДИН РАЗ вручную возьмите и поставьте предмет нужным
  инструментом (так скрипт запоминает названия действий и UUID). Можно проделать это разными
  инструментами: потом выбрать нужный в Настройки -> Предметы.

  Принцип: пользователю максимум свободы. Вместо запретов скрипт предупреждает (статус и консоль),
  а действие выполняется.
]]

local Players     = game:GetService("Players")
local RunService  = game:GetService("RunService")
local UIS         = game:GetService("UserInputService")
local RS          = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting     = game:GetService("Lighting")
local StarterGui   = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local lp  = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

-- Состояние (UUID инструментов, записанные действия) хранится отдельно для каждого аккаунта и места.
env.CarrierStates = env.CarrierStates or {}
local stateKey = tostring(game.PlaceId) .. ":" .. tostring(lp.UserId)
local accountState = env.CarrierStates[stateKey]
if type(accountState) ~= "table" then
    accountState = { GG = {} }
    env.CarrierStates[stateKey] = accountState
end
accountState.GG = accountState.GG or {}
local GG = accountState.GG
GG.grabbers = GG.grabbers or {}
env.GG = GG

local kids = RS:WaitForChild("REM"):GetChildren()

-- ===================== ЛОКАЦИИ (редактируйте здесь) =====================
-- Формат строки:  {"Название", X, Y, Z},
-- Необязательный 5-й элемент  true  = эта точка всегда телепортируется по точным координатам
-- (без прижатия к земле, даже если включена настройка «Прижимать к земле»).
-- Список можно менять свободно: добавляйте, удаляйте, переименовывайте строки.
-- Кнопка «Lua» рядом с точкой копирует такую строку для вставки сюда.
local LOCATIONS = {
    {"Acidlands Cave Entrance", 1130.10, 25.15, -3172.38},
    {"Alans auto Logistics", -1573.92, 317.12, -1577.94},
    {"Beach", 584.87, -7.41, 1459.07},
    {"Blizzard Bloom Pagoda", 2652.61, 142.66, -2136.66},
    {"Clasic Store", -5212.57, 67.20, 9404.05},
    {"Finlay", 396.90, 94.29, -1224.07},
    {"Flora Laura", 1738.96, 351.40, -1110.39},
    {"Illumine Designs", -294.95, 59.07, 7114.08},
    {"Manstrous Manor", -74.56, 441.98, -822.98},
    {"Mike's Mine Cave Entrance", 1320.36, -114.55, -2416.77},
    {"Mike's Mines Beach Entrance", 1995.91, 1.68, -2613.27},
    {"Mike's Mines pirate spawn", 2083.52, -22.71, -1268.93},
    {"Mikes Mines", 857.12, 9.48, -628.16},
    {"Oak Depot", 261.00, 40.71, -513.75},
    {"Radical Shack", -1918.93, 30.26, -2084.67},
    {"Recycle Center", 1231.30, 34.19, 1036.55},
    {"Sally`s Sprouting Garden", 1259.71, 17.81, 426.62},
    {"Start river", -581.54, -20.51, 1762.82},
    {"Tamed Mysterious Mushroom Pagoda", 2844.30, 378.81, -1184.21},
    {"The Lighthouse", -22.04, 67.23, -3312.67},
    {"large bridg", -1064.88, 92.82, 3037.55},
    {"red bridge", -983.89, 34.13, 1517.28},
    {"resource hub", -38.84, 47.68, -58.03},
    {"Magma Cave", -501.999, -364.873, -34.659},
    {"Magma Cave 2", -1513.182, -421.747, -108.465},
    {"Magma cave 3", -1692.471, -215.403, 322.832},
    {"Magma cave shop", -1992.244, -208.803, 475.166},
    {"Ash caves", 99.860, -270.930, -793.262},
    {"Void Entrance", -2464.533, -708.942, -126.142},
    {"Suiratcal", 1642.889, -1789.431, 1417.522},
    {"Plek", -2643.740, -816.849, 1401.902},
    {"Void Kelp", -3001.108, -1358.245, 1203.831},
    {"snowy peaks", -2596.687, 378.211, -146.647},
    {"heavenly shrine", -3323.406, 895.434, 69.925},
    {"Skilift A", -4359.181, 904.334, -805.817},
    {"Skilift B", -8010.519, 871.356, -2504.590},
    {"Observatory", -7127.964, 1798.639, -3069.626},
    {"Ice peaks 1", -7593.621, 693.936, -989.098},
    {"Ice peaks 2", -7678.905, 941.315, -1355.997},
    {"Ice peaks 3", -7487.287, 1297.181, -2874.197},
    {"Glacier", -5041.025, 177.952, -1254.746},
    {"Researcher Station", -7955.692, 98.019, 2798.224},
    {"Savannah", -1053.002, 80.628, 4368.441},
    {"Arid alpine 1", -4393.536, 798.177, 5132.275},
    {"Arid alpine 2", -4393.536, 798.177, 5132.275},
    {"Arid alpine 3", -4725.017, 672.411, 7284.623},
    {"Purple cactus", -1600.247, 88.638, 8596.324},
    {"Dugg's Digging", -3779.260, 279.567, 6268.298},
    {"red mushrooms", -2762.834, -342.591, 4881.643},
    {"green mushrooms", -2762.834, -342.591, 4881.643},
    {"cyan mushroom", -2968.162, -345.845, 5017.581},
    {"Mushroom cave 1", -2762.834, -342.591, 4881.643},
    {"Mushroom cave centre", -2478.408, -408.690, 6333.201},
    {"Mushroom cave 2", -1831.594, -286.925, 6134.797},
    {"Mushroom cave 3", -1579.059, -289.338, 6409.339},
    {"Fungi Finds", -2040.665, -385.337, 7021.876},
    {"Bluepinkgill mushroom", -3212.962, -380.608, 5328.372},
    {"sea caves", -4453.237, 15.870, 5003.914},
    {"Boomite cave", -1140.808, -469.434, 7191.067},
    {"Boomite ore", -796.977, -463.736, 6776.566},
    {"Ravine elevator", -2406.067, -354.132, 7175.319},
    {"Catacombs", -2406.067, -354.132, 7175.319},
    {"Catacombs 2", -1936.729, -208.759, 8366.892},
    {"Catacombs 3", -1266.397, -186.059, 8921.924},
    {"Catacombs 4", -2089.684, -208.759, 8682.462},
    {"Pi island", 5353.765, 1.805, 6432.190},
    {"tool upgrade", 4745.275, 273.097, -3515.206},
    {"luminance mushrooms", 4081.271, -245.870, -2189.600},
    {"acid lands 1", 1930.833, 43.300, -5833.621},
    {"acid lands 2", 3498.750, 496.080, -6453.482},
    {"acid lands 3", 4000.622, 578.580, -6077.655},
    {"goblin village", 3929.996, 95.149, -6838.127},
    {"acid lands caves 1", 3705.436, 95.191, -6741.397},
    {"acid lands caves 2", 3819.124, -103.689, -6853.852},
    {"acid lands caves 3", 3922.978, -115.493, -6284.596},
    {"acid lands caves 4", 3922.978, -115.493, -6284.596},
}


-- ===================== НАСТРОЙКИ (схема) =====================
local S = {}
local function def(cat, key, label, typ, default, opts)
    S[#S + 1] = { cat = cat, key = key, label = label, type = typ, default = default, opts = opts }
end

-- Предметы
def("items", "Method", "Метод", "enum", "Grabby", { "Grabby", "Hand" })
def("items", "Mode", "Режим", "enum", "Teleport", { "Teleport", "Walk" })
def("items", "ItemName", "Предметы (через ,)", "text", "BurningBloom")
def("items", "Unowned", "Бесхозные", "bool", true)
def("items", "LoopAll", "Повторять", "bool", true)
def("items", "MaxItems", "Макс. поездок/шт", "num", 10)
def("items", "AutoEquip", "Авто-экипировка", "bool", true)
def("items", "PreGrab", "Предзахват (схватить+уронить)", "bool", true)
def("hidden", "GrabberUuid", "UUID инструмента", "text", "")
def("hidden", "WinW", "Ширина окна", "num", 310)
def("hidden", "WinH", "Высота окна", "num", 292)

-- Shiny: поиск и подсветка
def("shiny", "ShinyTrees", "Искать shiny деревья", "bool", true)
def("shiny", "ShinyOres", "Искать shiny руды", "bool", true)
def("shiny", "ShinyRadius", "Радиус поиска, студы", "num", 300)
def("shiny", "ShinyMaxHighlights", "Макс. подсвеченных объектов", "num", 25)
def("shiny", "ShinyBillboards", "Подписи над найденными", "bool", true)
def("shiny", "ShinyAuto", "Следить автоматически", "bool", false)
def("shiny", "ShinyInterval", "Интервал слежения, с", "num", 10)
def("shiny", "ShinyNotify", "Уведомлять о новых", "bool", true)

-- Ручной захват: игрок хватает сам, скрипт замечает и переносит
def("manual", "ManualAuto", "Авто-перенос при захвате", "bool", true)
def("manual", "ReturnAfter", "Вернуться на место после переноса", "bool", true)
def("manual", "ManualStable", "Ждать набор предметов, с", "num", 0.3)
def("manual", "TakeoverGameAlign", "Отключать магниты игры на предметах", "bool", true)
def("manual", "ProximityFallback", "Свои предметы Grabby по близости", "bool", true)

-- Перенос
def("carry", "PlaceByBottom", "Ставить основанием на точку", "bool", true)
def("carry", "KeepOrientation", "Сохранять наклон предмета", "bool", true)
def("carry", "NoCollide", "Без столкновений при переносе", "bool", true)
def("carry", "FieldRadius", "Радиус поля Grabby", "num", 14)
def("carry", "MagnetStrength", "Сила магнита", "num", 50)
def("carry", "MagnetMaxVelocity", "Макс. скорость магнита (0=без лимита)", "num", 0)
def("carry", "ZeroVelocity", "Гасить скорость предметов после", "bool", true)
def("carry", "StandBack", "Игрок: отступ от точки", "num", 6)
def("carry", "StandUp", "Игрок: высота над точкой", "num", 3)
def("carry", "CarryForward", "Пешком: вперёд, студы", "num", 5)
def("carry", "CarryHeight", "Пешком: высота", "num", -1)
def("carry", "HoldTime", "Держать у точки, с", "num", 0.1)
def("carry", "DropWait", "Пауза после отпускания", "num", 0.3)

-- Тайминги
def("timing", "GrabDelay", "Пауза до захвата, с", "num", 0.05)
def("timing", "PreGrabHold", "Предзахват: держать, с", "num", 0.15)
def("timing", "PreGrabWait", "Предзахват: пауза после, с", "num", 0.3)
def("timing", "GrabTimeout", "Ждать захват, с", "num", 2.5)
def("timing", "Pause", "Пауза между поездками, с", "num", 1)
def("timing", "EquipWait", "Пауза после достать", "num", 0.4)
def("timing", "RollbackCheck", "Проверка отката, с", "num", 0.3)
def("timing", "RollbackDist", "Порог отката, студы", "num", 25)
def("timing", "WalkTimeout", "Макс. дорога пешком, с", "num", 90)
def("timing", "AutoWalkFallback", "При откате - пешком", "bool", true)

-- Поиск
def("search", "GrabDistance", "Дист. захвата", "num", 4)
def("search", "TeleportUp", "Высота при телепорте к предмету", "num", 3)
def("search", "SkipNearDrop", "Пропуск у точки", "num", 12)
def("search", "MaxRange", "Макс. дальность поиска", "num", 600)
def("search", "UnownedRoots", "Где искать бесхозные (пути)", "text", "World.VariantRegions")
def("search", "UnownedContainer", "Папка с плодами", "text", "Fruit")

-- Точка
def("point", "StepSize", "Шаг перемещения точки", "num", 5)
def("point", "AxisMode", "Оси", "enum", "Мировые", { "Мировые", "По камере" })
def("point", "ShowMarker", "Показывать маркер", "bool", true)
def("point", "MarkerSize", "Размер маркера", "num", 2)
def("point", "RayDistance", "Дальность луча камеры", "num", 500)

-- Телепорт
def("tp", "TpLift", "Подъём при телепорте, студы", "num", 2)
def("tp", "TpGroundSnap", "Прижимать к земле", "bool", false)
def("tp", "TpSnapUp", "Поиск земли: выше точки, студы", "num", 40)
def("tp", "TpSnapDown", "Поиск земли: ниже точки, студы", "num", 200)
def("tp", "TpSnapTol", "Допуск высоты земли, студы", "num", 25)
def("tp", "TpWarnVoid", "Предупреждать, если под точкой пусто", "bool", true)
def("tp", "PlayerTpBack", "К игроку: отступ сзади, студы", "num", 4)
def("tp", "BaseTpUp", "К базе: высота над центром, студы", "num", 6)

-- Мир
def("world", "FullbrightOn", "Яркость включена", "bool", true)
def("world", "Brightness", "Яркость (Brightness)", "num", 3)
def("world", "ClockTime", "Время суток (ClockTime)", "num", 14)
def("world", "LockClock", "Фиксировать время суток", "bool", true)
def("world", "RemoveFog", "Убрать туман", "bool", true)
def("world", "AmbientLevel", "Окружающий свет (0-255)", "num", 170)
def("world", "Exposure", "Экспозиция", "num", 0)
def("world", "RemoveEffects", "Отключать эффекты (размытие, дымка)", "bool", true)
def("world", "CharLight", "Свет на персонаже", "bool", false)
def("world", "CharLightRange", "Свет на персонаже: радиус", "num", 60)
def("world", "CharLightBrightness", "Свет на персонаже: яркость", "num", 2)

-- Окно
def("window", "Lang", "Language", "enum", "RU", { "RU", "EN" })
def("window", "GuiScale", "Масштаб окна", "num", 1)

-- Ремоуты
def("rem", "HandGrab", "Рука: взять", "num", 254)
def("rem", "HandConfirm", "Рука: подтвердить", "num", 253)
def("rem", "HandMove", "Рука: позиция", "num", 255)
def("rem", "HandRelease", "Рука: отпустить", "num", 256)
def("rem", "ToolEquip", "Тул: достать", "num", 214)
def("rem", "ToolUnequip", "Тул: убрать", "num", 215)
def("rem", "ToolAct", "Тул: действие", "num", 216)

local CFG = {}
for _, s in ipairs(S) do CFG[s.key] = s.default end
env.CFG = CFG

-- ===================== ЯЗЫК (RU / EN) =====================
-- Перевод применяется только к тексту интерфейса и статусов. Логика работает на русских
-- служебных строках, поэтому значения настроек (например, "Ближайшие") не меняются.
local EN = {
    ["Меню"] = "Menu",
    ["Метод"] = "Method",
    ["Режим"] = "Mode",
    ["Повторять"] = "Repeat",
    ["Бесхозные"] = "Unowned",
    ["Предзахват (схватить+уронить)"] = "Pre-grab (grab+drop)",
    ["Макс. поездок/шт"] = "Max trips/items",
    ["Радиус поля"] = "Field radius",
    ["Вперёд (студы)"] = "Forward (studs)",
    ["Высота"] = "Height",
    ["Предметы"] = "Items",
    ["Типы (через ,)"] = "Types (comma-separated)",
    ["Регионы (через ,)"] = "Regions (comma-separated)",
    ["Порядок"] = "Order",
    ["Ближайшие"] = "Nearest",
    ["Большие первыми"] = "Largest first",
    ["Малые первыми"] = "Smallest first",
    ["Высота удара над низом"] = "Hit height above base",
    ["Макс. деревьев"] = "Max trees",
    ["Собирать после"] = "Collect after",
    ["UUID топора"] = "Axe UUID",
    ["Макс. руд"] = "Max ores",
    ["Только руда (Ore)"] = "Ore only",
    ["UUID кирки"] = "Pickaxe UUID",
    ["Тайминги предметов"] = "Item timings",
    ["Пауза до захвата, с"] = "Delay before grab, s",
    ["Держать в точке, с"] = "Hold at drop point, s",
    ["Пауза после отпускания"] = "Delay after release",
    ["Проверка отката, с"] = "Rollback check, s",
    ["Ждать захват, с"] = "Grab timeout, s",
    ["Пауза между, с"] = "Pause between, s",
    ["Пауза после достать"] = "Delay after equip",
    ["Предзахват: держать, с"] = "Pre-grab: hold, s",
    ["Предзахват: пауза после, с"] = "Pre-grab: delay after, s",
    ["Дистанции и поиск"] = "Distances and search",
    ["Дист. захвата"] = "Grab distance",
    ["Высота при телепорте"] = "Teleport height",
    ["Пропуск у точки"] = "Skip near drop point",
    ["Макс. дальность поиска"] = "Max search range",
    ["Порог отката, студы"] = "Rollback threshold, studs",
    ["Макс. дорога пешком, с"] = "Max walking time, s",
    ["Перенос"] = "Carrying",
    ["Сила магнита"] = "Magnet strength",
    ["Не убирать тул между"] = "Keep tool equipped",
    ["При откате - пешком"] = "Walk after rollback",
    ["Бесхозные предметы"] = "Unowned items",
    ["Где искать (пути)"] = "Search paths",
    ["Папка с плодами"] = "Fruit folder",
    ["Деревья и руды"] = "Trees and ores",
    ["Макс. ударов по цели"] = "Max swings per target",
    ["Пауза между ударами"] = "Delay between swings",
    ["Дист. до цели"] = "Distance to target",
    ["Высота стойки над целью"] = "Stand height above target",
    ["Пауза перед сбором"] = "Delay before collecting",
    ["Ремоуты (индексы)"] = "Remotes (indices)",
    ["Рука: взять"] = "Hand: grab",
    ["Рука: подтвердить"] = "Hand: confirm",
    ["Рука: позиция"] = "Hand: position",
    ["Рука: отпустить"] = "Hand: release",
    ["Тул: достать"] = "Tool: equip",
    ["Тул: убрать"] = "Tool: unequip",
    ["Тул: действие"] = "Tool: action",
    ["Окно"] = "Window",
    ["Масштаб окна"] = "Window scale",
    ["%s(+%.2f с)"] = "%s(+%.2f s)",
    ["[carrier] запомнил удар для %s: %s"] = "[carrier] recorded swing for %s: %s",
    ["предметы потеряны по пути"] = "items lost on the way",
    ["сервер забрал предметы"] = "server took the items",
    ["нет персонажа"] = "no character",
    ["у предмета нет детали"] = "item has no part",
    ["остановлено"] = "stopped",
    ["предмет исчез"] = "item disappeared",
    ["захват не принят (далеко?)"] = "grab not accepted (too far?)",
    ["предмет исчез после предзахвата"] = "item disappeared after pre-grab",
    ["повторный захват не принят"] = "second grab not accepted",
    ["[carrier] предмет заменён копией:"] = "[carrier] item replaced by a copy:",
    ["античит вернул назад"] = "anti-cheat rolled you back",
    ["Grabby не записан: возьмите и поставьте предмет им вручную 1 раз"] = "Grabby not recorded: grab and drop an item with it manually once",
    ["нет LooseItems"] = "no LooseItems",
    ["захват не принят (Grabby)"] = "grab not accepted (Grabby)",
    ["доставлено %d из %d"] = "delivered %d of %d",
    ["Готово"] = "Done",
    ["Предметов не осталось"] = "No items left",
    ["Поездка %d/%d (%s)..."] = "Trip %d/%d (%s)...",
    ["Ошибка: "] = "Error: ",
    ["Античит вернул назад, переключил на Walk"] = "Anti-cheat rolled you back, switched to Walk",
    ["%s. Перенесено предметов: %d"] = "%s. Items moved: %d",
    ["нет записи удара: ударьте вручную "] = "no swing recorded: hit manually ",
    ["дерево топором"] = "a tree with an axe",
    ["руду киркой"] = "an ore with a pickaxe",
    [" 2+ раза"] = " 2+ times",
    ["у цели нет деталей"] = "target has no parts",
    ["лимит ударов"] = "swing limit",
    ["цель уничтожена"] = "target destroyed",
    ["дерево срублено"] = "tree felled",
    ["персонаж пропал"] = "character lost",
    ["нет деталей"] = "no parts",
    ["%s, ударов: %d"] = "%s, swings: %d",
    ["Сбор пропущен: Grabby не записан (возьмите и поставьте предмет им вручную)"] = "Collect skipped: Grabby not recorded (grab and drop an item with it manually)",
    ["Сбор: осталось %d..."] = "Collecting: %d left...",
    ["Нет персонажа"] = "No character",
    ["Целей не найдено (проверьте фильтры и регионы)"] = "No targets found (check filters and regions)",
    ["%s %d/%d (до цели %.0f)..."] = "%s %d/%d (target distance %.0f)...",
    ["Дерево"] = "Tree",
    ["Руда"] = "Ore",
    ["нет записи"] = "no record",
    ["Готово: целей %d, перенесено предметов %d"] = "Done: targets %d, items moved %d",
    ["Предмет пропал"] = "Item is gone",
    ["Несу выбранный предмет: "] = "Carrying selected item: ",
    ["Готово: %s (предметов: %d)"] = "Done: %s (items: %d)",
    ["Точка выгрузки: текущее место"] = "Drop point: current position",
    ["Деревья"] = "Trees",
    ["Руды"] = "Ores",
    ["Настр."] = "Settings",
    ["Готов"] = "Ready",
    ["Старт"] = "Start",
    ["Стоп"] = "Stop",
    ["Старт: предметы"] = "Start: items",
    ["Старт: деревья"] = "Start: trees",
    ["Старт: руды"] = "Start: ores",
    ["Старт (откройте вкладку)"] = "Start (open a tab)",
    ["Останавливаю..."] = "Stopping...",
    ["Откройте вкладку Предметы, Деревья или Руды"] = "Open the Items, Trees or Ores tab",
    ["ДА"] = "YES",
    ["НЕТ"] = "NO",
    ["Точка выгрузки = здесь"] = "Drop point = here",
    ["Точка выгрузки сохранена"] = "Drop point saved",
    [": нажмите, чтобы выбрать"] = ": tap to select",
    [" (нет рядом)"] = " (none nearby)",
    ["Рядом ничего не найдено. Впишите название в поле вручную."] = "Nothing found nearby. Type the name in the field manually.",
    ["Очистить"] = "Clear",
    ["Grabby: готов (UUID "] = "Grabby: ready (UUID ",
    ["Grabby: возьмите и поставьте предмет им вручную 1 раз"] = "Grabby: grab and drop an item with it manually once",
    ["Предметы (через ,)"] = "Items (comma-separated)",
    ["Выбрать из списка..."] = "Pick from list...",
    ["выкл"] = "off",
    ["добавить имя"] = "add name",
    ["перенести предмет"] = "carry item",
    ["Нажатие: "] = "Tap: ",
    ["Тап по предмету в мире: имя добавится в список (повторный тап уберёт)"] = "Tap an item in the world: its name is added to the list (tap again to remove)",
    ["Тап по предмету в мире: он сразу будет перенесён в точку выгрузки"] = "Tap an item in the world: it will be carried to the drop point right away",
    ["Очистить список предметов"] = "Clear item list",
    ["Список пуст: берутся любые предметы с Draggable"] = "List is empty: any Draggable item is used",
    ["Под нажатием ничего нет"] = "Nothing under the tap",
    ["Это не предмет: "] = "Not an item: ",
    ["Добавлено: "] = "Added: ",
    ["Убрано: "] = "Removed: ",
    ["Уже идёт работа: нажмите Стоп"] = "Already working: press Stop",
    ["Топор"] = "Axe",
    ["Кирка"] = "Pickaxe",
    ["выбран "] = "selected ",
    ["авто "] = "auto ",
    ["Нет записанных инструментов: ударьте вручную 2+ раза"] = "No recorded tools: hit manually 2+ times",
    ["Найдено %d: %s"] = "Found %d: %s",
    ["Выбрать тип из списка..."] = "Pick type from list...",
    ["Типы деревьев"] = "Tree types",
    ["Типы руд"] = "Ore types",
    ["Показать цели рядом"] = "Show nearby targets",
    ["Профиль"] = "Profile",
    ["Сохранить профиль"] = "Save profile",
    ["Профиль '%s' сохранён (%s)"] = "Profile '%s' saved (%s)",
    ["файл"] = "file",
    ["только память сессии"] = "session memory only",
    ["Загрузить профиль"] = "Load profile",
    ["Профиль '"] = "Profile '",
    ["' не найден"] = "' not found",
    ["' загружен"] = "' loaded",
    ["Список профилей"] = "List profiles",
    ["Профили: "] = "Profiles: ",
    ["нет"] = "none",
    [" (файлы недоступны)"] = " (files unavailable)",
    ["Сбросить все настройки"] = "Reset all settings",
    ["Настройки сброшены к значениям по умолчанию"] = "Settings reset to defaults",
    ["Закрыть скрипт"] = "Close script",
    ["Загружен профиль default"] = "Loaded profile default",
    [" (из памяти сессии)"] = " (from session memory)",
    ["недоступны (профили только в памяти)"] = "unavailable (profiles in memory only)",
    ["Телепорт"] = "Teleport",
    ["Сила топора (Power, 0=выкл)"] = "Axe power (0=off)",
    ["Сила кирки (Power, 0=выкл)"] = "Pickaxe power (0=off)",
    ["Добавка к заряду удара, с"] = "Swing charge margin, s",
    ["Пропуск особых (нужен свой инструмент)"] = "Skip special (needs a specific tool)",
    ["Подъём при телепорте, студы"] = "Teleport lift, studs",
    ["Имя точки"] = "Spot name",
    ["Сохранить здесь"] = "Save here",
    ["Координаты X,Y,Z"] = "Coordinates X,Y,Z",
    ["Добавить по координатам"] = "Add by coordinates",
    ["Сохранённые точки:"] = "Saved spots:",
    ["Нет сохранённых точек"] = "No saved spots",
    ["Идти"] = "Go",
    ["Точка сохранена: "] = "Spot saved: ",
    ["Неверные координаты (нужно 3 или 12 чисел)"] = "Invalid coordinates (need 3 or 12 numbers)",
    ["Телепорт: "] = "Teleported: ",
    ["Точки задаёте только вы: координаты из файлов игры не читаются (риск оказаться в стене или под землёй)."] = "Spots are set by you only: coordinates are not read from game files (risk of ending up in a wall or underground).",
    ["Макс. скорость магнита (0=без лимита)"] = "Magnet max speed (0=unlimited)",
    ["Гасить скорость предметов после"] = "Zero item velocity after",
    ["Инструменты"] = "Tools",
    ["Авто-экипировка"] = "Auto-equip",
    ["Прижимать к земле"] = "Snap to ground",
    ["Поиск земли: выше точки, студы"] = "Ground search: above point, studs",
    ["Поиск земли: ниже точки, студы"] = "Ground search: below point, studs",
    ["Допуск высоты земли, студы"] = "Ground height tolerance, studs",
    ["Предупреждать, если под точкой пусто"] = "Warn if nothing below the spot",
    ["Подъём над постройкой (точка выгрузки)"] = "Lift above structure (drop point)",
    ["ВНИМАНИЕ: "] = "WARNING: ",
    ["Ремоут с индексом %s не найден или это не RemoteEvent: проверьте индексы в «Настр.»"] = "Remote with index %s not found or not a RemoteEvent: check the indices in Settings",
    ["В этой сессии остался старый хук BaRu 9.4: он может ломать использование предметов. Перезайдите в игру и запустите скрипт заново."] = "An old BaRu 9.4 hook is still active in this session: it can break item usage. Rejoin the game and run the script again.",
    ["Авто-экипировка выключена: держите нужный инструмент в руке (UUID %s)"] = "Auto-equip is off: hold the needed tool in your hand (UUID %s)",
    ["Масштаб окна %.2f вне рекомендуемого диапазона 0.5-2: окно может стать нечитаемым"] = "Window scale %.2f is outside the recommended 0.5-2 range: the window may become unreadable",
    ["Телепорт отменён: персонаж не найден"] = "Teleport cancelled: character not found",
    ["Земля под точкой '%s' на высоте %.0f, а задано %.0f: телепорт по заданным координатам"] = "Ground below spot '%s' is at height %.0f but %.0f was given: teleporting to the given coordinates",
    ["Земля под точкой '%s' не найдена: телепорт по заданным координатам"] = "No ground found below spot '%s': teleporting to the given coordinates",
    ["Телепорт: %s [%.1f, %.1f, %.1f]"] = "Teleported: %s [%.1f, %.1f, %.1f]",
    ["Под точкой '%s' нет поверхности: возможно падение в пустоту"] = "No surface below spot '%s': you may fall into the void",
    ["Строка скопирована: "] = "Line copied: ",
    ["Строка выведена в консоль: "] = "Line printed to console: ",
    ["Локации лежат в таблице LOCATIONS в начале файла: добавляйте строки вида {\"Название\", X, Y, Z}. По умолчанию телепорт идёт точно в заданные координаты."] = "Locations are in the LOCATIONS table at the top of the file: add lines like {\"Name\", X, Y, Z}. By default the teleport goes exactly to the given coordinates.",
    ["Фильтр"] = "Filter",
    ["Локации (из файла)"] = "Locations (from file)",
    ["Свои точки"] = "My spots",
    ["Ничего не найдено"] = "Nothing found",
    ["В LOCATIONS пропущено строк с ошибками: %d"] = "Rows with errors skipped in LOCATIONS: %d",
    ["Точка выгрузки по постройке"] = "Drop point from a structure",
    ["Выбрать постройку кликом: "] = "Pick structure by click: ",
    ["ВКЛ"] = "ON",
    ["ВЫКЛ"] = "OFF",
    ["Нажмите на постройку в мире: точка выгрузки станет над ней"] = "Tap a structure in the world: the drop point will be above it",
    ["Не удалось определить координаты постройки"] = "Could not determine the structure coordinates",
    ["Точка выгрузки: %s [%.1f, %.1f, %.1f]"] = "Drop point: %s [%.1f, %.1f, %.1f]",
    ["UUID инструмента"] = "Tool UUID",
    ["Ставить основанием на точку"] = "Place by bottom on the point",
    ["Сохранять наклон предмета"] = "Keep item orientation",
    ["Без столкновений при переносе"] = "No collisions while carrying",
    ["Радиус поля Grabby"] = "Grabby field radius",
    ["Игрок: отступ от точки"] = "Player: offset from point",
    ["Игрок: высота над точкой"] = "Player: height above point",
    ["Пешком: вперёд, студы"] = "Walking: forward, studs",
    ["Пешком: высота"] = "Walking: height",
    ["Держать у точки, с"] = "Hold at point, s",
    ["Пауза между поездками, с"] = "Pause between trips, s",
    ["Высота при телепорте к предмету"] = "Height when teleporting to item",
    ["Где искать бесхозные (пути)"] = "Where to look for unowned (paths)",
    ["Шаг перемещения точки"] = "Point move step",
    ["Оси"] = "Axes",
    ["Мировые"] = "World",
    ["По камере"] = "By camera",
    ["Показывать маркер"] = "Show marker",
    ["Размер маркера"] = "Marker size",
    ["Дальность луча камеры"] = "Camera ray distance",
    ["К игроку: отступ сзади, студы"] = "To player: offset behind, studs",
    ["К базе: высота над центром, студы"] = "To base: height above center, studs",
    ["Яркость включена"] = "Brightness on",
    ["Яркость (Brightness)"] = "Brightness level",
    ["Время суток (ClockTime)"] = "Time of day (ClockTime)",
    ["Фиксировать время суток"] = "Lock time of day",
    ["Убрать туман"] = "Remove fog",
    ["Окружающий свет (0-255)"] = "Ambient light (0-255)",
    ["Экспозиция"] = "Exposure",
    ["Отключать эффекты (размытие, дымка)"] = "Disable effects (blur, haze)",
    ["Свет на персонаже"] = "Character light",
    ["Свет на персонаже: радиус"] = "Character light: radius",
    ["Свет на персонаже: яркость"] = "Character light: brightness",
    ["Ремоут с индексом %s не найден или это не RemoteEvent: проверьте индексы в Настройки -> Ремоуты"] = "Remote with index %s not found or not a RemoteEvent: check the indices in Settings -> Remotes",
    ["Точка: куда смотрит камера [%.1f, %.1f, %.1f]"] = "Point: where the camera looks [%.1f, %.1f, %.1f]",
    ["Луч камеры ни во что не попал: точка поставлена на конце луча"] = "The camera ray hit nothing: the point is placed at the end of the ray",
    ["Рука не смогла взять предмет: он может быть слишком тяжёлым или длинным для руки, попробуйте Grabby"] = "The hand could not grab the item: it may be too heavy or too long for the hand, try Grabby",
    ["Grabby не пометил предметы: проверьте дистанцию захвата и что инструмент в руке"] = "Grabby did not mark any items: check the grab distance and that the tool is in hand",
    ["Точка не была задана: взята ваша позиция. Двигайте точку кнопками на вкладке Предметы."] = "The point was not set: your position was used. Move the point with the buttons on the Items tab.",
    ["Игрок %s сейчас не загружен рядом (его позиция недоступна): подождите или подойдите ближе"] = "Player %s is not loaded nearby right now (position unavailable): wait or come closer",
    ["Телепорт к игроку: %s"] = "Teleported to player: %s",
    ["Телепорт к базе %s [%.1f, %.1f, %.1f]"] = "Teleported to base %s [%.1f, %.1f, %.1f]",
    ["Диагностика баз выведена в консоль"] = "Base diagnostics printed to the console",
    ["Мир"] = "World",
    ["Настройки"] = "Settings",
    ["ТП"] = "TP",
    ["Точка выгрузки"] = "Drop point",
    ["не задана"] = "not set",
    ["Влево"] = "Left",
    ["Вправо"] = "Right",
    ["Вниз"] = "Down",
    ["Вверх"] = "Up",
    ["Назад"] = "Back",
    ["Вперёд"] = "Forward",
    ["Вниз (-Y)"] = "Down (-Y)",
    ["Вверх (+Y)"] = "Up (+Y)",
    ["Шаг: "] = "Step: ",
    ["Оси: "] = "Axes: ",
    ["Точка = моя позиция"] = "Point = my position",
    ["Точка: ваша позиция [%.1f, %.1f, %.1f]"] = "Point: your position [%.1f, %.1f, %.1f]",
    ["Точка = куда смотрит камера"] = "Point = where the camera looks",
    ["Маркер: "] = "Marker: ",
    ["Проверить: телепорт к точке"] = "Check: teleport to the point",
    ["Точка не задана"] = "Point is not set",
    ["Вы у точки выгрузки"] = "You are at the drop point",
    ["Других игроков нет"] = "No other players",
    ["База %s: %s"] = "Base %s: %s",
    ["Базы не найдены (Workspace.World.Property)"] = "No bases found (Workspace.World.Property)",
    ["Игроки"] = "Players",
    ["Обновить список игроков"] = "Refresh player list",
    ["Базы игроков"] = "Player bases",
    ["Обновить базы"] = "Refresh bases",
    ["Диагностика баз (в консоль)"] = "Base diagnostics (to console)",
    ["Яркость держится постоянно, пока включена. Параметры: Настройки -> Мир."] = "Brightness is held constantly while on. Parameters: Settings -> World.",
    ["Яркость: "] = "Brightness: ",
    ["Свет на персонаже: "] = "Character light: ",
    ["Тайминги"] = "Timings",
    ["Поиск"] = "Search",
    ["Точка"] = "Point",
    ["Профили"] = "Profiles",
    ["Ремоуты"] = "Remotes",
    ["Grabby-инструмент: не записан"] = "Grabby tool: not recorded",
    ["Grabby-инструмент: "] = "Grabby tool: ",
    ["Нет записанных инструментов: возьмите и поставьте предмет им вручную"] = "No recorded tools: grab and drop an item with it manually",
    ["Список лежит в таблице LOCATIONS в начале файла: добавляйте строки вида {\"Название\", X, Y, Z}."] = "The list is in the LOCATIONS table at the top of the file: add lines like {\"Name\", X, Y, Z}.",
    ["Сохранённые точки выгрузки"] = "Saved drop points",
    ["Название точки"] = "Point name",
    ["Сохранить точку выгрузки"] = "Save current drop point",
    ["Сохранить мою позицию"] = "Save my position",
    ["Нет сохранённых точек выгрузки"] = "No saved drop points",
    ["Выбрать"] = "Select",
    ["Точка выгрузки сохранена: %s [%.1f, %.1f, %.1f]"] = "Drop point saved: %s [%.1f, %.1f, %.1f]",
    ["Телепорт к точке: %s"] = "Teleported to drop point: %s",
    ["Точка удалена: %s"] = "Drop point deleted: %s",
    ["Точка %d"] = "Point %d",
}

local function hasCyr(str) return str:find("[\208\209]") ~= nil end
local function escPat(str) return (str:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

local function tplToPattern(tpl)
    local pat, i, n = {}, 1, #tpl
    while i <= n do
        local c = tpl:sub(i, i)
        if c == "%" then
            local spec = tpl:match("^%%[%-%d%.]*[dsf]", i)
            if spec then
                local conv = spec:sub(-1)
                pat[#pat + 1] = (conv == "s" and "(.-)") or (conv == "d" and "(%-?%d+)") or "(%-?[%d%.]+)"
                i += #spec
            else
                pat[#pat + 1] = "%%"
                i += 1
            end
        else
            pat[#pat + 1] = escPat(c)
            i += 1
        end
    end
    return "^" .. table.concat(pat) .. "$"
end

local EN_TPL, EN_FRAG = {}, {}
for ru, en in pairs(EN) do
    if ru:find("%%[%-%d%.]*[dsf]") then
        EN_TPL[#EN_TPL + 1] = { pat = tplToPattern(ru), en = en }
    elseif #ru > 3 then
        EN_FRAG[#EN_FRAG + 1] = { ru = ru, en = en }
    end
end
table.sort(EN_FRAG, function(a, b) return #a.ru > #b.ru end)

local function replacePlain(str, from, to)
    local out, pos = {}, 1
    while true do
        local a, b = str:find(from, pos, true)
        if not a then break end
        out[#out + 1] = str:sub(pos, a - 1)
        out[#out + 1] = to
        pos = b + 1
    end
    out[#out + 1] = str:sub(pos)
    return table.concat(out)
end

local function L(str)
    if CFG.Lang ~= "EN" or type(str) ~= "string" or not hasCyr(str) then return str end
    local direct = EN[str]
    if direct and not str:find("%%[%-%d%.]*[dsf]") then return direct end
    for _, t in ipairs(EN_TPL) do
        local caps = { str:match(t.pat) }
        if #caps > 0 then
            for i, c in ipairs(caps) do
                if type(c) == "string" and hasCyr(c) then caps[i] = L(c) end
            end
            local ok, res = pcall(string.format, t.en, table.unpack(caps))
            if ok then return res end
        end
    end
    for _, f in ipairs(EN_FRAG) do
        if str:find(f.ru, 1, true) then str = replacePlain(str, f.ru, f.en) end
    end
    return str
end



-- ===================== СОСТОЯНИЕ =====================
local running, stopFlag = false, false
local dropPoint = nil -- Vector3: точка, куда складываем предметы
local cleanupFn = nil
local toolOut = nil
local statusLabel

local function setStatus(t)
    if statusLabel then statusLabel.Text = L(t) end
    print("[carrier]", t)
end

-- Вместо запретов предупреждения: показываются в статусе и консоли, действие всё равно выполняется.
local warnedKeys = {}
local function warnUser(msg, key)
    if key then
        if warnedKeys[key] then return end
        warnedKeys[key] = true
    end
    setStatus(L("ВНИМАНИЕ: ") .. L(msg))
    warn("[carrier] " .. tostring(msg))
end

local function fireIdx(idx, data)
    local r = kids[tonumber(idx) or 0]
    if not r or not r:IsA("RemoteEvent") then
        warnUser(("Ремоут с индексом %s не найден или это не RemoteEvent: проверьте индексы в Настройки -> Ремоуты")
            :format(tostring(idx)), "badidx" .. tostring(idx))
        return false
    end
    pcall(r.FireServer, r, data)
    return true
end
local function handFire(key, data) return fireIdx(CFG["Hand" .. key], data) end
local function toolFire(key, data) return fireIdx(CFG["Tool" .. key], data) end
local function actRaw(uuid, name, data)
    return toolFire("Act", { Name = name, UUID = uuid, Data = data })
end

-- ===================== ЗАПИСЬ ДЕЙСТВИЙ ИНСТРУМЕНТА (Grabby) =====================
local manual = {
    busy = false, seenHand = 0, seenTool = 0, lastDone = 0,
    lastTool = nil, lastHand = nil, sig = nil, stableSince = 0, notified = nil,
}

env.CarrierKids = kids

-- Что слушает хук: достать/убрать/действие тула и рука (взять/отпустить). Список можно менять в настройках.
local function rebuildWatch()
    env.CarrierIdx = {
        equip = CFG.ToolEquip, unequip = CFG.ToolUnequip, act = CFG.ToolAct,
        hgrab = CFG.HandGrab, hrel = CFG.HandRelease,
    }
    local w = {}
    for _, idx in pairs(env.CarrierIdx) do
        local r = kids[tonumber(idx) or 0]
        if r then w[r] = true end
    end
    env.CarrierWatch = w
end
rebuildWatch()

-- Сюда приходят только вызовы самой игры (наши собственные хук пропускает).
local lastKind = nil
env.CarrierRec = function(self, a)
    local I = env.CarrierIdx
    if self == kids[I.hgrab] then
        manual.seenHand += 1
        manual.lastHand = { t = os.clock(), obj = type(a) == "table" and a.Object or nil }
        return
    end
    if self == kids[I.hrel] then return end
    if self == kids[I.equip] then lastKind = "equip" return end
    if self == kids[I.unequip] then lastKind = "unequip" return end
    if self ~= kids[I.act] or type(a) ~= "table" then return end
    local d = a.Data
    if type(d) ~= "table" then return end
    local uuid = a.UUID and tostring(a.UUID)
    local ctx = lastKind

    if d.Position ~= nil then
        GG.grab = { Name = a.Name }
        if uuid then GG.toolUuid = uuid GG.grabbers[uuid] = true end
        manual.seenTool += 1
        if typeof(d.Position) == "Vector3" then
            manual.lastTool = { t = os.clock(), pos = d.Position, uuid = uuid }
        end
        lastKind = "grab"
    elseif d.CF ~= nil then
        GG.drop = { Name = a.Name }
        if uuid then GG.toolUuid = uuid GG.grabbers[uuid] = true end
        lastKind = "drop"
    elseif d.HitPart ~= nil then
        lastKind = "hit" -- удары топора и кирки здесь не используются
    elseif next(d) == nil then
        if ctx == "equip" then
            GG.stop_equip = { Name = a.Name }
        elseif ctx == "grab" or ctx == "drop" or ctx == "unequip" then
            GG["stop_" .. ctx] = { Name = a.Name }
            GG.stop = { Name = a.Name }
        end
        lastKind = "stop"
    end
end

-- Хук только читает вызовы FireServer и ничего не меняет. ВАЖНО: внутри хука нельзя вызывать
-- методы Instance (FindFirstChild, IsA...): каждый такой вызов сам проходит через __namecall,
-- затирает имя текущего метода, и оригинальный FireServer потом вызывается неправильно.
-- Поэтому здесь только поиск в заранее собранной таблице.
if env.CarrierHooked and (env.CarrierHookVersion or 0) < 6 then
    warnUser("В этой сессии остался хук старой версии: точное распознавание Grabby заработает после перезахода в игру. Захват рукой распознаётся и без него.", "oldhook")
end
if not env.CarrierHooked and hookmetamethod and getnamecallmethod then
    env.CarrierHooked = true
    env.CarrierHookVersion = 6
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        local W = env.CarrierWatch
        if W and method == "FireServer" and W[self] and not (checkcaller and checkcaller()) then
            local a = ({ ... })[1]
            if type(a) ~= "table" then a = nil end
            task.spawn(env.CarrierRec, self, a)
        end
        if setnamecallmethod then setnamecallmethod(method) end
        return old(self, ...)
    end)
end

-- ===================== МИР: ВСПОМОГАТЕЛЬНЫЕ =====================
local function getChar()
    local c = lp.Character
    local hrp = c and c:FindFirstChild("HumanoidRootPart")
    local hum = c and c:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then return hrp, hum end
end

local function getFolder()
    local w = workspace:FindFirstChild("World")
    return w and w:FindFirstChild("LooseItems")
end

local function flatDist(a, b)
    return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

-- нижняя точка детали по высоте (учитывает поворот)
local function bottomY(p)
    local cf, s = p.CFrame, p.Size
    local ext = (math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.RightVector.Y) * s.X
        + math.abs(cf.LookVector.Y) * s.Z) / 2
    return p.Position.Y - ext
end

-- самая нижняя точка предмета (по всем деталям)
local function lowestY(item)
    local low
    local function consider(p)
        local y = bottomY(p)
        if not low or y < low then low = y end
    end
    if item:IsA("BasePart") then consider(item) end
    for _, d in ipairs(item:GetDescendants()) do
        if d:IsA("BasePart") then consider(d) end
    end
    return low
end

-- главная деталь предмета: PrimaryPart или самая крупная
local function rootPart(item)
    if item:IsA("BasePart") then return item end
    if item:IsA("Model") and item.PrimaryPart then return item.PrimaryPart end
    local best, bv
    for _, d in ipairs(item:GetDescendants()) do
        if d:IsA("BasePart") then
            local v = d.Size.X * d.Size.Y * d.Size.Z
            if not bv or v > bv then best, bv = d, v end
        end
    end
    return best
end

local function surfacePoint(item, fromPos, center)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances = { item }
    local hit = workspace:Raycast(fromPos, center - fromPos, rp)
    return hit and hit.Position or center
end

-- владелец: у "своего" предмета внутри лежит ObjectValue "Owner"
local function ownerState(item)
    local o = item:FindFirstChild("Owner")
    if not (o and o:IsA("ObjectValue")) or o.Value == nil then return "none" end
    return tostring(o.Value) == lp.Name and "me" or "other"
end

local function resolvePath(path)
    local cur = workspace
    for p in tostring(path):gmatch("[^%.]+") do
        cur = cur and cur:FindFirstChild(p)
    end
    return cur
end

local function parseNames(str)
    local set = {}
    for n in tostring(str):gmatch("[^,]+") do
        n = n:match("^%s*(.-)%s*$")
        if n ~= "" then set[n] = true end
    end
    return set
end

-- переключение имени в списке "a, b, c" (режим "Нажатие: добавить имя")
local function csvToggle(csv, name)
    local list, found = {}, false
    for t in tostring(csv):gmatch("[^,]+") do
        t = t:match("^%s*(.-)%s*$")
        if t ~= "" then
            if t == name then found = true else list[#list + 1] = t end
        end
    end
    if not found then list[#list + 1] = name end
    return table.concat(list, ", "), not found
end

-- ===================== ТОЧКА ВЫГРУЗКИ И МАРКЕР =====================
local marker, pole
local pointChanged = function() end -- заменяется в блоке GUI

local function ensureMarker()
    if not (marker and marker.Parent) then
        marker = Instance.new("Part")
        marker.Name = "CarrierPointMarker"
        marker.Shape = Enum.PartType.Ball
        marker.Anchored = true
        marker.CanCollide = false
        marker.CanQuery = false
        marker.CanTouch = false
        marker.CastShadow = false
        marker.Material = Enum.Material.Neon
        marker.Color = Color3.fromRGB(255, 200, 60)
        marker.Transparency = 0.3
    end
    if not (pole and pole.Parent) then
        pole = Instance.new("Part")
        pole.Name = "CarrierPointPole"
        pole.Anchored = true
        pole.CanCollide = false
        pole.CanQuery = false
        pole.CanTouch = false
        pole.CastShadow = false
        pole.Material = Enum.Material.Neon
        pole.Color = Color3.fromRGB(255, 200, 60)
        pole.Transparency = 0.5
    end
end

local function updateMarker()
    if CFG.ShowMarker and dropPoint then
        ensureMarker()
        local sz = tonumber(CFG.MarkerSize) or 2
        marker.Size = Vector3.new(sz, sz, sz)
        marker.Position = dropPoint
        marker.Parent = workspace

        -- вертикальная линия до земли помогает оценить высоту точки
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character, marker, pole }
        local res = workspace:Raycast(dropPoint, Vector3.new(0, -300, 0), rp)
        local len = res and (dropPoint.Y - res.Position.Y) or 20
        if len > 0.2 then
            pole.Size = Vector3.new(0.15, len, 0.15)
            pole.Position = dropPoint - Vector3.new(0, len / 2, 0)
            pole.Parent = workspace
        else
            pole.Parent = nil
        end
    else
        if marker then marker.Parent = nil end
        if pole then pole.Parent = nil end
    end
end

local function setPoint(v)
    dropPoint = v
    updateMarker()
    pointChanged()
end

local function feetPosition()
    local hrp, hum = getChar()
    if not hrp then return nil end
    return hrp.Position - Vector3.new(0, (hum.HipHeight or 2) + hrp.Size.Y / 2, 0)
end

local function movePoint(dir)
    local base = dropPoint or feetPosition() or Vector3.zero
    setPoint(base + dir * (tonumber(CFG.StepSize) or 5))
end

-- направления кнопок: 1=влево/-X 2=вправо/+X 3=вниз 4=вверх 5=назад/-Z 6=вперёд/+Z
local function axisDir(i)
    if CFG.AxisMode == "По камере" then
        local cf = workspace.CurrentCamera.CFrame
        local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.new(0, 0, -1)
        local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
        right = right.Magnitude > 0.01 and right.Unit or Vector3.new(1, 0, 0)
        return ({ -right, right, Vector3.new(0, -1, 0), Vector3.new(0, 1, 0), -fwd, fwd })[i]
    end
    return ({ Vector3.new(-1, 0, 0), Vector3.new(1, 0, 0), Vector3.new(0, -1, 0),
        Vector3.new(0, 1, 0), Vector3.new(0, 0, -1), Vector3.new(0, 0, 1) })[i]
end

local function pointToCameraRay()
    local cam = workspace.CurrentCamera
    local dist = tonumber(CFG.RayDistance) or 500
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = { lp.Character, marker, pole }
    local res = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * dist, rp)
    if res then
        setPoint(res.Position)
        setStatus(("Точка: куда смотрит камера [%.1f, %.1f, %.1f]"):format(res.Position.X, res.Position.Y, res.Position.Z))
    else
        local far = cam.CFrame.Position + cam.CFrame.LookVector * dist
        setPoint(far)
        warnUser("Луч камеры ни во что не попал: точка поставлена на конце луча")
    end
end

-- ===================== ИНСТРУМЕНТЫ =====================
local function grabberUuid()
    local u = tostring(CFG.GrabberUuid or "")
    if u ~= "" then return u end
    return GG.toolUuid
end

local function grabbyReady()
    return grabberUuid() ~= nil and GG.grab ~= nil and GG.drop ~= nil and GG.stop ~= nil
end

-- действие Grabby по записанному названию
local function toolAct(key, data)
    local rec = GG[key] or GG.stop
    local u = grabberUuid()
    if not (rec and u) then return false end
    actRaw(u, rec.Name, data)
    return true
end

-- Убираем только тот инструмент, который достали мы сами: запросы "убрать" для UUID, которых нет
-- в инвентаре, вызывают ошибки сервера.
local function equipTool(uuid)
    uuid = tostring(uuid)
    if toolOut == uuid then return end
    if not CFG.AutoEquip then
        toolOut = uuid
        warnUser(("Авто-экипировка выключена: держите нужный инструмент в руке (UUID %s)"):format(uuid), "manualequip")
        return
    end
    if toolOut and toolOut ~= uuid then toolFire("Unequip", { UUID = toolOut }) end
    task.wait(0.2)
    toolFire("Equip", { UUID = uuid })
    task.wait(0.15)
    local en = GG.stop_equip and GG.stop_equip.Name
    if en then actRaw(uuid, en, {}) end
    task.wait(CFG.EquipWait)
    toolOut = uuid
end

local function unequipTool()
    if toolOut then
        if CFG.AutoEquip then
            toolFire("Unequip", { UUID = toolOut })
            if toolOut == tostring(grabberUuid()) then toolAct("stop_unequip", {}) end
        end
        toolOut = nil
    end
end

-- ===================== ПЕРЕНОС ПРЕДМЕТОВ =====================
local function skipDistance()
    if CFG.Method == "Grabby" then
        return math.max(CFG.SkipNearDrop, CFG.FieldRadius + CFG.CarryForward + 6)
    end
    return CFG.SkipNearDrop
end

local function findItems(origin)
    local list = {}
    local folder = getFolder()
    local skipD = skipDistance()
    local names = parseNames(CFG.ItemName)
    local anyName = next(names) == nil

    if folder then
        for _, v in ipairs(folder:GetChildren()) do
            local nameOk = (anyName and v:GetAttribute("Draggable") == true) or names[v.Name]
            if nameOk and not v:GetAttribute("PlayerDragging")
                and v:GetAttribute("ActivelyDragging") ~= true
                and ownerState(v) ~= "other" then
                local ok, p = pcall(function() return v:GetPivot().Position end)
                if ok then
                    local d = (p - origin).Magnitude
                    if d > skipD and d <= CFG.MaxRange then
                        table.insert(list, { item = v, d = d })
                    end
                end
            end
        end
    end

    -- предметы без владельца (например, Shrub.Fruit.Blueberries)
    if CFG.Unowned then
        for rootPath in tostring(CFG.UnownedRoots):gmatch("[^,]+") do
            local root = resolvePath(rootPath:match("^%s*(.-)%s*$"))
            if root then
                for _, d in ipairs(root:GetDescendants()) do
                    if (d:IsA("Model") or d:IsA("BasePart"))
                        and d.Parent and d.Parent.Name == CFG.UnownedContainer
                        and (anyName or names[d.Name])
                        and ownerState(d) == "none"
                        and not (folder and d:IsDescendantOf(folder)) then
                        local ok, p = pcall(function() return d:GetPivot().Position end)
                        if ok then
                            local dist = (p - origin).Magnitude
                            if dist > skipD and dist <= CFG.MaxRange then
                                table.insert(list, { item = d, d = dist, unowned = true })
                            end
                        end
                    end
                end
            end
        end
    end

    table.sort(list, function(a, b) return a.d < b.d end)
    return list
end

-- подойти к предмету на дистанцию захвата
local function approach(hrp, hum, ip)
    if CFG.Mode == "Teleport" then
        local flat = Vector3.new(hrp.Position.X - ip.X, 0, hrp.Position.Z - ip.Z)
        flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
        hrp.CFrame = CFrame.new(ip + flat * CFG.GrabDistance + Vector3.new(0, CFG.TeleportUp, 0))
        task.wait(CFG.GrabDelay)
    else
        local t = os.clock()
        while (hrp.Position - ip).Magnitude > CFG.GrabDistance + 1.5
            and os.clock() - t < CFG.WalkTimeout and not stopFlag do
            hum:MoveTo(ip)
            task.wait(0.2)
        end
    end
end

-- Описание каждого переносимого предмета: где он стоит относительно "опорного" (rel), какой деталью
-- его тянем (part) и каким должен быть наклон. Цель предмета = точка + rel.
local function buildEntries(items, refPos)
    local list, minB = {}, math.huge
    for _, item in ipairs(items) do
        local part = rootPart(item)
        if part then
            local pivot = item:GetPivot()
            local origRot = pivot.Rotation
            local desiredRot = CFG.KeepOrientation and origRot or CFrame.new()
            local bottom = lowestY(item) or pivot.Position.Y
            if bottom < minB then minB = bottom end
            list[#list + 1] = {
                item = item, part = part, pivotPos = pivot.Position,
                desiredRot = desiredRot, bottom = bottom,
                partOff = (desiredRot * origRot:Inverse()):VectorToWorldSpace(part.Position - pivot.Position),
            }
        end
    end
    for _, e in ipairs(list) do
        local rel = e.pivotPos - refPos
        if CFG.PlaceByBottom then
            e.rel = Vector3.new(rel.X, e.pivotPos.Y - minB, rel.Z)
        else
            e.rel = rel
        end
    end
    return list
end

-- "магниты" на предметах: сначала держат их на месте, потом тянут к цели
local function startMagnets(list)
    for _, e in ipairs(list) do
        local att = Instance.new("Attachment")
        att.Parent = e.part

        local maxV = tonumber(CFG.MagnetMaxVelocity) or 0
        local ap = Instance.new("AlignPosition")
        ap.Mode = Enum.PositionAlignmentMode.OneAttachment
        ap.Attachment0 = att
        ap.MaxForce = math.huge
        ap.MaxVelocity = maxV > 0 and maxV or math.huge
        ap.Responsiveness = tonumber(CFG.MagnetStrength) or 50
        ap.Position = e.part.Position
        ap.Parent = att

        local ao = Instance.new("AlignOrientation")
        ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
        ao.Attachment0 = att
        ao.CFrame = e.desiredRot
        ao.MaxTorque = math.huge
        ao.Responsiveness = tonumber(CFG.MagnetStrength) or 50
        ao.Parent = att

        e.att, e.ap, e.ao = att, ap, ao

        -- длинные и тяжёлые предметы не должны цепляться за землю во время переноса
        if CFG.NoCollide then
            e.collide = {}
            local function off(p)
                e.collide[p] = p.CanCollide
                p.CanCollide = false
            end
            if e.item:IsA("BasePart") then off(e.item) end
            for _, d in ipairs(e.item:GetDescendants()) do
                if d:IsA("BasePart") then off(d) end
            end
        end
    end
end

local function placeEntries(list, teleport, point)
    for _, e in ipairs(list) do
        e.target = point + e.rel
        if e.ap then e.ap.Position = e.target + e.partOff end
        if teleport then
            pcall(function() e.item:PivotTo(CFrame.new(e.target) * e.desiredRot) end)
        end
    end
end

local function stopEntriesVelocity(list)
    for _, e in ipairs(list) do
        local item = e.item
        if item and item.Parent then
            local parts = {}
            if item:IsA("BasePart") then parts[1] = item end
            for _, d in ipairs(item:GetDescendants()) do
                if d:IsA("BasePart") then parts[#parts + 1] = d end
            end
            for _, part in ipairs(parts) do
                pcall(function()
                    part.AssemblyLinearVelocity = Vector3.zero
                    part.AssemblyAngularVelocity = Vector3.zero
                end)
            end
        end
    end
end

local function destroyMagnets(list)
    for _, e in ipairs(list) do
        pcall(function() if e.att then e.att:Destroy() end end)
        if e.collide then
            for p, v in pairs(e.collide) do pcall(function() p.CanCollide = v end) end
        end
    end
end

local function lookAtSafe(from, to)
    if (from - to).Magnitude < 0.05 then return CFrame.new(from) end
    return CFrame.lookAt(from, to)
end

local function standPos()
    return dropPoint + Vector3.new(0, tonumber(CFG.StandUp) or 3, tonumber(CFG.StandBack) or 6)
end

-- доставка: Teleport = сразу к точке и держим HoldTime, Walk = пешком, потом ставим на точку
local function deliver(hrp, hum, list, held)
    local stand = standPos()
    if CFG.Mode == "Teleport" then
        hrp.CFrame = lookAtSafe(stand, dropPoint)
        task.wait(0.03)
        placeEntries(list, true, dropPoint)
        task.wait(CFG.HoldTime)
    else
        local t1 = os.clock()
        while flatDist(hrp.Position, stand) > 4 and os.clock() - t1 < CFG.WalkTimeout and not stopFlag do
            if not held() then return false, "предметы потеряны по пути" end
            local c = hrp.Position + hrp.CFrame.LookVector * CFG.CarryForward + Vector3.new(0, CFG.CarryHeight, 0)
            placeEntries(list, false, c)
            hum:MoveTo(stand)
            task.wait(0.2)
        end
        placeEntries(list, false, dropPoint)
        task.wait(math.max(CFG.HoldTime, 0.8))
    end
    if not held() then return false, "сервер забрал предметы" end
    return true, "ok"
end

local function rolledBack(hrp)
    task.wait(CFG.RollbackCheck)
    return flatDist(hrp.Position, standPos()) > CFG.RollbackDist
end

-- ----- метод: РУКА (один предмет, в том числе тяжёлый и длинный: решает сервер) -----
-- схватить рукой и дождаться подтверждения; возвращает удерживаемый предмет
-- (после первого взятия бесхозный предмет может переехать в LooseItems как новый объект)
local function handGrab(item, hrp)
    local before = {}
    local loose = getFolder()
    if loose then
        for _, v in ipairs(loose:GetChildren()) do before[v] = true end
    end
    local c0 = item:GetPivot().Position
    handFire("Grab", { Object = item, WorldPos = surfacePoint(item, hrp.Position, c0) })
    handFire("Confirm", {})
    local t0 = os.clock()
    repeat
        task.wait(0.03)
        if item.Parent and item:GetAttribute("PlayerDragging") == lp.Name then
            return item
        elseif loose then
            for _, v in ipairs(loose:GetChildren()) do
                if not before[v] and v:GetAttribute("PlayerDragging") == lp.Name then return v end
            end
        end
    until os.clock() - t0 > CFG.GrabTimeout
    return nil
end

local function carryHand(item)
    local hrp, hum = getChar()
    if not hrp then return false, "нет персонажа" end
    if not rootPart(item) then return false, "у предмета нет детали" end

    approach(hrp, hum, item:GetPivot().Position)
    if stopFlag then return false, "остановлено" end
    if not item.Parent then return false, "предмет исчез" end

    local held = handGrab(item, hrp)
    if not held then
        warnUser("Рука не смогла взять предмет: он может быть слишком тяжёлым или длинным для руки, попробуйте Grabby", "handheavy")
        return false, "захват не принят (далеко?)"
    end

    -- предзахват: схватить, уронить на месте и только потом брать для переноса
    if CFG.PreGrab then
        task.wait(CFG.PreGrabHold)
        handFire("Confirm", {})
        handFire("Release", {})
        task.wait(CFG.PreGrabWait)
        if not held.Parent then return false, "предмет исчез после предзахвата" end
        -- ждём, пока сервер снимет метку "держит", чтобы не принять её за новый захват
        local tw = os.clock()
        while held.Parent and held:GetAttribute("PlayerDragging") == lp.Name and os.clock() - tw < 1.5 do
            task.wait(0.03)
        end
        item = held
        held = handGrab(item, hrp)
        if not held then return false, "повторный захват не принят" end
    end

    if held ~= item then
        print("[carrier] предмет заменён копией:", held:GetFullName())
        item = held
    end

    local entries = buildEntries({ item }, item:GetPivot().Position)
    if #entries == 0 then return false, "у предмета нет детали" end
    startMagnets(entries)

    local conn = RunService.Heartbeat:Connect(function()
        local e = entries[1]
        handFire("Move", { WorldPos = e.target or e.part.Position })
    end)

    local released = false
    local function release()
        if released then return end
        released = true
        conn:Disconnect()
        destroyMagnets(entries)
        if CFG.ZeroVelocity then stopEntriesVelocity(entries) end
        handFire("Confirm", {})
        handFire("Release", {})
        cleanupFn = nil
    end
    cleanupFn = release

    local ok, msg = deliver(hrp, hum, entries, function()
        return item:GetAttribute("PlayerDragging") == lp.Name
    end)

    release()
    if ok and CFG.Mode == "Teleport" and rolledBack(hrp) then
        ok, msg = false, "античит вернул назад"
    end
    return ok, msg, { item }
end

-- ----- метод: GRABBY GRABBER и похожие инструменты (поле, много предметов) -----
local function carryGrabby(item)
    if not grabbyReady() then
        return false, "Grabby не записан: возьмите и поставьте предмет им вручную 1 раз"
    end
    local hrp, hum = getChar()
    if not hrp then return false, "нет персонажа" end
    local folder = getFolder()
    if not folder then return false, "нет LooseItems" end

    local before = {}
    for _, v in ipairs(folder:GetChildren()) do
        if v:GetAttribute("ActivelyDragging") == true then before[v] = true end
    end

    equipTool(grabberUuid()) -- достаём заранее, чтобы после телепорта сразу брать
    if stopFlag then return false, "остановлено" end
    if not item.Parent then return false, "предмет исчез" end

    approach(hrp, hum, item:GetPivot().Position)
    if stopFlag then return false, "остановлено" end

    local pos
    local function field()
        local out = {}
        for _, v in ipairs(folder:GetChildren()) do
            if v:GetAttribute("ActivelyDragging") == true and not before[v] then
                local p = rootPart(v)
                if p and (p.Position - pos).Magnitude <= CFG.FieldRadius then
                    out[#out + 1] = v
                end
            end
        end
        return out
    end

    -- схватить полем и дождаться пометки предметов
    local function grabOnce()
        local camPos = workspace.CurrentCamera.CFrame.Position
        pos = surfacePoint(item, camPos, item:GetPivot().Position)
        toolAct("grab", { Position = pos, CamCF = camPos })
        toolAct("stop_grab", {})
        local t0, found = os.clock(), {}
        repeat
            task.wait(0.03)
            found = field()
        until #found > 0 or os.clock() - t0 > CFG.GrabTimeout
        if #found > 0 then
            task.wait(0.15)
            found = field() -- добираем остальные предметы поля
        end
        return found
    end

    local items = grabOnce()

    -- предзахват: схватить, уронить на месте и только потом брать для переноса
    if #items > 0 and CFG.PreGrab then
        task.wait(CFG.PreGrabHold)
        if not item.Parent then item = items[1] end -- бесхозный мог превратиться в копию
        toolAct("drop", { CF = CFrame.new(pos) })
        toolAct("stop_drop", {})
        local t1 = os.clock()
        repeat task.wait(0.05) until #field() == 0 or os.clock() - t1 > 1.5
        task.wait(CFG.PreGrabWait)
        if not item.Parent then return false, "предмет исчез после предзахвата" end
        items = grabOnce()
    end

    if #items == 0 then
        warnUser("Grabby не пометил предметы: проверьте дистанцию захвата и что инструмент в руке", "grabfail")
        return false, "захват не принят (Grabby)"
    end

    -- опорный предмет (тот, на который нажали) встаёт ровно в точку
    local ref = item.Parent and item:GetPivot().Position or items[1]:GetPivot().Position
    local entries = buildEntries(items, ref)
    if #entries == 0 then return false, "у предмета нет детали" end
    local moved = {}
    for _, e in ipairs(entries) do moved[#moved + 1] = e.item end
    startMagnets(entries)

    local released = false
    local function release()
        if released then return end
        released = true
        toolAct("drop", { CF = CFrame.new(dropPoint or pos) })
        toolAct("stop_drop", {})
        task.wait(CFG.DropWait)
        destroyMagnets(entries)
        if CFG.ZeroVelocity then stopEntriesVelocity(entries) end
        cleanupFn = nil
    end
    cleanupFn = release

    local ok, msg = deliver(hrp, hum, entries, function()
        for _, e in ipairs(entries) do
            if e.item:GetAttribute("ActivelyDragging") == true then return true end
        end
        return false
    end)

    release()

    if ok and CFG.Mode == "Teleport" and rolledBack(hrp) then
        ok, msg = false, "античит вернул назад"
    elseif ok then
        task.wait(0.4)
        local n = 0
        for _, e in ipairs(entries) do
            local ok2, p = pcall(function() return e.item:GetPivot().Position end)
            if ok2 and (p - (e.target or dropPoint)).Magnitude <= 8 then n += 1 end
        end
        msg = ("доставлено %d из %d"):format(n, #entries)
        ok = n > 0
    end
    return ok, msg, moved
end

local function carryFn()
    return CFG.Method == "Grabby" and carryGrabby or carryHand
end

local function ensurePoint()
    if dropPoint then return true end
    local feet = feetPosition()
    if not feet then setStatus("Нет персонажа") return false end
    setPoint(feet)
    warnUser("Точка не была задана: взята ваша позиция. Двигайте точку кнопками на вкладке Предметы.", "autopoint")
    return true
end

local function runItems()
    local delivered, trips, skipped = 0, 0, {}
    local lastMsg = "Готово"

    while not stopFlag and trips < CFG.MaxItems do
        local target
        for _, e in ipairs(findItems(dropPoint)) do
            if not skipped[e.item] then target = e.item break end
        end
        if not target then lastMsg = "Предметов не осталось" break end

        trips += 1
        setStatus(("Поездка %d/%d (%s)..."):format(trips, CFG.MaxItems, CFG.Method))

        local pc, ok, msg, moved = pcall(carryFn(), target)
        if not pc then
            ok, msg = false, tostring(ok)
            if cleanupFn then pcall(cleanupFn) end
        end

        skipped[target] = true
        if moved then
            for _, m in ipairs(moved) do skipped[m] = true end
        end

        if ok then
            delivered += moved and #moved or 1
            lastMsg = tostring(msg)
        else
            lastMsg = "Ошибка: " .. tostring(msg)
            setStatus(lastMsg)
            if msg == "античит вернул назад" and CFG.Mode == "Teleport" and CFG.AutoWalkFallback then
                CFG.Mode = "Walk"
                lastMsg = "Античит вернул назад, переключил на Walk"
            end
        end

        if not CFG.LoopAll then break end
        task.wait(CFG.Pause)
    end

    setStatus(("%s. Перенесено предметов: %d"):format(lastMsg, delivered))
end

-- перенос одного выбранного нажатием предмета (Grabby: вместе с полем)
local function runTap(item)
    if not (item and item.Parent) then setStatus("Предмет пропал") return end
    setStatus("Несу выбранный предмет: " .. item.Name)
    local pc, ok, msg, moved = pcall(carryFn(), item)
    if not pc then
        ok, msg = false, tostring(ok)
        if cleanupFn then pcall(cleanupFn) end
    end
    if ok then
        setStatus(("Готово: %s (предметов: %d)"):format(tostring(msg), moved and #moved or 1))
    else
        setStatus("Ошибка: " .. tostring(msg))
        if msg == "античит вернул назад" and CFG.Mode == "Teleport" and CFG.AutoWalkFallback then
            CFG.Mode = "Walk"
            setStatus("Античит вернул назад, переключил на Walk")
        end
    end
end

local updateStart -- задаётся в блоке GUI

local function runJob(kind, arg)
    if running then return end
    if not getChar() then setStatus("Нет персонажа") return end
    if not ensurePoint() then return end
    running, stopFlag = true, false
    updateStart()

    local ok, err = pcall(function()
        if kind == "tap" then runTap(arg) else runItems() end
    end)
    if not ok then
        setStatus("Ошибка: " .. tostring(err))
        if cleanupFn then pcall(cleanupFn) end
    end
    pcall(unequipTool)
    running = false
    updateStart()
end

-- ===================== РУЧНОЙ ЗАХВАТ: игрок хватает сам, скрипт замечает и переносит =====================
-- Предметы, которые держит игрок: рука ставит на предмет PlayerDragging = ваше имя; Grabby ставит
-- ActivelyDragging (без PlayerDragging). Свои предметы Grabby узнаём по захвату, который видел хук,
-- а без хука (или по желанию) по близости к персонажу.
local function heldBySelf()
    local out = {}
    local folder = getFolder()
    if not folder then return out end
    local tg = manual.lastTool
    local hrp = getChar()
    for _, v in ipairs(folder:GetChildren()) do
        local pd = v:GetAttribute("PlayerDragging")
        if pd == lp.Name then
            out[#out + 1] = v
        elseif pd == nil and v:GetAttribute("ActivelyDragging") == true then
            local part = rootPart(v)
            if part then
                local mine = false
                if tg and os.clock() - tg.t < 8 then
                    mine = (part.Position - tg.pos).Magnitude <= (CFG.FieldRadius + 6)
                elseif CFG.ProximityFallback and hrp then
                    mine = (part.Position - hrp.Position).Magnitude <= CFG.FieldRadius * 2.5
                end
                if mine then out[#out + 1] = v end
            end
        end
    end
    return out
end

local function nearestToPoint(items, pos)
    local best, bd
    for _, it in ipairs(items) do
        local ok, p = pcall(function() return it:GetPivot().Position end)
        if ok then
            local d = (p - pos).Magnitude
            if not bd or d < bd then best, bd = it, d end
        end
    end
    return best
end

-- Перенос того, что игрок уже держит: забираем предметы под свои "магниты", телепортируемся к точке,
-- ставим предметы, отпускаем теми же действиями, что и игра, и (по желанию) возвращаемся назад.
local function deliverHeld(items)
    if manual.busy or running then return end
    if not dropPoint then
        warnUser("Точка выгрузки не задана: задайте её на вкладке Предметы", "nopoint_manual")
        return
    end
    local hrp, hum = getChar()
    if not hrp then return end
    manual.busy = true
    local origin = hrp.CFrame
    local disabled, entries = {}, nil
    local isHand = false
    for _, it in ipairs(items) do
        if it:GetAttribute("PlayerDragging") == lp.Name then isHand = true end
    end
    setStatus(("Замечен захват: предметов %d, переношу в точку..."):format(#items))

    local ok, err = pcall(function()
        if CFG.TakeoverGameAlign then
            for _, it in ipairs(items) do
                for _, d in ipairs(it:GetDescendants()) do
                    if (d:IsA("AlignPosition") or d:IsA("AlignOrientation")) and d.Enabled then
                        d.Enabled = false
                        disabled[#disabled + 1] = d
                    end
                end
            end
        end

        local tg = manual.lastTool
        local refItem = (tg and not isHand) and nearestToPoint(items, tg.pos) or items[1]
        entries = buildEntries(items, refItem:GetPivot().Position)
        if #entries == 0 then error("у предметов нет деталей") end
        startMagnets(entries)

        local function held()
            for _, e in ipairs(entries) do
                if e.item.Parent and (e.item:GetAttribute("PlayerDragging") == lp.Name
                    or e.item:GetAttribute("ActivelyDragging") == true) then
                    return true
                end
            end
            return false
        end

        local okd, msg = deliver(hrp, hum, entries, held)
        if not okd then warnUser(("Перенос: %s"):format(tostring(msg))) end

        -- отпускаем теми же действиями, что и игра
        if isHand then
            handFire("Confirm", {})
            handFire("Release", {})
        elseif GG.drop and GG.stop then
            toolAct("drop", { CF = CFrame.new(dropPoint) })
            toolAct("stop_drop", {})
        else
            warnUser("Действия Grabby для отпускания не записаны: отпустите предмет сами (один раз вручную возьмите и поставьте предмет, чтобы записать)", "norelease")
        end
        task.wait(CFG.DropWait)
        destroyMagnets(entries)
        if CFG.ZeroVelocity then stopEntriesVelocity(entries) end

        local t0 = os.clock()
        while os.clock() - t0 < 1.5 and held() do task.wait(0.05) end

        if CFG.ReturnAfter and CFG.Mode == "Teleport" and hrp.Parent then
            pcall(function()
                hrp.CFrame = origin
                hrp.AssemblyLinearVelocity = Vector3.zero
            end)
        end
    end)

    if not ok then
        if entries then pcall(destroyMagnets, entries) end
        for _, d in ipairs(disabled) do pcall(function() d.Enabled = true end) end
        setStatus("Ошибка: " .. tostring(err))
    else
        setStatus(("Перенос завершён: предметов %d"):format(#items))
    end
    manual.lastDone = os.clock()
    manual.busy = false
end

-- один шаг наблюдения: заметили захват, подождали, пока наберётся поле, и переносим (или сообщаем)
local function manualTick()
    if manual.busy or running or os.clock() - manual.lastDone < 1 then return end
    local held = heldBySelf()
    if #held == 0 then
        manual.sig, manual.notified = nil, nil
        return
    end
    if manual.sig ~= #held then
        manual.sig = #held
        manual.stableSince = os.clock()
        return
    end
    if os.clock() - manual.stableSince < (tonumber(CFG.ManualStable) or 0.3) then return end
    if CFG.ManualAuto then
        task.spawn(deliverHeld, held)
    elseif manual.notified ~= #held then
        manual.notified = #held
        setStatus(("Замечен захват: предметов %d. Нажмите «Перенести удерживаемое»"):format(#held))
    end
end

-- ===================== МИР: ЯРКОСТЬ =====================
local light = { saved = nil, effects = {}, conn = nil, charLight = nil, tick = 0 }

local function saveLighting()
    if light.saved then return end
    light.saved = {
        Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
        FogStart = Lighting.FogStart, GlobalShading = Lighting.GlobalShading, Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient, ExposureCompensation = Lighting.ExposureCompensation,
    }
end

local function applyLighting()
    local a = math.clamp(tonumber(CFG.AmbientLevel) or 170, 0, 255) -- границы нужны только для корректного цвета
    local col = Color3.fromRGB(a, a, a)
    local br = tonumber(CFG.Brightness) or 3
    if Lighting.Brightness ~= br then Lighting.Brightness = br end
    if CFG.LockClock then
        local ct = tonumber(CFG.ClockTime) or 14
        if Lighting.ClockTime ~= ct then Lighting.ClockTime = ct end
    end
    if CFG.RemoveFog and Lighting.FogEnd < 1e6 then
        Lighting.FogEnd = 1e6
        Lighting.FogStart = 0
    end
    if Lighting.GlobalShading then Lighting.GlobalShading = false end
    if Lighting.Ambient ~= col then Lighting.Ambient = col end
    if Lighting.OutdoorAmbient ~= col then Lighting.OutdoorAmbient = col end
    local ex = tonumber(CFG.Exposure) or 0
    if Lighting.ExposureCompensation ~= ex then Lighting.ExposureCompensation = ex end

    -- эффекты проверяем реже, это не нужно делать каждый кадр
    if CFG.RemoveEffects and os.clock() - light.tick > 0.5 then
        light.tick = os.clock()
        for _, c in ipairs(Lighting:GetChildren()) do
            if c:IsA("Atmosphere") then
                if not light.effects[c] then light.effects[c] = { Density = c.Density, Haze = c.Haze } end
                c.Density = 0
                c.Haze = 0
            elseif c:IsA("BlurEffect") or c:IsA("DepthOfFieldEffect") or c:IsA("SunRaysEffect") then
                if not light.effects[c] then light.effects[c] = { Enabled = c.Enabled } end
                c.Enabled = false
            end
        end
    end
end

local function restoreLighting()
    if light.conn then light.conn:Disconnect() light.conn = nil end
    local s = light.saved
    if s then
        pcall(function()
            for k, v in pairs(s) do Lighting[k] = v end
        end)
    end
    for inst, st in pairs(light.effects) do
        pcall(function()
            for k, v in pairs(st) do inst[k] = v end
        end)
    end
    light.effects = {}
    light.saved = nil
end

local function refreshLighting()
    if CFG.FullbrightOn then
        saveLighting()
        if not light.conn then
            light.conn = RunService.Heartbeat:Connect(applyLighting)
        end
    else
        restoreLighting()
    end
end

local function refreshCharLight()
    local hrp = getChar()
    if CFG.CharLight and hrp then
        if not (light.charLight and light.charLight.Parent == hrp) then
            if light.charLight then light.charLight:Destroy() end
            local pl = Instance.new("PointLight")
            pl.Name = "CarrierLight"
            pl.Shadows = false
            pl.Parent = hrp
            light.charLight = pl
        end
        light.charLight.Brightness = tonumber(CFG.CharLightBrightness) or 2
        light.charLight.Range = tonumber(CFG.CharLightRange) or 60
        light.charLight.Enabled = true
    elseif light.charLight then
        light.charLight:Destroy()
        light.charLight = nil
    end
end

-- ===================== ТЕЛЕПОРТ =====================
-- По умолчанию точно в заданную точку (+ подъём). Любые сомнения: предупреждение, телепорт не отменяется.
local function teleportToPosition(name, x, y, z, raw)
    local hrp = getChar()
    if not hrp then setStatus("Телепорт отменён: персонаж не найден") return end
    local lift = tonumber(CFG.TpLift) or 0
    local final = Vector3.new(x, y + lift, z)
    local pending = {}

    if CFG.TpGroundSnap and not raw then
        local up, down = tonumber(CFG.TpSnapUp) or 40, tonumber(CFG.TpSnapDown) or 200
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character }
        local res = workspace:Raycast(Vector3.new(x, y + up, z), Vector3.new(0, -(up + down), 0), rp)
        if res then
            if math.abs(res.Position.Y - y) <= (tonumber(CFG.TpSnapTol) or 25) then
                final = Vector3.new(x, res.Position.Y + 3 + lift, z)
            else
                pending[#pending + 1] = ("Земля под точкой '%s' на высоте %.0f, а задано %.0f: телепорт по заданным координатам")
                    :format(name, res.Position.Y, y)
            end
        else
            pending[#pending + 1] = ("Земля под точкой '%s' не найдена: телепорт по заданным координатам"):format(name)
        end
    end

    pcall(function()
        hrp.CFrame = CFrame.new(final)
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)
    setStatus(("Телепорт: %s [%.1f, %.1f, %.1f]"):format(name, final.X, final.Y, final.Z))

    if CFG.TpWarnVoid then
        local rp2 = RaycastParams.new()
        rp2.FilterType = Enum.RaycastFilterType.Exclude
        rp2.FilterDescendantsInstances = { lp.Character }
        if not workspace:Raycast(final, Vector3.new(0, -300, 0), rp2) then
            pending[#pending + 1] = ("Под точкой '%s' нет поверхности: возможно падение в пустоту"):format(name)
        end
    end
    for _, m in ipairs(pending) do warnUser(m) end
end

local function teleportToPlayer(plr)
    local ch = plr.Character
    local theirs = ch and ch:FindFirstChild("HumanoidRootPart")
    local hrp = getChar()
    if not hrp then setStatus("Нет персонажа") return end
    if not theirs then
        warnUser(("Игрок %s сейчас не загружен рядом (его позиция недоступна): подождите или подойдите ближе"):format(plr.Name))
        return
    end
    local back = tonumber(CFG.PlayerTpBack) or 4
    local pos = theirs.Position - theirs.CFrame.LookVector * back + Vector3.new(0, tonumber(CFG.TpLift) or 2, 0)
    pcall(function()
        hrp.CFrame = CFrame.lookAt(pos, theirs.Position)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
    setStatus(("Телепорт к игроку: %s"):format(plr.Name))
end

-- Базы игроков: участки Workspace.World.Property.<номер>. Владельца определяем по признакам внутри
-- участка (атрибуты и значения с "owner" в имени); если признак не найден, владелец неизвестен.
local function scanOwnerIn(inst, depth)
    for k, v in pairs(inst:GetAttributes()) do
        local kl = k:lower()
        if kl:find("owner") or kl:find("userid") then return tostring(v) end
    end
    for _, c in ipairs(inst:GetChildren()) do
        if c:IsA("ValueBase") and c.Name:lower():find("owner") then return tostring(c.Value) end
        if depth > 0 then
            local r = scanOwnerIn(c, depth - 1)
            if r then return r end
        end
    end
end

local function ownerLabel(raw)
    if not raw or raw == "" or raw == "nil" then return nil end
    for _, p in ipairs(Players:GetPlayers()) do
        if tostring(p.UserId) == raw or p.Name == raw or p.DisplayName == raw then return p.Name end
    end
    return raw
end

local function propertyList()
    local out = {}
    local world = workspace:FindFirstChild("World")
    local prop = world and world:FindFirstChild("Property")
    if not prop then return out end
    for _, m in ipairs(prop:GetChildren()) do
        if m:IsA("Model") then
            local region = m.PrimaryPart or m:FindFirstChild("MainRegion") or rootPart(m)
            if region then
                out[#out + 1] = { model = m, name = m.Name, region = region, owner = ownerLabel(scanOwnerIn(m, 2)) }
            end
        end
    end
    table.sort(out, function(a, b)
        return (tonumber(a.name) or 1e9) < (tonumber(b.name) or 1e9)
    end)
    return out
end

local function teleportToBase(b)
    local hrp = getChar()
    if not hrp then setStatus("Нет персонажа") return end
    local r = b.region
    local pos = r.Position + Vector3.new(0, r.Size.Y / 2 + (tonumber(CFG.BaseTpUp) or 6), 0)
    pcall(function()
        hrp.CFrame = CFrame.new(pos)
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
    setStatus(("Телепорт к базе %s [%.1f, %.1f, %.1f]"):format(b.name, pos.X, pos.Y, pos.Z))
end

local function dumpProperties()
    print("[carrier] === диагностика баз (участков) ===")
    for _, b in ipairs(propertyList()) do
        local a = {}
        for k, v in pairs(b.model:GetAttributes()) do a[#a + 1] = k .. "=" .. tostring(v) end
        local c = {}
        for _, ch in ipairs(b.model:GetChildren()) do
            local extra = ch:IsA("ValueBase") and ("=" .. tostring(ch.Value)) or ""
            c[#c + 1] = ch.Name .. "(" .. ch.ClassName .. ")" .. extra
        end
        print(("[carrier] база %s | владелец: %s | атрибуты: %s | дети: %s"):format(
            b.name, tostring(b.owner), table.concat(a, ", "), table.concat(c, ", ")))
    end
    setStatus("Диагностика баз выведена в консоль")
end

-- ===================== SHINY: ПОИСК И ПОДСВЕТКА =====================
-- Признаки shiny: слово "shiny" в имени и атрибутах цели или вложенных объектов (так находил BaRu) и
-- эффект ауры Shiny-мутации (текстура из ReplicatedStorage.Resources.Mutations.Variants.Shiny).
-- Если у вашей цели признак другой, кнопка диагностики выведет всё, что у неё есть.
local SHINY_TEXTURE = "11932690139"
local shiny = { results = {}, scanning = false, known = {} }
local shinyFolder
local shinyChanged = function() end -- заменяется в блоке GUI

local function squash(str)
    return (tostring(str):lower():gsub("[%s_%-]", ""))
end

local function shinyReason(node)
    local txt = node.Name
    for k, v in pairs(node:GetAttributes()) do txt = txt .. " " .. tostring(k) .. " " .. tostring(v) end
    if squash(txt):find("shiny", 1, true) then return "имя/атрибуты цели" end
    for _, d in ipairs(node:GetDescendants()) do
        if squash(d.Name):find("shiny", 1, true) then return "вложенный объект " .. d.Name end
        if d:IsA("ParticleEmitter") and tostring(d.Texture):find(SHINY_TEXTURE, 1, true) then
            return "аура Shiny (" .. d.Name .. ")"
        end
        for k, v in pairs(d:GetAttributes()) do
            if squash(tostring(k) .. tostring(v)):find("shiny", 1, true) then
                return "атрибут у " .. d.Name
            end
        end
    end
    return nil
end

local function nodePosition(node)
    local ok, p = pcall(function() return node:GetPivot().Position end)
    if ok then return p end
end

local function nodeLabel(node)
    return tostring(node:GetAttribute("TreeName") or node:GetAttribute("OreName")
        or node:GetAttribute("RockName") or node.Name)
end

local function clearShinyMarks()
    if shinyFolder and shinyFolder.Parent then shinyFolder:ClearAllChildren() end
end

local function applyShinyMarks(list)
    if not (shinyFolder and shinyFolder.Parent) then
        shinyFolder = Instance.new("Folder")
        shinyFolder.Name = "CarrierShinyMarks"
        shinyFolder.Parent = workspace
    end
    shinyFolder:ClearAllChildren()
    local maxHl = tonumber(CFG.ShinyMaxHighlights) or 25
    for i, r in ipairs(list) do
        if i <= maxHl then
            local hl = Instance.new("Highlight")
            hl.Adornee = r.node
            hl.FillColor = Color3.fromRGB(255, 215, 0)
            hl.FillTransparency = 0.45
            hl.OutlineColor = Color3.new(1, 1, 1)
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = shinyFolder
        end
        if CFG.ShinyBillboards then
            local part = rootPart(r.node)
            if part then
                local bb = Instance.new("BillboardGui")
                bb.Adornee = part
                bb.AlwaysOnTop = true
                bb.Size = UDim2.fromOffset(170, 34)
                bb.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
                local tl = Instance.new("TextLabel")
                tl.Size = UDim2.new(1, 0, 1, 0)
                tl.BackgroundTransparency = 1
                tl.TextColor3 = Color3.fromRGB(255, 225, 90)
                tl.TextStrokeTransparency = 0.3
                tl.Font = Enum.Font.GothamBold
                tl.TextSize = 12
                tl.Text = L(r.label) .. "\n" .. L(("%d студов"):format(math.floor(r.dist)))
                tl.Parent = bb
                bb.Parent = shinyFolder
            end
        end
    end
    if #list > maxHl then
        warnUser(("Найдено %d целей, подсвечено только %d (ограничение Roblox на число Highlight): остальные отмечены подписями")
            :format(#list, maxHl), "hlmax")
    end
end

-- проверка shiny в радиусе вокруг игрока (запускать в отдельном потоке: есть паузы)
local function scanShiny(silent)
    if shiny.scanning then return end
    local hrp = getChar()
    if not hrp then setStatus("Нет персонажа") return end
    local kinds = {}
    if CFG.ShinyTrees then
        kinds[#kinds + 1] = { kind = "tree", folder = "TreeRegions", attr = "Choppable", name = "TreeName", label = "Shiny дерево" }
    end
    if CFG.ShinyOres then
        kinds[#kinds + 1] = { kind = "rock", folder = "RockRegions", attr = "Mineable", name = "OreName", label = "Shiny руда" }
    end
    if #kinds == 0 then warnUser("Включите деревья или руды для поиска") return end

    shiny.scanning = true
    local radius = tonumber(CFG.ShinyRadius) or 300
    local world = workspace:FindFirstChild("World")
    local found, checked, farthest, steps = {}, 0, 0, 0

    for _, k in ipairs(kinds) do
        local root = world and world:FindFirstChild(k.folder)
        if root then
            for _, d in ipairs(root:GetDescendants()) do
                steps += 1
                if steps % 1500 == 0 then task.wait() end
                if d:IsA("Model") and (d:GetAttribute(k.attr) == true or d:GetAttribute(k.name) ~= nil) then
                    local pos = nodePosition(d)
                    if pos then
                        local dist = (pos - hrp.Position).Magnitude
                        if dist > farthest then farthest = dist end
                        if dist <= radius then
                            checked += 1
                            if checked % 30 == 0 then task.wait() end
                            local why = shinyReason(d)
                            if why then
                                found[#found + 1] = { node = d, kind = k.kind, label = k.label, dist = dist, why = why }
                            end
                        end
                    end
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.dist < b.dist end)
    shiny.results = found
    applyShinyMarks(found)
    shiny.scanning = false

    local nt, no, fresh = 0, 0, 0
    for _, r in ipairs(found) do
        if r.kind == "tree" then nt += 1 else no += 1 end
        if not shiny.known[r.node] then
            shiny.known[r.node] = true
            fresh += 1
        end
    end
    if #found == 0 then
        if not silent then
            setStatus(("Shiny не найдено: проверено целей %d в радиусе %d"):format(checked, math.floor(radius)))
        end
    else
        setStatus(("Найдено shiny: деревьев %d, руд %d (радиус %d, проверено %d)")
            :format(nt, no, math.floor(radius), checked))
        if CFG.ShinyNotify and fresh > 0 then
            pcall(function()
                StarterGui:SetCore("SendNotification", {
                    Title = "Shiny", Text = L(("Найдено новых shiny: %d"):format(fresh)), Duration = 6,
                })
            end)
        end
    end
    if not silent and farthest > 0 and radius > farthest + 5 then
        warnUser(("Мир подгружается только рядом: цели дальше ~%d студов сейчас не существуют, а радиус %d больше")
            :format(math.floor(farthest), math.floor(radius)), "stream")
    end
    shinyChanged()
end

local function teleportNearNode(node)
    local hrp = getChar()
    if not hrp then setStatus("Нет персонажа") return end
    if not node.Parent then warnUser("Цель уже не существует") return end
    local pivot = node:GetPivot().Position
    local flat = Vector3.new(hrp.Position.X - pivot.X, 0, hrp.Position.Z - pivot.Z)
    flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(1, 0, 0)
    local ext = node:GetExtentsSize()
    local far = pivot + flat * (math.max(ext.X, ext.Z) / 2 + 12)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Include
    rp.FilterDescendantsInstances = { node }
    local res = workspace:Raycast(far, pivot - far, rp)
    local surface = res and res.Position or pivot
    local baseY = lowestY(node) or pivot.Y
    local pos = Vector3.new(surface.X, baseY + 3, surface.Z) + flat * 5
    pcall(function()
        hrp.CFrame = lookAtSafe(pos, Vector3.new(pivot.X, pos.Y, pivot.Z))
        hrp.AssemblyLinearVelocity = Vector3.zero
    end)
    setStatus(("Телепорт к цели: %s"):format(nodeLabel(node)))
end

-- диагностика: что есть у ближайшего дерева/руды (если shiny не находится, пришлите вывод из консоли)
local function shinyDiagnose()
    local hrp = getChar()
    if not hrp then setStatus("Нет персонажа") return end
    local world = workspace:FindFirstChild("World")
    local best, bd, bk
    for _, spec in ipairs({ { "TreeRegions", "Choppable" }, { "RockRegions", "Mineable" } }) do
        local root = world and world:FindFirstChild(spec[1])
        if root then
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("Model") and d:GetAttribute(spec[2]) == true then
                    local pos = nodePosition(d)
                    if pos then
                        local dist = (pos - hrp.Position).Magnitude
                        if not bd or dist < bd then best, bd, bk = d, dist, spec[1] end
                    end
                end
            end
        end
    end
    if not best then warnUser("Рядом не найдено ни деревьев, ни руд") return end
    print("[carrier] === диагностика ближайшей цели ===")
    print(("[carrier] %s | %s | %.0f студов"):format(best:GetFullName(), bk, bd))
    local a = {}
    for k, v in pairs(best:GetAttributes()) do a[#a + 1] = k .. "=" .. tostring(v) end
    print("[carrier] атрибуты:", table.concat(a, ", "))
    local n = 0
    for _, d in ipairs(best:GetDescendants()) do
        local da = {}
        for k, v in pairs(d:GetAttributes()) do da[#da + 1] = k .. "=" .. tostring(v) end
        local interesting = d:IsA("ParticleEmitter") or d:IsA("Highlight") or d:IsA("Light") or #da > 0
        if interesting and n < 40 then
            n += 1
            local extra = d:IsA("ParticleEmitter") and (" texture=" .. tostring(d.Texture)) or ""
            print(("[carrier]   %s (%s)%s %s"):format(d.Name, d.ClassName, extra, table.concat(da, ", ")))
        end
    end
    print("[carrier] признак shiny:", tostring(shinyReason(best)))
    setStatus("Диагностика цели выведена в консоль")
end

-- ===================== СОХРАНЁННЫЕ ТОЧКИ ВЫГРУЗКИ =====================
local DROP_POINTS_FILE = "CarrierDropPoints.json"
local canFile = (writefile ~= nil) and (readfile ~= nil)
local savedDropPoints = env.CarrierDropPoints or {}
local rebuildSavedPoints = function() end

local function normalizeDropPoints(raw)
    local out = {}
    if type(raw) ~= "table" then return out end
    for _, pt in ipairs(raw) do
        if type(pt) == "table" and type(pt.name) == "string" then
            local x, y, z = tonumber(pt.x), tonumber(pt.y), tonumber(pt.z)
            if x and y and z then
                out[#out + 1] = { name = pt.name, x = x, y = y, z = z }
            end
        end
    end
    return out
end

local function loadDropPointsFromDisk()
    if canFile then
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(DROP_POINTS_FILE)) end)
        if ok and type(data) == "table" then
            savedDropPoints = normalizeDropPoints(data)
        end
    else
        savedDropPoints = normalizeDropPoints(savedDropPoints)
    end
    env.CarrierDropPoints = savedDropPoints
end

local function saveDropPointsToDisk()
    env.CarrierDropPoints = savedDropPoints
    if canFile then
        pcall(function() writefile(DROP_POINTS_FILE, HttpService:JSONEncode(savedDropPoints)) end)
    end
end

local function addOrUpdateDropPoint(rawName, vec)
    local name = tostring(rawName or ""):match("^%s*(.-)%s*$")
    if name == "" then
        local idx = #savedDropPoints + 1
        while true do
            local candidate = L(("Точка %d"):format(idx))
            local exists = false
            for _, pt in ipairs(savedDropPoints) do
                if pt.name:lower() == candidate:lower() then exists = true break end
            end
            if not exists then name = candidate break end
            idx += 1
        end
    end

    local updated = false
    for _, pt in ipairs(savedDropPoints) do
        if pt.name:lower() == name:lower() then
            pt.name = name
            pt.x, pt.y, pt.z = vec.X, vec.Y, vec.Z
            updated = true
            break
        end
    end
    if not updated then
        savedDropPoints[#savedDropPoints + 1] = { name = name, x = vec.X, y = vec.Y, z = vec.Z }
    end
    saveDropPointsToDisk()
    rebuildSavedPoints()
    return name
end

local function removeDropPoint(index)
    if savedDropPoints[index] then
        table.remove(savedDropPoints, index)
        saveDropPointsToDisk()
        rebuildSavedPoints()
    end
end

-- ===================== ПРОФИЛИ =====================
local PROFILE_FILE = "CarrierProfiles.json"
local profiles = env.CarrierProfiles or {}

local function loadProfilesFromDisk()
    if canFile then
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(PROFILE_FILE)) end)
        if ok and type(data) == "table" then profiles = data end
    end
    env.CarrierProfiles = profiles
end

local function saveProfilesToDisk()
    env.CarrierProfiles = profiles
    if canFile then
        pcall(function() writefile(PROFILE_FILE, HttpService:JSONEncode(profiles)) end)
    end
end

local function snapshot()
    local data = {}
    for _, s in ipairs(S) do data[s.key] = CFG[s.key] end
    if dropPoint then data._point = { dropPoint.X, dropPoint.Y, dropPoint.Z } end
    if #savedDropPoints > 0 then
        local pts = {}
        for i, pt in ipairs(savedDropPoints) do
            pts[i] = { name = pt.name, x = pt.x, y = pt.y, z = pt.z }
        end
        data._dropPoints = pts
    end
    return data
end

local function applySnapshot(data)
    for _, s in ipairs(S) do
        local v = data[s.key]
        if v ~= nil and type(v) == type(s.default) then CFG[s.key] = v end
    end
    if type(data._point) == "table" and #data._point == 3 then
        dropPoint = Vector3.new(data._point[1], data._point[2], data._point[3])
    end
    if type(data._dropPoints) == "table" then
        savedDropPoints = normalizeDropPoints(data._dropPoints)
        saveDropPointsToDisk()
        rebuildSavedPoints()
    end
    rebuildWatch()
end

-- ===================== GUI =====================
local function mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local guiParent
pcall(function() guiParent = gethui() end)
if not guiParent then
    pcall(function() guiParent = game:GetService("CoreGui") end)
end
guiParent = guiParent or lp:WaitForChild("PlayerGui")
for _, n in ipairs({ "FlowerCarrierGui", "FlowerCarrierToggle" }) do
    local o = guiParent:FindFirstChild(n)
    if o then o:Destroy() end
end
for _, n in ipairs({ "CarrierPointMarker", "CarrierPointPole" }) do
    local o = workspace:FindFirstChild(n)
    if o then o:Destroy() end
end

local W, H = math.max(160, tonumber(CFG.WinW) or 310), math.max(120, tonumber(CFG.WinH) or 292)
local gui = mk("ScreenGui", { Name = "FlowerCarrierGui", ResetOnSpawn = false }, guiParent)
local toggleGui = mk("ScreenGui", { Name = "FlowerCarrierToggle", ResetOnSpawn = false }, guiParent)

local frame = mk("Frame", {
    Size = UDim2.fromOffset(W, H),
    Position = UDim2.new(0, 10, 0, 56),
    BackgroundColor3 = Color3.fromRGB(28, 28, 36),
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, gui)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, frame)
local uiScale = mk("UIScale", { Scale = 1 }, frame)

local title = mk("Frame", {
    Size = UDim2.new(1, 0, 0, 28),
    BackgroundColor3 = Color3.fromRGB(45, 45, 60),
    BorderSizePixel = 0,
}, frame)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, title)

local menuBtn = mk("TextButton", {
    Size = UDim2.fromOffset(24, 20),
    Position = UDim2.new(0, 4, 0, 4),
    BackgroundColor3 = Color3.fromRGB(70, 70, 90),
    Text = "☰",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
}, title)
mk("UICorner", { CornerRadius = UDim.new(0, 5) }, menuBtn)

local titleLabel = mk("TextLabel", {
    Position = UDim2.new(0, 32, 0, 0),
    Size = UDim2.new(1, -148, 1, 0),
    BackgroundTransparency = 1,
    Text = "Carrier v12",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, title)

local body = mk("Frame", {
    Position = UDim2.new(0, 0, 0, 28),
    Size = UDim2.new(1, 0, 1, -28),
    BackgroundTransparency = 1,
}, frame)

-- перевод всех подписей окна (RU <-> EN); поля ввода не трогаем
local function localizeAll()
    local en = CFG.Lang == "EN"
    for _, root in ipairs({ gui, toggleGui }) do
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:GetAttribute("no_tr") then
                local txt = d.Text
                if en then
                    if hasCyr(txt) then
                        d:SetAttribute("ru", txt)
                        d.Text = L(txt)
                    end
                else
                    local ru = d:GetAttribute("ru")
                    if ru ~= nil then
                        if not hasCyr(txt) then d.Text = ru end
                        d:SetAttribute("ru", nil)
                    end
                end
            end
        end
    end
end

-- перетаскивание
local function makeDraggable(handle, target)
    local state = { moved = false }
    local dragging, dragStart, startPos
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, i.Position, target.Position
            state.moved = false
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            if d.Magnitude > 8 then state.moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    return state
end
makeDraggable(title, frame)

-- кнопка показа/скрытия окна
local toggleBtn = mk("TextButton", {
    Size = UDim2.fromOffset(46, 30),
    Position = UDim2.new(1, -56, 0.5, -15),
    BackgroundColor3 = Color3.fromRGB(45, 45, 60),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    Text = "Меню",
}, toggleGui)
mk("UICorner", { CornerRadius = UDim.new(0, 8) }, toggleBtn)
local toggleState = makeDraggable(toggleBtn, toggleBtn)
toggleBtn.Activated:Connect(function()
    if toggleState.moved then toggleState.moved = false return end
    frame.Visible = not frame.Visible
end)

local minimized = false
local function mkMiniBtn(text, xOffset, cb)
    local b = mk("TextButton", {
        Size = UDim2.fromOffset(24, 20),
        Position = UDim2.new(1, xOffset, 0, 4),
        BackgroundColor3 = Color3.fromRGB(70, 70, 90),
        Text = text, TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold, TextSize = 13,
    }, title)
    mk("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
    b.Activated:Connect(cb)
end
mkMiniBtn("X", -28, function() frame.Visible = false end) -- скрыть (вернуть кнопкой "Меню")
mkMiniBtn("_", -56, function()
    minimized = not minimized
    body.Visible = not minimized
    frame.Size = UDim2.fromOffset(W, minimized and 28 or H)
end)

-- ручка изменения размера в правом нижнем углу окна
do
    local handle = mk("TextButton", {
        Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -26, 1, -26),
        BackgroundColor3 = Color3.fromRGB(70, 70, 110), BackgroundTransparency = 0.25,
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 11, Text = "::", ZIndex = 20,
    }, frame)
    mk("UICorner", { CornerRadius = UDim.new(0, 6) }, handle)
    local dragging, startPos, startW, startH
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, startPos, startW, startH = true, i.Position, W, H
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            local d = (i.Position - startPos) / uiScale.Scale
            W = math.max(160, startW + d.X)
            H = math.max(120, startH + d.Y)
            CFG.WinW, CFG.WinH = math.floor(W), math.floor(H)
            frame.Size = UDim2.fromOffset(W, minimized and 28 or H)
        end
    end)
end

-- ----- вкладки (выдвижная панель в левом углу окна) -----
local TABS = {
    { id = "items", name = "Предметы" },
    { id = "tp", name = "Телепорт" },
    { id = "find", name = "Shiny" },
    { id = "world", name = "Мир" },
    { id = "set", name = "Настройки" },
}
local pages, tabButtons = {}, {}
local activeTabName = "Предметы"

statusLabel = mk("TextLabel", {
    Position = UDim2.new(0, 8, 0, 4), Size = UDim2.new(1, -16, 0, 26),
    BackgroundTransparency = 1, Text = "Готов",
    TextColor3 = Color3.fromRGB(150, 220, 160), Font = Enum.Font.Gotham, TextSize = 11,
    TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, body)

local sideOpen = false
local sideTween = nil
local SIDE_W = 132

local sideBackdrop = mk("TextButton", {
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, 0, 1, 0),
    BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.5,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "",
    ZIndex = 25,
    Visible = false,
}, body)

local sidePanel = mk("Frame", {
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(0, 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(34, 34, 46),
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 30,
    Visible = false,
}, body)

mk("Frame", {
    Position = UDim2.new(1, -1, 0, 0),
    Size = UDim2.new(0, 1, 1, 0),
    BackgroundColor3 = Color3.fromRGB(70, 70, 95),
    BorderSizePixel = 0,
    ZIndex = 31,
}, sidePanel)

local sideList = mk("ScrollingFrame", {
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(1, -1, 1, 0),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 2,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y,
    ZIndex = 31,
}, sidePanel)
mk("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, sideList)
mk("UIPadding", {
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
}, sideList)

local function setSideOpen(open)
    sideOpen = open
    menuBtn.BackgroundColor3 = sideOpen and Color3.fromRGB(80, 80, 130) or Color3.fromRGB(70, 70, 90)
    if sideTween then pcall(function() sideTween:Cancel() end) end
    if sideOpen then
        sideBackdrop.Visible = true
        sidePanel.Visible = true
        sideTween = TweenService:Create(sidePanel, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, SIDE_W, 1, 0),
        })
        sideTween:Play()
    else
        sideBackdrop.Visible = false
        sideTween = TweenService:Create(sidePanel, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 1, 0),
        })
        sideTween.Completed:Connect(function(state)
            if state == Enum.PlaybackState.Completed and not sideOpen then
                sidePanel.Visible = false
            end
        end)
        sideTween:Play()
    end
end

menuBtn.Activated:Connect(function()
    if minimized then
        minimized = false
        body.Visible = true
        frame.Size = UDim2.fromOffset(W, H)
        setSideOpen(true)
    else
        setSideOpen(not sideOpen)
    end
end)
sideBackdrop.Activated:Connect(function() setSideOpen(false) end)

local function updateTitleText()
    titleLabel:SetAttribute("ru", nil)
    titleLabel.Text = "Carrier v12 · " .. activeTabName
end

local function showTab(id)
    for tid, pg in pairs(pages) do pg.Visible = (tid == id) end
    for tid, b in pairs(tabButtons) do
        b.BackgroundColor3 = (tid == id) and Color3.fromRGB(80, 80, 130) or Color3.fromRGB(48, 48, 64)
    end
    for _, t in ipairs(TABS) do
        if t.id == id then
            activeTabName = t.name
            break
        end
    end
    updateTitleText()
    localizeAll()
end

for i, t in ipairs(TABS) do
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundColor3 = Color3.fromRGB(48, 48, 64),
        TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamMedium, TextSize = 12, Text = t.name,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = i,
        ZIndex = 32,
    }, sideList)
    mk("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
    mk("UIPadding", { PaddingLeft = UDim.new(0, 8) }, b)
    b.Activated:Connect(function()
        showTab(t.id)
        setSideOpen(false)
    end)
    tabButtons[t.id] = b

    local pg
    if t.id == "set" then
        pg = mk("Frame", {
            Position = UDim2.new(0, 8, 0, 32), Size = UDim2.new(1, -16, 1, -38),
            BackgroundTransparency = 1, Visible = false,
        }, body)
    else
        pg = mk("ScrollingFrame", {
            Position = UDim2.new(0, 8, 0, 32), Size = UDim2.new(1, -16, 1, -38),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
        }, body)
        mk("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, pg)
        mk("UIPadding", { PaddingRight = UDim.new(0, 8) }, pg)
    end
    pages[t.id] = pg
end

-- ----- строители строк -----
local orders = {}
local function nextOrder(page)
    orders[page] = (orders[page] or 0) + 1
    return orders[page]
end

local refreshers, live = {}, {}
local function refreshAll()
    for _, r in ipairs(refreshers) do r() end
end

local YELLOW = Color3.fromRGB(240, 200, 120)
local GREEN = Color3.fromRGB(40, 110, 60)

local function mkBtn(page, text, cb)
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(55, 55, 72),
        TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 12,
        Text = text, LayoutOrder = nextOrder(page),
    }, page)
    mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
    b.Activated:Connect(function() cb(b) localizeAll() end)
    return b
end

local function mkLabel(page, text, color, h)
    return mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 18), BackgroundTransparency = 1, Text = text,
        TextColor3 = color or Color3.fromRGB(170, 170, 200), Font = Enum.Font.GothamMedium, TextSize = 11,
        TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nextOrder(page),
    }, page)
end

local function mkInput(page, label, get, set, isNumber)
    local row = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = nextOrder(page),
    }, page)
    mk("TextLabel", {
        Size = UDim2.new(0.56, 0, 1, 0), BackgroundTransparency = 1, Text = label,
        TextColor3 = Color3.fromRGB(210, 210, 220), Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    }, row)
    local box = mk("TextBox", {
        Position = UDim2.new(0.58, 0, 0, 0), Size = UDim2.new(0.42, 0, 1, 0),
        BackgroundColor3 = Color3.fromRGB(40, 40, 54), TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false, Text = tostring(get()),
    }, row)
    mk("UICorner", { CornerRadius = UDim.new(0, 5) }, box)
    box.FocusLost:Connect(function()
        if isNumber then
            local v = tonumber(box.Text)
            if v then set(v) else box.Text = tostring(get()) end
        else
            set(box.Text)
        end
    end)
    refreshers[#refreshers + 1] = function() box.Text = tostring(get()) end
    return box
end

local function onChanged(s)
    local k = s.key
    if k == "GuiScale" then
        local gs = tonumber(CFG.GuiScale) or 1
        if gs < 0.5 or gs > 2 then
            warnUser(("Масштаб окна %.2f вне рекомендуемого диапазона 0.5-2: окно может стать нечитаемым"):format(gs), "guiscale")
        end
        uiScale.Scale = math.max(0.1, gs)
        W = math.max(160, tonumber(CFG.WinW) or W)
        H = math.max(120, tonumber(CFG.WinH) or H)
        frame.Size = UDim2.fromOffset(W, minimized and 28 or H)
    elseif k == "ToolEquip" or k == "ToolUnequip" or k == "ToolAct" or k == "HandGrab" or k == "HandRelease" then
        rebuildWatch()
    elseif k == "ShowMarker" or k == "MarkerSize" then
        updateMarker()
    elseif k == "FullbrightOn" then
        refreshLighting()
        refreshAll()
    elseif k == "CharLight" then
        refreshCharLight()
        refreshAll()
    elseif k == "Lang" then
        refreshAll()
        if updateStart then updateStart() end
        updateTitleText()
        localizeAll()
    end
end

local function addSetting(page, s)
    if s.type == "bool" then
        local b
        local function r() b.Text = s.label .. ": " .. (CFG[s.key] and "ДА" or "НЕТ") end
        b = mkBtn(page, "", function()
            CFG[s.key] = not CFG[s.key]
            r()
            onChanged(s)
        end)
        r()
        refreshers[#refreshers + 1] = r
    elseif s.type == "enum" then
        local b
        local function r() b.Text = s.label .. ": " .. tostring(CFG[s.key]) end
        b = mkBtn(page, "", function()
            local idx = 1
            for i, o in ipairs(s.opts) do
                if o == CFG[s.key] then idx = i end
            end
            CFG[s.key] = s.opts[(idx % #s.opts) + 1]
            r()
            onChanged(s)
        end)
        r()
        refreshers[#refreshers + 1] = r
    else
        mkInput(page, s.label, function() return CFG[s.key] end, function(v)
            CFG[s.key] = v
            onChanged(s)
        end, s.type == "num")
    end
end

local function makeBox(page)
    local box = mk("Frame", {
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = nextOrder(page),
    }, page)
    mk("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, box)
    return box
end

local function clearBox(box)
    for _, c in ipairs(box:GetChildren()) do
        if not c:IsA("UIListLayout") then c:Destroy() end
    end
end

local function placeholder(box, text)
    mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Text = text,
        TextColor3 = Color3.fromRGB(170, 170, 200), Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, box)
end

-- строка списка: название | ТП
local function addGoRow(box, order, text, onGo)
    local row = mk("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, LayoutOrder = order }, box)
    mk("TextLabel", {
        Size = UDim2.new(0.68, 0, 1, 0), BackgroundTransparency = 1, Text = text,
        TextColor3 = Color3.fromRGB(210, 210, 220), Font = Enum.Font.Gotham, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    local go = mk("TextButton", {
        Position = UDim2.new(0.70, 0, 0, 0), Size = UDim2.new(0.30, 0, 1, 0),
        BackgroundColor3 = GREEN, TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamBold, TextSize = 11, Text = "ТП",
    }, row)
    mk("UICorner", { CornerRadius = UDim.new(0, 5) }, go)
    go.Activated:Connect(onGo)
end

-- нажатие с повтором при удержании (для кнопок перемещения точки)
local function bindHold(btn, fn)
    local holding = false
    btn.MouseButton1Down:Connect(function()
        holding = true
        fn()
        task.spawn(function()
            local t = os.clock()
            while holding and btn.Parent do
                task.wait(0.05)
                if holding and os.clock() - t > 0.4 then
                    fn()
                    task.wait(0.07)
                end
            end
        end)
    end)
    local function stop() holding = false end
    btn.MouseButton1Up:Connect(stop)
    btn.MouseLeave:Connect(stop)
    btn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            stop()
        end
    end)
end

-- быстрый масштаб окна кнопками + и - в заголовке
local function zoomWindow(delta)
    local gs = (tonumber(CFG.GuiScale) or 1) + delta
    CFG.GuiScale = math.floor(gs * 10 + 0.5) / 10
    onChanged({ key = "GuiScale" })
    refreshAll()
end
mkMiniBtn("+", -84, function() zoomWindow(0.1) end)
mkMiniBtn("-", -112, function() zoomWindow(-0.1) end)

-- ===================== ВКЛАДКА "ПРЕДМЕТЫ" (только действия) =====================
local startBtn, coordLabel
do
    local P = pages.items

    startBtn = mkBtn(P, "Старт", function()
        if running then
            stopFlag = true
            setStatus("Останавливаю...")
        else
            task.spawn(runJob, "items")
        end
    end)
    startBtn.Size = UDim2.new(1, 0, 0, 30)
    startBtn.Font = Enum.Font.GothamBold
    startBtn.TextSize = 13
    startBtn.BackgroundColor3 = GREEN
    updateStart = function()
        startBtn.Text = running and "Стоп" or "Старт"
        startBtn.BackgroundColor3 = running and Color3.fromRGB(130, 50, 50) or GREEN
    end

    local grabbyLabel = mkLabel(P, "", nil, 28)
    live[#live + 1] = function()
        if grabbyReady() then
            grabbyLabel.Text = "Grabby: готов (UUID " .. tostring(grabberUuid()) .. ")"
            grabbyLabel.TextColor3 = Color3.fromRGB(150, 220, 160)
        else
            grabbyLabel.Text = "Grabby: возьмите и поставьте предмет им вручную 1 раз"
            grabbyLabel.TextColor3 = YELLOW
        end
    end

    -- --- ручной захват ---
    local autoBtn
    local function refreshAuto()
        autoBtn.Text = "Авто-перенос при захвате: " .. (CFG.ManualAuto and "ВКЛ" or "ВЫКЛ")
        autoBtn.BackgroundColor3 = CFG.ManualAuto and Color3.fromRGB(70, 110, 70) or Color3.fromRGB(55, 55, 72)
    end
    autoBtn = mkBtn(P, "", function()
        CFG.ManualAuto = not CFG.ManualAuto
        refreshAll()
    end)
    refreshAuto()
    refreshers[#refreshers + 1] = refreshAuto
    mkBtn(P, "Перенести удерживаемое сейчас", function()
        local held = heldBySelf()
        if #held == 0 then
            warnUser("Сейчас вы ничего не держите: возьмите предмет рукой или Grabby")
            return
        end
        task.spawn(deliverHeld, held)
    end)
    local diag = mkLabel(P, "", Color3.fromRGB(150, 170, 200), 30)
    live[#live + 1] = function()
        diag.Text = ("Хук: %s | захватов замечено: рука %d, тул %d | сейчас держите: %d"):format(
            env.CarrierHooked and "да" or "нет", manual.seenHand, manual.seenTool, #heldBySelf())
    end

    -- --- точка выгрузки ---
    mkLabel(P, "Точка выгрузки", YELLOW, 18)
    coordLabel = mkLabel(P, "", Color3.fromRGB(230, 230, 240), 18)
    pointChanged = function()
        if not coordLabel then return end
        if dropPoint then
            coordLabel.Text = ("X %.1f   Y %.1f   Z %.1f"):format(dropPoint.X, dropPoint.Y, dropPoint.Z)
        else
            coordLabel.Text = "не задана"
        end
    end
    pointChanged()

    local moveBtns = {}
    local function moveRow(i1, i2)
        local row = mk("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = nextOrder(P) }, P)
        for k, idx in ipairs({ i1, i2 }) do
            local b = mk("TextButton", {
                Position = UDim2.new((k - 1) * 0.5, k == 1 and 0 or 2, 0, 0), Size = UDim2.new(0.5, -2, 1, 0),
                BackgroundColor3 = Color3.fromRGB(70, 70, 100), TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.GothamBold, TextSize = 12, Text = "",
            }, row)
            mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
            bindHold(b, function() movePoint(axisDir(idx)) end)
            moveBtns[idx] = b
        end
    end
    moveRow(1, 2)
    moveRow(3, 4)
    moveRow(5, 6)
    local function refreshMoveLabels()
        local names = (CFG.AxisMode == "По камере")
            and { "Влево", "Вправо", "Вниз", "Вверх", "Назад", "Вперёд" }
            or { "-X", "+X", "Вниз (-Y)", "Вверх (+Y)", "-Z", "+Z" }
        for i, b in pairs(moveBtns) do b.Text = names[i] end
    end
    refreshMoveLabels()
    refreshers[#refreshers + 1] = refreshMoveLabels

    -- шаг и режим осей
    local STEPS = { 0.25, 0.5, 1, 2, 5, 10, 25, 50, 100 }
    local stepBtn, axisBtn
    local function refreshStepAxis()
        stepBtn.Text = "Шаг: " .. tostring(CFG.StepSize)
        axisBtn.Text = "Оси: " .. tostring(CFG.AxisMode)
    end
    stepBtn = mkBtn(P, "", function()
        local cur = tonumber(CFG.StepSize) or 5
        local nextV = STEPS[1]
        for _, v in ipairs(STEPS) do
            if v > cur + 1e-9 then nextV = v break end
        end
        CFG.StepSize = nextV
        refreshAll()
    end)
    axisBtn = mkBtn(P, "", function()
        CFG.AxisMode = (CFG.AxisMode == "По камере") and "Мировые" or "По камере"
        refreshAll()
    end)
    refreshStepAxis()
    refreshers[#refreshers + 1] = refreshStepAxis

    mkBtn(P, "Точка = моя позиция", function()
        local feet = feetPosition()
        if not feet then setStatus("Нет персонажа") return end
        setPoint(feet)
        setStatus(("Точка: ваша позиция [%.1f, %.1f, %.1f]"):format(feet.X, feet.Y, feet.Z))
    end)
    mkBtn(P, "Точка = куда смотрит камера", pointToCameraRay)

    local markerBtn
    local function refreshMarkerBtn()
        markerBtn.Text = "Маркер: " .. (CFG.ShowMarker and "ВКЛ" or "ВЫКЛ")
    end
    markerBtn = mkBtn(P, "", function()
        CFG.ShowMarker = not CFG.ShowMarker
        updateMarker()
        refreshAll()
    end)
    refreshMarkerBtn()
    refreshers[#refreshers + 1] = refreshMarkerBtn

    mkBtn(P, "Проверить: телепорт к точке", function()
        local hrp = getChar()
        if not hrp then setStatus("Нет персонажа") return end
        if not dropPoint then warnUser("Точка не задана") return end
        pcall(function()
            hrp.CFrame = lookAtSafe(standPos(), dropPoint)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end)
        setStatus("Вы у точки выгрузки")
    end)

    -- --- сохранённые точки выгрузки ---
    mkLabel(P, "Сохранённые точки выгрузки", YELLOW, 18)
    local newPointName = ""
    local nameBox = mkInput(P, "Название точки", function() return newPointName end, function(v)
        newPointName = v
    end, false)

    mkBtn(P, "Сохранить точку выгрузки", function()
        local pt = dropPoint or feetPosition()
        if not pt then setStatus("Нет персонажа") return end
        if not dropPoint then setPoint(pt) end
        local savedName = addOrUpdateDropPoint(newPointName, pt)
        newPointName = ""
        nameBox.Text = ""
        setStatus(("Точка выгрузки сохранена: %s [%.1f, %.1f, %.1f]"):format(savedName, pt.X, pt.Y, pt.Z))
    end)

    mkBtn(P, "Сохранить мою позицию", function()
        local feet = feetPosition()
        if not feet then setStatus("Нет персонажа") return end
        setPoint(feet)
        local savedName = addOrUpdateDropPoint(newPointName, feet)
        newPointName = ""
        nameBox.Text = ""
        setStatus(("Точка выгрузки сохранена: %s [%.1f, %.1f, %.1f]"):format(savedName, feet.X, feet.Y, feet.Z))
    end)

    local savedPointsBox = makeBox(P)
    rebuildSavedPoints = function()
        if not savedPointsBox then return end
        clearBox(savedPointsBox)
        if #savedDropPoints == 0 then
            placeholder(savedPointsBox, "Нет сохранённых точек выгрузки")
            localizeAll()
            return
        end
        for i, pt in ipairs(savedDropPoints) do
            local row = mk("Frame", {
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundColor3 = Color3.fromRGB(36, 36, 48),
                BorderSizePixel = 0,
                LayoutOrder = i,
            }, savedPointsBox)
            mk("UICorner", { CornerRadius = UDim.new(0, 5) }, row)

            local info = mk("TextLabel", {
                Position = UDim2.new(0, 6, 0, 1),
                Size = UDim2.new(0.48, -6, 1, -2),
                BackgroundTransparency = 1,
                Text = ("%s\n%.0f, %.0f, %.0f"):format(pt.name, pt.x, pt.y, pt.z),
                TextColor3 = Color3.fromRGB(225, 225, 235),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, row)
            info:SetAttribute("no_tr", true)

            local useBtn = mk("TextButton", {
                Position = UDim2.new(0.49, 0, 0, 3),
                Size = UDim2.new(0.22, -2, 1, -6),
                BackgroundColor3 = GREEN,
                TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                Text = "Выбрать",
            }, row)
            mk("UICorner", { CornerRadius = UDim.new(0, 4) }, useBtn)
            useBtn.Activated:Connect(function()
                local v = Vector3.new(pt.x, pt.y, pt.z)
                setPoint(v)
                setStatus(("Точка выгрузки: %s [%.1f, %.1f, %.1f]"):format(pt.name, v.X, v.Y, v.Z))
            end)

            local tpBtn = mk("TextButton", {
                Position = UDim2.new(0.71, 2, 0, 3),
                Size = UDim2.new(0.16, -2, 1, -6),
                BackgroundColor3 = Color3.fromRGB(55, 85, 135),
                TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                Text = "ТП",
            }, row)
            mk("UICorner", { CornerRadius = UDim.new(0, 4) }, tpBtn)
            tpBtn.Activated:Connect(function()
                local hrp = getChar()
                if not hrp then setStatus("Нет персонажа") return end
                local target = Vector3.new(pt.x, pt.y, pt.z)
                local stand = target + Vector3.new(0, tonumber(CFG.StandUp) or 3, tonumber(CFG.StandBack) or 6)
                pcall(function()
                    hrp.CFrame = lookAtSafe(stand, target)
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end)
                setStatus(("Телепорт к точке: %s"):format(pt.name))
            end)

            local delBtn = mk("TextButton", {
                Position = UDim2.new(0.88, 2, 0, 3),
                Size = UDim2.new(0.12, -4, 1, -6),
                BackgroundColor3 = Color3.fromRGB(130, 50, 50),
                TextColor3 = Color3.new(1, 1, 1),
                Font = Enum.Font.GothamBold,
                TextSize = 10,
                Text = "X",
            }, row)
            mk("UICorner", { CornerRadius = UDim.new(0, 4) }, delBtn)
            delBtn.Activated:Connect(function()
                local removedName = pt.name
                removeDropPoint(i)
                setStatus(("Точка удалена: %s"):format(removedName))
            end)
        end
        localizeAll()
    end
    rebuildSavedPoints()

    -- --- нажатие по предметам в мире: выкл / добавить имя в список / перенести предмет ---
    local tapMode = "off"
    local tapBtn
    local function refreshTap()
        local names = { off = "выкл", name = "добавить имя", carry = "перенести предмет" }
        tapBtn.Text = "Нажатие: " .. names[tapMode]
        tapBtn.BackgroundColor3 = tapMode == "off" and Color3.fromRGB(55, 55, 72) or Color3.fromRGB(110, 90, 40)
    end
    tapBtn = mkBtn(P, "", function()
        tapMode = (tapMode == "off" and "name") or (tapMode == "name" and "carry") or "off"
        refreshTap()
        if tapMode == "name" then
            setStatus("Тап по предмету в мире: имя добавится в список (повторный тап уберёт)")
        elseif tapMode == "carry" then
            setStatus("Тап по предмету в мире: он сразу будет перенесён в точку выгрузки")
        end
    end)
    refreshTap()

    local tapConn
    tapConn = UIS.InputBegan:Connect(function(input, gp)
        if not gui.Parent then tapConn:Disconnect() return end
        if tapMode == "off" or gp then return end
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end

        local ray = workspace.CurrentCamera:ScreenPointToRay(input.Position.X, input.Position.Y)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.FilterDescendantsInstances = { lp.Character, marker, pole }
        local res = workspace:Raycast(ray.Origin, ray.Direction * 500, rp)
        if not res then setStatus("Под нажатием ничего нет") return end

        local folder = getFolder()
        local cur, found = res.Instance, nil
        while cur and cur ~= workspace do
            if cur:GetAttribute("Draggable") ~= nil or cur:GetAttribute("UUID") ~= nil
                or (folder and cur.Parent == folder)
                or (cur.Parent and cur.Parent.Name == CFG.UnownedContainer) then
                found = cur
                break
            end
            cur = cur.Parent
        end
        if not found then setStatus("Это не предмет: " .. res.Instance.Name) return end

        if tapMode == "name" then
            local newCsv, added = csvToggle(CFG.ItemName, found.Name)
            CFG.ItemName = newCsv
            refreshAll()
            setStatus((added and "Добавлено: " or "Убрано: ") .. found.Name)
            print("[carrier] выбор:", found:GetFullName())
        else
            if running then setStatus("Уже идёт работа: нажмите Стоп") return end
            task.spawn(runJob, "tap", found)
        end
    end)
end

-- ===================== ВКЛАДКА "ТЕЛЕПОРТ" =====================
local playersBox, basesBox, locBox, locFilter
local function rebuildPlayers()
    clearBox(playersBox)
    local n = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            n += 1
            local label = (p.DisplayName ~= p.Name) and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name
            addGoRow(playersBox, n, label, function() teleportToPlayer(p) end)
        end
    end
    if n == 0 then placeholder(playersBox, "Других игроков нет") end
    localizeAll()
end

local function rebuildBases()
    clearBox(basesBox)
    local list = propertyList()
    for i, b in ipairs(list) do
        addGoRow(basesBox, i, ("База %s: %s"):format(b.name, b.owner or "?"), function() teleportToBase(b) end)
    end
    if #list == 0 then placeholder(basesBox, "Базы не найдены (Workspace.World.Property)") end
    localizeAll()
end

local function rebuildLocations()
    clearBox(locBox)
    local f = (locFilter or ""):lower()
    local shown, bad = 0, 0
    for i, loc in ipairs(LOCATIONS) do
        local name, x, y, z = loc[1], tonumber(loc[2]), tonumber(loc[3]), tonumber(loc[4])
        if type(name) ~= "string" or not (x and y and z) then
            bad += 1
        elseif f == "" or name:lower():find(f, 1, true) then
            shown += 1
            addGoRow(locBox, i, name, function() teleportToPosition(name, x, y, z, loc[5] == true) end)
        end
    end
    if shown == 0 then placeholder(locBox, "Ничего не найдено") end
    if bad > 0 then warnUser(("В LOCATIONS пропущено строк с ошибками: %d"):format(bad), "badloc") end
    localizeAll()
end

do
    local P = pages.tp

    mkLabel(P, "Игроки", YELLOW, 18)
    playersBox = makeBox(P)
    mkBtn(P, "Обновить список игроков", rebuildPlayers)

    mkLabel(P, "Базы игроков", YELLOW, 18)
    basesBox = makeBox(P)
    mkBtn(P, "Обновить базы", rebuildBases)
    mkBtn(P, "Диагностика баз (в консоль)", dumpProperties)

    mkLabel(P, "Локации (из файла)", YELLOW, 18)
    mkLabel(P, 'Список лежит в таблице LOCATIONS в начале файла: добавляйте строки вида {"Название", X, Y, Z}.', nil, 40)
    locFilter = ""
    mkInput(P, "Фильтр", function() return locFilter end, function(v)
        locFilter = v
        rebuildLocations()
    end, false)
    locBox = makeBox(P)

    rebuildPlayers()
    rebuildBases()
    rebuildLocations()

    Players.PlayerAdded:Connect(function() if gui.Parent then rebuildPlayers() end end)
    Players.PlayerRemoving:Connect(function() task.defer(function() if gui.Parent then rebuildPlayers() end end) end)
end

-- ===================== ВКЛАДКА "SHINY" =====================
local shinyBox
local function rebuildShiny()
    clearBox(shinyBox)
    local n = 0
    for _, r in ipairs(shiny.results) do
        if r.node.Parent then
            n += 1
            addGoRow(shinyBox, n, ("%s: %s (%d студов)"):format(r.label, nodeLabel(r.node), math.floor(r.dist)),
                function() teleportNearNode(r.node) end)
        end
    end
    if n == 0 then placeholder(shinyBox, "Пока ничего не найдено") end
    localizeAll()
end

do
    local P = pages.find
    mkLabel(P, "Проверка shiny деревьев и руд вокруг вас. Найденные подсвечиваются (видны сквозь стены).", nil, 40)
    mkInput(P, "Радиус поиска, студы", function() return CFG.ShinyRadius end, function(v)
        CFG.ShinyRadius = v
        refreshAll()
    end, true)

    local trBtn, orBtn, autoBtn
    local function refreshShinyBtns()
        trBtn.Text = "Деревья: " .. (CFG.ShinyTrees and "ВКЛ" or "ВЫКЛ")
        orBtn.Text = "Руды: " .. (CFG.ShinyOres and "ВКЛ" or "ВЫКЛ")
        autoBtn.Text = "Следить автоматически: " .. (CFG.ShinyAuto and "ВКЛ" or "ВЫКЛ")
    end
    trBtn = mkBtn(P, "", function() CFG.ShinyTrees = not CFG.ShinyTrees refreshAll() end)
    orBtn = mkBtn(P, "", function() CFG.ShinyOres = not CFG.ShinyOres refreshAll() end)
    local findBtn = mkBtn(P, "Найти shiny", function() task.spawn(scanShiny, false) end)
    findBtn.Size = UDim2.new(1, 0, 0, 30)
    findBtn.Font = Enum.Font.GothamBold
    findBtn.TextSize = 13
    findBtn.BackgroundColor3 = GREEN
    mkBtn(P, "Убрать подсветку", function()
        clearShinyMarks()
        shiny.results = {}
        shinyChanged()
    end)
    autoBtn = mkBtn(P, "", function() CFG.ShinyAuto = not CFG.ShinyAuto refreshAll() end)
    refreshShinyBtns()
    refreshers[#refreshers + 1] = refreshShinyBtns

    mkLabel(P, "Найденные", YELLOW, 18)
    shinyBox = makeBox(P)
    mkBtn(P, "Диагностика ближайшей цели (в консоль)", shinyDiagnose)

    shinyChanged = rebuildShiny
    rebuildShiny()
end

-- ===================== ВКЛАДКА "МИР" =====================
do
    local P = pages.world
    mkLabel(P, "Яркость держится постоянно, пока включена. Параметры: Настройки -> Мир.", nil, 40)

    local fbBtn, clBtn
    local function refreshWorld()
        fbBtn.Text = "Яркость: " .. (CFG.FullbrightOn and "ВКЛ" or "ВЫКЛ")
        clBtn.Text = "Свет на персонаже: " .. (CFG.CharLight and "ВКЛ" or "ВЫКЛ")
    end
    fbBtn = mkBtn(P, "", function()
        CFG.FullbrightOn = not CFG.FullbrightOn
        refreshLighting()
        refreshAll()
    end)
    clBtn = mkBtn(P, "", function()
        CFG.CharLight = not CFG.CharLight
        refreshCharLight()
        refreshAll()
    end)
    refreshWorld()
    refreshers[#refreshers + 1] = refreshWorld
end

-- ===================== ВКЛАДКА "НАСТРОЙКИ" (подкатегории) =====================
local CATS = {
    { id = "items", name = "Предметы" },
    { id = "manual", name = "Ручной захват" },
    { id = "carry", name = "Перенос" },
    { id = "timing", name = "Тайминги" },
    { id = "search", name = "Поиск" },
    { id = "point", name = "Точка" },
    { id = "tp", name = "Телепорт" },
    { id = "shiny", name = "Shiny" },
    { id = "world", name = "Мир" },
    { id = "window", name = "Окно" },
    { id = "prof", name = "Профили" },
    { id = "rem", name = "Ремоуты" },
}

local function closeAll()
    stopFlag = true
    if cleanupFn then pcall(cleanupFn) end
    pcall(unequipTool)
    pcall(restoreLighting)
    if light.charLight then pcall(function() light.charLight:Destroy() end) end
    if marker then pcall(function() marker:Destroy() end) end
    if shinyFolder then pcall(function() shinyFolder:Destroy() end) end
    if pole then pcall(function() pole:Destroy() end) end
    gui:Destroy()
    toggleGui:Destroy()
end

do
    local P = pages.set
    local chips = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X,
    }, P)
    mk("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3),
    }, chips)

    local catPages, chipBtns = {}, {}
    local function showCat(id)
        for cid, pg in pairs(catPages) do pg.Visible = (cid == id) end
        for cid, b in pairs(chipBtns) do
            b.BackgroundColor3 = (cid == id) and Color3.fromRGB(80, 80, 130) or Color3.fromRGB(45, 45, 60)
        end
    end

    for i, c in ipairs(CATS) do
        local b = mk("TextButton", {
            Size = UDim2.fromOffset(76, 22), BackgroundColor3 = Color3.fromRGB(45, 45, 60),
            TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamMedium, TextSize = 10,
            Text = c.name, LayoutOrder = i,
        }, chips)
        mk("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
        b.Activated:Connect(function() showCat(c.id) end)
        chipBtns[c.id] = b

        local pg = mk("ScrollingFrame", {
            Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 1, -30),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
            CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
        }, P)
        mk("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, pg)
        mk("UIPadding", { PaddingRight = UDim.new(0, 8) }, pg)
        catPages[c.id] = pg
    end

    -- Предметы: выбор инструмента-грабера (если записано несколько)
    do
        local pg = catPages.items
        local gb
        local function grabberText()
            local chosen = tostring(CFG.GrabberUuid or "")
            local eff = grabberUuid()
            if not eff then return "Grabby-инструмент: не записан" end
            return "Grabby-инструмент: " .. (chosen ~= "" and "выбран " or "авто ") .. "..." .. tostring(eff):sub(-4)
        end
        gb = mkBtn(pg, grabberText(), function()
            local cands = {}
            for u in pairs(GG.grabbers) do cands[#cands + 1] = u end
            table.sort(cands)
            if #cands == 0 then
                setStatus("Нет записанных инструментов: возьмите и поставьте предмет им вручную")
                return
            end
            local cur = tostring(CFG.GrabberUuid or "")
            local nextVal = cands[1]
            if cur ~= "" then
                nextVal = ""
                for i, u in ipairs(cands) do
                    if u == cur and cands[i + 1] then nextVal = cands[i + 1] end
                end
            end
            CFG.GrabberUuid = nextVal
            gb.Text = grabberText()
        end)
        live[#live + 1] = function() gb.Text = grabberText() end
        refreshers[#refreshers + 1] = function() gb.Text = grabberText() end
    end

    -- остальные настройки по схеме
    for _, s in ipairs(S) do
        local pg = catPages[s.cat]
        if pg then addSetting(pg, s) end
    end

    -- Профили
    do
        local pg = catPages.prof
        local profileName = "default"
        mkInput(pg, "Профиль", function() return profileName end, function(v) profileName = v end, false)
        mkBtn(pg, "Сохранить профиль", function()
            profiles[profileName] = snapshot()
            saveProfilesToDisk()
            setStatus(("Профиль '%s' сохранён (%s)"):format(profileName, canFile and "файл" or "только память сессии"))
        end)
        mkBtn(pg, "Загрузить профиль", function()
            local data = profiles[profileName]
            if not data then setStatus("Профиль '" .. profileName .. "' не найден") return end
            applySnapshot(data)
            refreshAll()
            pointChanged()
            updateMarker()
            refreshLighting()
            refreshCharLight()
            onChanged({ key = "GuiScale" })
            localizeAll()
            setStatus("Профиль '" .. profileName .. "' загружен")
        end)
        mkBtn(pg, "Список профилей", function()
            local names = {}
            for k in pairs(profiles) do names[#names + 1] = k end
            table.sort(names)
            setStatus("Профили: " .. (#names > 0 and table.concat(names, ", ") or "нет")
                .. (canFile and "" or " (файлы недоступны)"))
        end)
        mkBtn(pg, "Сбросить все настройки", function()
            for _, s in ipairs(S) do CFG[s.key] = s.default end
            applySnapshot({})
            refreshAll()
            updateMarker()
            refreshLighting()
            refreshCharLight()
            onChanged({ key = "GuiScale" })
            setStatus("Настройки сброшены к значениям по умолчанию")
        end)
        mkBtn(pg, "Закрыть скрипт", closeAll)
    end

    showCat("items")
end

-- ===================== ЗАПУСК =====================
task.spawn(function()
    while gui.Parent do
        for _, f in ipairs(live) do pcall(f) end
        pcall(localizeAll)
        pcall(refreshCharLight)
        task.wait(1)
    end
end)

lp.CharacterAdded:Connect(function()
    task.wait(1)
    if gui.Parent then pcall(refreshCharLight) end
end)

task.spawn(function()
    while gui.Parent do
        pcall(manualTick)
        task.wait(0.1)
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(math.max(2, tonumber(CFG.ShinyInterval) or 10))
        if CFG.ShinyAuto and not shiny.scanning then pcall(scanShiny, true) end
    end
end)

-- автозагрузка сохранённых точек выгрузки и профиля "default"
loadDropPointsFromDisk()
rebuildSavedPoints()
loadProfilesFromDisk()
if profiles.default then
    applySnapshot(profiles.default)
    refreshAll()
    onChanged({ key = "GuiScale" })
    setStatus("Загружен профиль default" .. (canFile and "" or " (из памяти сессии)"))
end

pointChanged()
updateMarker()
refreshLighting()
refreshCharLight()
showTab("items")
localizeAll()
print("[carrier] v10 готов. Файлы настроек:", canFile and PROFILE_FILE or "недоступны (профили только в памяти)")

