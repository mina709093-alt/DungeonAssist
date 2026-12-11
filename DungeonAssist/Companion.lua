-- (0.2.0) 아제로스 비서 코어(AzerothCompanion)에 "연결"만 합니다.
--   · 코어가 없으면 아무것도 하지 않습니다. 이 애드온은 지금처럼 혼자 동작합니다.
--   · 코어가 있으면: 모듈 "DungeonAssist"(옵션), /비서 상태 줄 한 줄
--   · (0.3.0) 모듈 끔 = 기능도 쉼(ns.companionOff → ns.IsOff()): 희귀 자동 체크·수집·파티 맞추기·손그림·지도 "?"·보스 정보 연결.
--     끄고 켤 때 FDR 지도를 다시 그립니다. 저장 자료·설정 창·명령은 그대로. 코어가 없으면 항상 켜져 있습니다.
--   · 코어는 PLAYER_LOGIN 때 찾습니다(로드 순서에 기대지 않음). 상태 줄은 저장 자료를 읽기만 합니다.
--   · 새 전역·새 저장 칸은 만들지 않습니다. 모든 코어 호출은 pcall.
local ADDON, NS = ...

local function core()
  local ac = rawget(_G, "AzerothCompanion")
  if type(ac) ~= "table" or type(ac.version) ~= "number" or ac.version < 1 then return nil end
  if type(ac.RegisterModule) ~= "function" then return nil end
  return ac
end

local function plain(v)
  local f = rawget(_G, "issecretvalue")
  if type(f) == "function" then
    local ok, s = pcall(f, v)
    if not ok or s then return nil end
  end
  return v
end

local function onoff(v) return v and "켬" or "끔" end

local function version()
  local f = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
  local ok, v = pcall(f, ADDON, "Version")
  v = ok and plain(v)
  return type(v) == "string" and v or "?"
end

-- /비서 상태 줄: 희귀 자동 체크·파티 체크 맞추기·FDR(Forever Dungeon Routes) 있음
local function statusLines()
  local db = NS.db
  local fdr = NS.GetFDR and NS.GetFDR() ~= nil
  local offText = NS.companionOff and " (꺼짐: 기능 쉬는 중)" or ""
  if type(db) ~= "table" then return { "던전 도우미 " .. version() .. offText } end
  return { string.format("던전 도우미 %s: 희귀 자동 체크 %s · 파티 체크 맞추기 %s · FDR %s%s", version(),
    onoff(db.rareAuto), onoff(db.partySync), fdr and "있음" or "없음", offText) }
end

-- (0.3.0) 켬·끔 바꾸기: 바뀔 때만 지도·그림 단추를 새로 그립니다
local function setOff(off)
  if type(NS) ~= "table" then return end
  off = off and true or nil
  if NS.companionOff == off then return end
  NS.companionOff = off
  if off and NS.IsDrawMode and NS.IsDrawMode() and NS.SetDrawMode then pcall(NS.SetDrawMode, false) end
  if NS.RefreshMap then pcall(NS.RefreshMap) end
  if NS.RefreshDrawButtons then pcall(NS.RefreshDrawButtons) end
end

local function connect()
  local ac = core()
  if not ac then return end
  pcall(ac.RegisterModule, ADDON, {
    title = "던전 도우미",
    kind = "option",
    addon = ADDON,
    onEnable = function() setOff(false) end, -- (0.3.0)
    onDisable = function() setOff(true) end,
  })
  -- 코어는 접속 때 꺼진 모듈의 onDisable을 부르지 않으므로 여기서 직접 확인
  if type(ac.IsEnabled) == "function" then
    local okE, on = pcall(ac.IsEnabled, ADDON)
    if okE and on == false then setOff(true) end
  end
  if type(ac.AddStatus) == "function" then pcall(ac.AddStatus, ADDON, statusLines, 80) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  pcall(connect)
end)

-- 시험용
if type(NS) == "table" then NS.CompanionStatus = statusLines; NS.CompanionSetOff = setOff end
