; ============================================================
; ⚙ CẤU HÌNH CƠ BẢN CHO SCRIPT (VERSION: v5.0)
; ============================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook true

global SCRIPT_VERSION := "v5.0"

ProcessSetPriority "High"

CoordMode "Pixel", "Screen"
CoordMode "Mouse", "Screen"

; ============================================================
; 📁 KHAI BÁO ĐƯỜNG DẪN & BIẾN TOÀN CỤC
; ============================================================
global configFile := A_ScriptDir "\config.ini"
global readmeFile := A_ScriptDir "\README_Features.txt"
global imgFolder := A_ScriptDir "\Images\"
global surchargeFolder := imgFolder "surcharge\"
global t15Folder := imgFolder "T15\"
global mode3Folder := imgFolder "MODE 3\"

global enableSurcharge := true   
global enableDisMode := false    
global enableSmartMode := false  
global activeStrategyMode := IniRead(configFile, "Settings", "ActiveStrategyMode", 1)
if (activeStrategyMode != 1 && activeStrategyMode != 2 && activeStrategyMode != 3)
    activeStrategyMode := 1
global hasDispersed := false     

global enableShutdown := false
global shutdownTargetMinutes := IniRead(configFile, "Settings", "ShutdownMinutes", 120)
global shutdownStartTime := 0 

; --- Biến cấu hình CD phím v (mặc định 12 giây) ---
global vCooldownSeconds := IniRead(configFile, "Settings", "VCooldownSeconds", 12)

global running := false       
global lastClickNPC_Tick := 0          
global countSell := IniRead(configFile, "Stats", "CountSell", 0)
global lastClickTick := A_TickCount 
global workStartTime := 0           
global isResting := false           
global restEndTime := 0             
global stallStage := 0              
global lastStallActionTick := 0     
global isDimmed := false
global isHelpVisible := false
global isGuiVisible := true

; --- Biến cho tính năng Auto Click F4 ---
global autoClicking := false

CreateOrUpdateReadme()

CreateOrUpdateReadme()
{
    global readmeFile, SCRIPT_VERSION
    content := "============================================================`n"
    . "📋 HƯỚNG DẪN SỬ DỤNG PHÍM NÓNG - GAMEBOT AUTO (" . SCRIPT_VERSION . ")`n"
    . "============================================================`n"
    . "• F4        : Bật / Tắt Auto Click chuột trái tại chỗ (150ms)`n"
    . "• F5        : Bật Auto (Click NPC ngay sau 2s)`n"
    . "• F6        : Tắt Auto`n"
    . "• F7        : Xoay vòng chế độ (SUR -> DIS -> OFF)`n"
    . "• F8        : Chuyển vòng tròn Chế độ (OFF -> M1 -> M2 -> M3 -> OFF)`n"
    . "• F10       : Bật / Tắt giảm độ sáng màn hình (Gamma)`n"
    . "• Ctrl + F10: Bật / Tắt tính năng hẹn giờ Shutdown`n"
    . "• F12       : Bật / Ẩn Bảng Điều Khiển Trung Tâm (Dashboard - Có quản lý tọa độ Auto)`n"
    . "• Numpad .  : Craft nhanh tức thì (X=153, Y=756) - Không cần bật F5`n"
    . "• NumpadEnter: Speed Up nhanh tức thì (X=747, Y=833) - Không cần bật F5`n"
    . "• Ctrl + X  : Đóng hẳn ứng dụng AHK`n"
    . "• Ctrl + Z  : Sao chép tọa độ con trỏ chuột vào Clipboard`n"
    . "• Ctrl + F  : Khởi động lại Script (Reload)`n"
    
    try
    {
        FileOpen(readmeFile, "w", "UTF-8").Write(content)
    }
}

; ============================================================
; 🪟 GIAO DIỆN THU GỌN TỐI ƯU KHOẢNG CÁCH (COMPACT BAR)
; ============================================================
savedX := IniRead(configFile, "UI", "PosX", 100)
savedY := IniRead(configFile, "UI", "PosY", 100)

counterGui := Gui("+AlwaysOnTop -Caption +ToolWindow", "AutoCounter")
counterGui.BackColor := "000000" 
counterGui.Opt("+OwnDialogs")

counterGui.SetFont("s10 Bold", "Segoe UI")
global txtStatusPlayStop := counterGui.Add("Text", "x2 y3 w14 Center cRed", "■")

counterGui.SetFont("s8 Bold", "Segoe UI")
global txtCount := counterGui.Add("Text", "x18 y4 w24 Center cLime", countSell)
counterGui.Add("Text", "x43 y4 w4 Center cLime", "|")

global txtSurStatus := counterGui.Add("Text", "x48 y4 w32 Center cLime", "SUR")
counterGui.Add("Text", "x81 y4 w4 Center cLime", "|")

global txtClickNPCTimer := counterGui.Add("Text", "x86 y4 w20 Center cYellow", "12s")
counterGui.Add("Text", "x107 y4 w4 Center cLime", "|")

global txtShutGui := counterGui.Add("Text", "x112 y4 w32 Center cRed", "SHUT")
counterGui.Add("Text", "x145 y4 w4 Center cLime", "|")

global txtDisGui := counterGui.Add("Text", "x150 y4 w72 Center cRed", "MODE: OFF")
counterGui.Add("Text", "x223 y4 w4 Center cLime", "|")

global btnGuiReset := counterGui.Add("Button", "x228 y2 w24 h20", "R")
btnGuiReset.SetFont("s8 Bold", "Segoe UI")
btnGuiReset.OnEvent("Click", ResetCounter)

counterGui.Show("w255 h24 x" savedX " y" savedY)
counterGui.OnEvent("Close", (*) => ExitApp())

; ============================================================
; 💬 THANH THÔNG BÁO GOM GỌN NGAY DƯỚI COMPACT BAR
; ============================================================
global noticeGui := Gui("+AlwaysOnTop -Caption +ToolWindow +Owner" . counterGui.Hwnd, "BarNotice")
noticeGui.BackColor := "111111"
noticeGui.SetFont("s8 Bold", "Segoe UI")
global txtBarNotice := noticeGui.Add("Text", "x6 y3 w243 h18 Center cYellow", "")
global hideNoticeTimer := () => (
    noticeGui.Hide(),
    isNoticeVisible := false
)
global isNoticeVisible := false

ShowBarNotice(msg, durationMs := 1500, color := "Yellow")
{
    global counterGui, noticeGui, txtBarNotice, hideNoticeTimer, isNoticeVisible
    SetTimer(hideNoticeTimer, 0)

    if (msg = "")
    {
        noticeGui.Hide()
        isNoticeVisible := false
        return
    }

    counterGui.GetPos(&bx, &by, &bw, &bh)
    txtBarNotice.Opt("c" . color)
    txtBarNotice.Value := msg
    noticeGui.Show("NoActivate w" . bw . " h22 x" . bx . " y" . (by + bh + 2))
    isNoticeVisible := true

    if (durationMs > 0)
        SetTimer(hideNoticeTimer, -Abs(durationMs))
}

SyncNoticePos()
{
    global counterGui, noticeGui, isNoticeVisible
    if (isNoticeVisible)
    {
        try
        {
            counterGui.GetPos(&bx, &by, &bw, &bh)
            noticeGui.Move(bx, by + bh + 2, bw, 22)
        }
    }
}

; ============================================================
; 🪟 GIAO DIỆN BẢNG ĐIỀU KHIỂN TRUNG TÂM (F12) - PHÂN CHIA 4 TABS
; ============================================================
savedHelpX := IniRead(configFile, "HelpUI", "PosX", 200)
savedHelpY := IniRead(configFile, "HelpUI", "PosY", 200)
savedHelpW := IniRead(configFile, "HelpUI", "Width", 330)
savedHelpH := IniRead(configFile, "HelpUI", "Height", 340) 

global helpGui := Gui("+AlwaysOnTop +ToolWindow +Resize", "🎮 GameBot Dashboard")
helpGui.BackColor := "F4F6F9"
helpGui.SetFont("s9.5 Bold", "Segoe UI")

global tabCtrl := helpGui.Add("Tab3", "x4 y4 w" (savedHelpW - 8) " h" (savedHelpH - 8), [" 📖 Hướng Dẫn Mode ", " ⚙ Cài Đặt & Phím Tắt ", " 📊 POWER MAP ", " 🎯 Tọa Độ Auto Click "])

; --- TAB 1: CHUYÊN SÂU HƯỚNG DẪN KỊCH BẢN LOGIC CÁC MODE ---
tabCtrl.UseTab(1)
helpGui.SetFont("s10.5 Bold", "Segoe UI")
global txtGuideContent := helpGui.Add("Text", "x12 y32 w" (savedHelpW - 24) " h" (savedHelpH - 40) " c1A1A1A", 
    "TRẠNG THÁI HIỆN TẠI: [ MODE " . (enableSmartMode ? activeStrategyMode : "OFF") . " ]`n"
    . "--------------------------------------------------------`n`n"
    . "🔹 [MODE 1] SELL TẤT CẢ - SUR THEO THƯ MỤC:`n"
    . "   • Item trong Images\surcharge: có SUR -> SUR rồi SELL; không SUR -> SELL.`n`n"
    . "🔹 [MODE 2] DIS/SUR THEO THƯ MỤC T15:`n"
    . "   • Quét *.png trong Images\T15 để DIS hoặc SUR.`n`n"
    . "🔹 [MODE 3] SUR BẮT BUỘC THEO THƯ MỤC MODE 3:`n"
    . "   • Quét *.png trong Images\MODE 3: có SUR -> SUR rồi SELL; không SUR -> REFUSE.`n`n"
    . "Nhấn F8: OFF -> MODE 1 -> MODE 2 -> MODE 3 -> OFF."
)

; --- TAB 2: CÀI ĐẶT & TỔNG HỢP PHÍM TẮT ĐỘC LẬP ---
tabCtrl.UseTab(2)
helpGui.SetFont("s10 Bold", "Segoe UI")

helpGui.Add("Text", "x12 y30 w125 c1A1A1A", "• Hẹn giờ (p):")
global editMinutes := helpGui.Add("Edit", "x145 y26 w55 Center h24", shutdownTargetMinutes)
editMinutes.OnEvent("Change", SaveShutdownMinutes)

helpGui.Add("Text", "x12 y62 w125 c1A1A1A", "• Cooldown V:")
global editVCooldown := helpGui.Add("Edit", "x145 y58 w55 Center h24", vCooldownSeconds)
editVCooldown.OnEvent("Change", SaveVCooldownSeconds)
helpGui.Add("Text", "x205 y62 w35 c666666", "giây")

helpGui.Add("Text", "x12 y92 w295 h1 cCCCCCC") 

global txtShortcutsInfo := helpGui.Add("Text", "x12 y100 w295 h180 c333333", 
    "⌨️ DANH SÁCH PHÍM TẮT HỆ THỐNG:`n`n"
    . "• F4          : Bật / Tắt Auto Click tại chỗ (150ms)`n`n"
    . "• F5 / F6   : Bật / Tắt Auto chính (Click NPC sau 2s)`n`n"
    . "• F7          : Xoay vòng SUR -> DIS -> OFF`n`n"
    . "• F8          : Đổi vòng tròn Mode (OFF -> M1 -> M2 -> M3 -> OFF)`n`n"
    . "• F10        : Giảm / Khôi phục độ sáng màn hình (Gamma)`n`n"
    . "• Ctrl + F10: Bật / Tắt hẹn giờ Shutdown tự động`n`n"
    . "• F12        : Ẩn / Hiện Bảng Điều Khiển Trung Tâm`n`n"
    . "• Numpad . / Enter : Craft nhanh & Speed Up (Bàn phím phải)`n`n"
    . "• Ctrl + X  : Đóng hẳn ứng dụng AHK`n`n"
    . "• Ctrl + Z  : Sao chép tọa độ con trỏ chuột vào Clipboard`n`n"
    . "• Ctrl + F  : Khởi động lại Script (Reload nhanh)"
)

; --- TAB 3: BẢNG THÔNG TIN ĐỊA DANH ---
tabCtrl.UseTab(3)
helpGui.SetFont("s13 Bold", "Consolas") 
global txtTierContent := helpGui.Add("Text", "x12 y32 w" (savedHelpW - 24) " h" (savedHelpH - 40) " c000000", 
    "_AURORA CAVES       : 750  - 3500`n`n"
    . "_WHISPERING BOG     : 900  - 4500`n`n"
    . "_BARREN WASTES      : 1500  - 6500`n`n"
    . "_SUN GOD'S TOMB     : 2500  - 7500`n`n"
    . "_CHRONOS RUINS      : 4000  - 9000`n`n"
    . "_HAUNTED CASTLE     : 6250  - 10000`n`n"
    . "_SUNKEN TEMPLE      : 9000  - 11000`n`n"
    . "_BLEAKSPIRE PEAK    : 10000 - 13000`n`n"
    . "_CINDERLAKE VOLCANO : 12000 - 15000`n`n"
    . "_VOID DIMENSION     : 14250 - 16500`n`n"
    . "_ELYSIUM            : 17000 - 22500`n`n"
    . "_ANCIENT JUNGLE     : 20000 - 26000"
)

; --- TAB 4: QUẢN LÝ TỌA ĐỘ AUTO CLICK ---
tabCtrl.UseTab(4)
helpGui.SetFont("s9.5 Bold", "Consolas")
global txtCoordsTab := helpGui.Add("Text", "x12 y32 w" (savedHelpW - 24) " h" (savedHelpH - 40) " c1A1A1A", 
    "📍 DANH SÁCH TỌA ĐỘ & PIXEL CHECK:`n`n"
    . "• Nút SELL          : X=1208, Y=722`n`n"
    . "• Nút SURCHARGE     : X=1286, Y=554`n`n"
    . "• Nút DISCOUNT (DIS): X=1198, Y=376`n`n"
    . "• Nút REFUSE        : X=269,  Y=726`n`n"
    . "• Nút RESTOCK       : X=1200, Y=726`n`n"
    . "• Nút BUY           : X=1207, Y=733`n`n"
    . "• Nút ACCEPT        : X=1210, Y=749`n`n"
    . "• Nút OK NPC        : X=922,  Y=981`n`n"
    . "• Warning NPC (YES) : X=1004, Y=755`n`n"
    . "• Reconnect/Retry   : X=950,  Y=793`n`n"
    . "• Craft Nhanh (.)   : X=153,  Y=756`n`n"
    . "• Speed Up (Enter)  : X=747,  Y=833"
)

tabCtrl.UseTab()
helpGui.OnEvent("Close", CloseHelpGui)
helpGui.OnEvent("Size", ResizeHelpGui)

; ============================================================
; 🧠 HÀM ĐIỀU KHIỂN CHẾ ĐỘ THÔNG MINH XOAY VÒNG (F8)
; ============================================================
CycleStrategyMode()
{
    global enableSmartMode, activeStrategyMode, configFile, txtGuideContent, txtDisGui

    if (!enableSmartMode)
    {
        enableSmartMode := true
        activeStrategyMode := 1
        txtDisGui.Value := "MODE: 1"
        txtDisGui.Opt("cLime")
        ShowBarNotice("🧠 CHẾ ĐỘ THÔNG MINH: MODE 1", 1500, "Lime")
    }
    else
    {
        activeStrategyMode++
        if (activeStrategyMode > 3)
        {
            enableSmartMode := false
            activeStrategyMode := 1
            txtDisGui.Value := "MODE: OFF"
            txtDisGui.Opt("cRed")
            ShowBarNotice("🧠 CHẾ ĐỘ THÔNG MINH: TẮT (OFF)", 1500, "Red")
        }
        else
        {
            txtDisGui.Value := "MODE: " . activeStrategyMode
            txtDisGui.Opt("cLime")
            ShowBarNotice("🧠 CHẾ ĐỘ THÔNG MINH: MODE " . activeStrategyMode, 1500, "Lime")
        }
    }

    IniWrite(activeStrategyMode, configFile, "Settings", "ActiveStrategyMode")
    
    try
    {
        txtGuideContent.Value := 
            "TRẠNG THÁI HIỆN TẠI: [ MODE " . (enableSmartMode ? activeStrategyMode : "OFF") . " ]`n"
            . "--------------------------------------------------------`n`n"
            . "🔹 [MODE 1] SELL TẤT CẢ - SUR THEO THƯ MỤC:`n"
            . "   • Item trong Images\surcharge: có SUR -> SUR rồi SELL; không SUR -> SELL.`n`n"
            . "🔹 [MODE 2] DIS/SUR THEO THƯ MỤC T15:`n"
            . "   • Quét *.png trong Images\T15 để DIS hoặc SUR.`n`n"
            . "🔹 [MODE 3] SUR BẮT BUỘC THEO THƯ MỤC MODE 3:`n"
            . "   • Quét *.png trong Images\MODE 3: có SUR -> SUR rồi SELL; không SUR -> REFUSE.`n`n"
            . "Nhấn F8: OFF -> MODE 1 -> MODE 2 -> MODE 3 -> OFF."
    }
}

ToggleShutdownFeature()
{
    global enableShutdown, shutdownStartTime, txtShutGui, shutdownTargetMinutes
    enableShutdown := !enableShutdown

    if (enableShutdown)
    {
        shutdownStartTime := A_TickCount
        txtShutGui.Opt("cLime")
        ShowBarNotice("⏳ SHUTDOWN: BẬT (" . shutdownTargetMinutes . " phút)", 1500, "Lime")
    }
    else
    {
        txtShutGui.Value := "SHUT"
        txtShutGui.Opt("cRed")
        ShowBarNotice("⏹ HẸN GIỜ SHUTDOWN: TẮT", 1500, "Red")
    }
}

CloseHelpGui(guiObj)
{
    global isHelpVisible, configFile
    try
    {
        guiObj.GetPos(&outX, &outY, &outW, &outH)
        IniWrite(outX, configFile, "HelpUI", "PosX")
        IniWrite(outY, configFile, "HelpUI", "PosY")
        IniWrite(outW, configFile, "HelpUI", "Width")
        IniWrite(outH, configFile, "HelpUI", "Height")
    }
    guiObj.Hide()
    isHelpVisible := false
}

ResizeHelpGui(guiObj, minMax, width, height)
{
    if (minMax = -1)
        return
    
    global tabCtrl, txtTierContent, txtGuideContent, txtShortcutsInfo, txtCoordsTab, configFile
    newW := width - 8
    newH := height - 8
    
    if (newW > 100 && newH > 50)
    {
        tabCtrl.Move(,, newW, newH)
        txtGuideContent.Move(,, newW - 24, newH - 40)
        txtTierContent.Move(,, newW - 24, newH - 40)
        txtShortcutsInfo.Move(,, newW - 24, newH - 40)
        txtCoordsTab.Move(,, newW - 24, newH - 40)
        
        try
        {
            guiObj.GetPos(&outX, &outY, &outW, &outH)
            IniWrite(outX, configFile, "HelpUI", "PosX")
            IniWrite(outY, configFile, "HelpUI", "PosY")
            IniWrite(outW, configFile, "HelpUI", "Width")
            IniWrite(outH, configFile, "HelpUI", "Height")
        }
    }
}

WM_LBUTTONDOWN := 0x0201
OnMessage(WM_LBUTTONDOWN, StartDragWindow)

StartDragWindow(wParam, lParam, msg, hwnd)
{
    global counterGui
    if (hwnd = counterGui.Hwnd)
    {
        PostMessage(0xA1, 2, 0, counterGui.Hwnd)
        SetTimer(CheckMainMouseUp, 10)
    }
}

CheckMainMouseUp()
{
    global counterGui, configFile
    SyncNoticePos()
    if !GetKeyState("LButton", "P")
    {
        SetTimer(CheckMainMouseUp, 0)
        try
        {
            counterGui.GetPos(&outX, &outY)
            IniWrite(outX, configFile, "UI", "PosX")
            IniWrite(outY, configFile, "UI", "PosY")
            SyncNoticePos()
        }
    }
}

SaveShutdownMinutes(ctrl, info)
{
    global shutdownTargetMinutes, editMinutes, enableShutdown, shutdownStartTime
    valStr := editMinutes.Value
    if (valStr = "" || !IsNumber(valStr))
        return
    val := Integer(valStr)
    if (val > 0)
    {
        shutdownTargetMinutes := val
        IniWrite(shutdownTargetMinutes, configFile, "Settings", "ShutdownMinutes")
        if (enableShutdown)
        {
            shutdownStartTime := A_TickCount
        }
    }
}

SaveVCooldownSeconds(ctrl, info)
{
    global vCooldownSeconds, editVCooldown, configFile
    valStr := editVCooldown.Value
    if (valStr = "" || !IsNumber(valStr))
        return
    val := Integer(valStr)
    if (val > 0)
    {
        vCooldownSeconds := val
        IniWrite(vCooldownSeconds, configFile, "Settings", "VCooldownSeconds")
    }
}

; ============================================================
; ⚡ TỐI ƯU HÓA SIÊU TỐC ĐỘ & THAO TÁC
; ============================================================
HumanSleep(minMs, maxMs)
{
    Sleep Random(minMs, maxMs)
}

HumanClick(targetX, targetY)
{
    if (targetX = "" || targetY = "")
        return
    offsetX := targetX + Random(-1, 1)
    offsetY := targetY + Random(-1, 1)
    MouseMove offsetX, offsetY, 0  
    Sleep 5   
    Click "Down"
    Sleep 10  
    Click "Up"
}

ToggleBlackout()
{
    global isDimmed
    isDimmed := !isDimmed

    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    gammaRamp := Buffer(3 * 256 * 2, 0)
    
    Loop 256
    {
        v := (A_Index - 1) * 257
        if (isDimmed) {
            v := Round(v * 0.5) 
        }
        NumPut("UShort", v, gammaRamp, (A_Index - 1) * 2)
        NumPut("UShort", v, gammaRamp, 256 * 2 + (A_Index - 1) * 2)
        NumPut("UShort", v, gammaRamp, 512 * 2 + (A_Index - 1) * 2)
    }
    
    DllCall("SetDeviceGammaRamp", "Ptr", hdc, "Ptr", gammaRamp)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    
    if (isDimmed) {
        ShowBarNotice("ĐÃ GIẢM ĐỘ SÁNG MÀN HÌNH", 1500, "Yellow")
    } else {
        ShowBarNotice("ĐÃ KHÔI PHỤC ĐỘ SÁNG", 1500, "Lime")
    }
}

TriggerClickNPCKey()
{
    global running, isResting, lastClickNPC_Tick, txtClickNPCTimer, vCooldownSeconds

    if (!running || isResting)
    {
        txtClickNPCTimer.Value := "OFF"
        return
    }

    currTick := A_TickCount
    if (lastClickNPC_Tick = 0)
    {
        lastClickNPC_Tick := currTick
    }

    targetMs := vCooldownSeconds * 1000
    elapsedMs := currTick - lastClickNPC_Tick

    if (elapsedMs >= targetMs)
    {
        Send("v")
        HumanSleep(10, 20)
        Send("v")
        lastClickNPC_Tick := A_TickCount
        txtClickNPCTimer.Value := vCooldownSeconds . "s"
    }
    else
    {
        remSec := Ceil((targetMs - elapsedMs) / 1000)
        txtClickNPCTimer.Value := remSec . "s"
    }
}

StartAuto()
{
    global running, workStartTime, lastClickTick, isResting, stallStage, SCRIPT_VERSION, txtStatusPlayStop, lastClickNPC_Tick, hasDispersed

    if (running)
        return

    running := true
    workStartTime := A_TickCount
    lastClickTick := A_TickCount
    lastClickNPC_Tick := A_TickCount - 20000 
    isResting := false
    stallStage := 0
    hasDispersed := false  

    txtStatusPlayStop.Value := "▶"
    txtStatusPlayStop.Opt("cLime")

    SetTimer(ScanScreen, 100) 
    SetTimer(TriggerClickNPCKey, 50)

    ShowBarNotice("AUTO ON - 100MS OPTIMIZED", 1000, "Lime")
}

StopAuto()
{
    global running, isResting, txtStatusPlayStop, txtClickNPCTimer

    running := false
    isResting := false

    txtStatusPlayStop.Value := "■"
    txtStatusPlayStop.Opt("cRed")
    txtClickNPCTimer.Value := "OFF"

    SetTimer(ScanScreen, 0)
    SetTimer(TriggerClickNPCKey, 0)

    ShowBarNotice("AUTO OFF", 1000, "Red")
}

CycleSurDisFeature()
{
    global enableSurcharge, enableDisMode, txtSurStatus

    if (enableSurcharge && !enableDisMode)
    {
        enableSurcharge := false
        enableDisMode := true
        txtSurStatus.Value := "DIS"
        txtSurStatus.Opt("cLime")
        ShowBarNotice("CHẾ ĐỘ: DIS RỜI (BẬT)", 1500, "Lime")
    }
    else if (!enableSurcharge && enableDisMode)
    {
        enableSurcharge := false
        enableDisMode := false
        txtSurStatus.Value := "OFF"
        txtSurStatus.Opt("cRed")
        ShowBarNotice("CHẾ ĐỘ: SUR & DIS (TẮT)", 1500, "Red")
    }
    else
    {
        enableSurcharge := true
        enableDisMode := false
        txtSurStatus.Value := "SUR"
        txtSurStatus.Opt("cLime")
        ShowBarNotice("CHẾ ĐỘ: SURCHARGE (BẬT)", 1500, "Lime")
    }
}

RecordSuccessfulSell()
{
    global countSell, configFile, stallStage, lastClickTick

    countSell++
    IniWrite(countSell, configFile, "Stats", "CountSell")
    UpdateCounterUI()

    stallStage := 0
    lastClickTick := A_TickCount
}

ScanScreen()
{
    global running, workStartTime, isResting, restEndTime
    global stallStage, lastStallActionTick, enableSurcharge, enableDisMode, hasDispersed
    global enableShutdown, shutdownTargetMinutes, shutdownStartTime, txtShutGui
    global activeStrategyMode, imgFolder, surchargeFolder, t15Folder, mode3Folder, lastClickTick
    global enableSmartMode

    if (!running)
        return

    currTick := A_TickCount

    local x := 0, y := 0
    local xCap := 0, yCap := 0
    local xSell := 0, ySell := 0
    local xRestock := 0, yRestock := 0
    local xRefuse := 0, yRefuse := 0
    local xSurcharge := 0, ySurcharge := 0
    local xDis := 0, yDis := 0
    local xItem := 0, yItem := 0
    local xEv := 0, yEv := 0
    local xSellAfterSur := 0, ySellAfterSur := 0
    local xAccept := 0, yAccept := 0
    local xOk := 0, yOk := 0
    local xWarn := 0, yWarn := 0
    local xReconn := 0, yReconn := 0

    if FindImage(imgFolder . "CAPTCHA.png", &xCap, &yCap)
    {
        StopAuto()
        ShowBarNotice("🚨 PHÁT HIỆN CAPTCHA - ĐÃ DỪNG!", 0, "Red")
        return
    }

    ; ⏳ ƯU TIÊN 1: KIỂM TRA BẢNG WARNING NPC
    if FindWarningNpc(&xWarn, &yWarn)
    {
        HumanSleep(40, 70)
        ClickFixed(1004, 755) ; Click nút YES màu xanh trên bảng Warning
        HumanSleep(50, 100)
        lastClickTick := A_TickCount
        return
    }

    ; ⏳ ƯU TIÊN 2: KIỂM TRA BẢNG RECONNECT & RETRY
    if FindReconnect(&xReconn, &yReconn)
    {
        HumanSleep(50, 100)
        ClickFixed(xReconn, yReconn) ; Click vào tọa độ X=950, Y=793
        HumanSleep(100, 150)
        lastClickTick := A_TickCount
        return
    }

    if (enableShutdown)
    {
        elapsedSec := Floor((currTick - shutdownStartTime) / 1000)
        totalSec := shutdownTargetMinutes * 60
        remSec := totalSec - elapsedSec

        if (remSec <= 0)
        {
            Sleep 1000
            Shutdown 1 
            ExitApp()
        }
        else
        {
            m := Floor(remSec / 60)
            s := Mod(remSec, 60)
            txtShutGui.Value := Format("{:02d}:{:02d}", m, s)
        }
    }

    if (isResting)
    {
        if (currTick >= restEndTime)
        {
            isResting := false
            workStartTime := currTick
            lastClickTick := currTick
            stallStage := 0

            ShowBarNotice("TIẾP TỤC CHẠY", 1500, "Lime")
        }
        else
        {
            remainingSec := Round((restEndTime - currTick) / 1000)
            ShowBarNotice("ĐANG NGHỈ: " . remainingSec . "s", 0, "Aqua")
            return
        }
    }
    else
    {
        if (currTick - workStartTime >= 5400000)
        {
            isResting := true
            restEndTime := currTick + 180000

            ShowBarNotice("NGHỈ 3 PHÚT", 0, "Aqua")
            return
        }
    }

    elapsedTime := currTick - lastClickTick

    if (stallStage == 0 && elapsedTime >= 240000)
    {
        stallStage := 1
        lastStallActionTick := currTick
        Send("{Esc}")
        HumanSleep(10, 20)
        Send("{Esc}")
    }
    else if (stallStage == 1 && elapsedTime >= 300000)
    {
        stallStage := 2
        lastStallActionTick := currTick
        Send("{Esc}")
    }
    else if (stallStage == 2 && elapsedTime >= 360000)
    {
        stallStage := 3
        lastStallActionTick := currTick
        Send("{Esc}")
    }
    else if (stallStage >= 3 && (currTick - lastStallActionTick) >= 30000)
    {
        lastStallActionTick := currTick
        Send("{Esc}")
    }

    if (enableSmartMode)
    {
        if (activeStrategyMode = 1)
        {
            if FindSell(&xSell, &ySell)
            {
                local foundSpecialItem := false

                Loop Files surchargeFolder "*.png"
                {
                    if FindImageEvent(surchargeFolder . A_LoopFileName, &xEv, &yEv)
                    {
                        foundSpecialItem := true
                        break 
                    }
                }

                if (foundSpecialItem)
                {
                    if FindSurcharge(&xSurcharge, &ySurcharge)
                    {
                        ClickFixed(xSurcharge, ySurcharge)
                        Sleep 100  
                        HumanSleep(40, 70) 

                        if FindSell(&xSellAfterSur, &ySellAfterSur)
                        {
                            ClickFixed(xSellAfterSur, ySellAfterSur)
                            RecordSuccessfulSell()
                            HumanSleep(50, 100)
                        }
                    }
                    else
                    {
                        HumanSleep(40, 70)
                        ClickFixed(xSell, ySell)
                        RecordSuccessfulSell()
                        HumanSleep(50, 100)
                    }
                    return
                }

                HumanSleep(40, 70)
                ClickFixed(xSell, ySell)
                RecordSuccessfulSell()
                HumanSleep(50, 100)
                return
            }
        }
        else if (activeStrategyMode = 2)
        {
            if FindSurcharge(&xSurcharge, &ySurcharge)
            {
                local foundT15Sur := false
                Loop Files t15Folder "*.png"
                {
                    if FindImageEvent(t15Folder . A_LoopFileName, &xItem, &yItem)
                    {
                        foundT15Sur := true
                        break
                    }
                }

                if (foundT15Sur)
                {
                    ClickFixed(xSurcharge, ySurcharge)
                    Sleep 100  
                    HumanSleep(40, 70)
                    HumanSleep(50, 90)

                    if FindSell(&xSellAfterSur, &ySellAfterSur)
                    {
                        ClickFixed(xSellAfterSur, ySellAfterSur)
                        RecordSuccessfulSell()
                        hasDispersed := false
                        HumanSleep(50, 100)
                    }
                    return
                }
            }

            if FindSell(&xSell, &ySell)
            {
                local isExactItem := false
                Loop Files t15Folder "*.png"
                {
                    if FindImageEvent(t15Folder . A_LoopFileName, &xItem, &yItem)
                    {
                        isExactItem := true
                        break
                    }
                }

                if (isExactItem && !hasDispersed && FindDis(&xDis, &yDis))
                {
                    ClickFixed(xDis, yDis)       
                    Sleep 100  
                    HumanSleep(40, 70)
                    hasDispersed := true         
                }

                HumanSleep(40, 70)
                ClickFixed(xSell, ySell)
                RecordSuccessfulSell()
                HumanSleep(50, 100)
                return
            }
        }
        else if (activeStrategyMode = 3)
        {
            if FindSell(&xSell, &ySell)
            {
                local foundSpecialItem := false

                Loop Files mode3Folder "*.png"
                {
                    if FindImageEvent(mode3Folder . A_LoopFileName, &xEv, &yEv)
                    {
                        foundSpecialItem := true
                        break 
                    }
                }

                if (foundSpecialItem)
                {
                    if FindSurcharge(&xSurcharge, &ySurcharge)
                    {
                        ClickFixed(xSurcharge, ySurcharge)
                        Sleep 100  
                        HumanSleep(40, 70) 

                        if FindSell(&xSellAfterSur, &ySellAfterSur)
                        {
                            ClickFixed(xSellAfterSur, ySellAfterSur)
                            RecordSuccessfulSell()
                            HumanSleep(50, 100)
                        }
                    }
                    else if FindRefuse(&xRefuse, &yRefuse)
                    {
                        HumanSleep(40, 70)
                        ClickFixed(xRefuse, yRefuse)
                        lastClickTick := A_TickCount
                        HumanSleep(50, 100)
                    }
                    return
                }

                HumanSleep(40, 70)
                ClickFixed(xSell, ySell)
                RecordSuccessfulSell()
                HumanSleep(50, 100)
                return
            }
        }
    }

    ; ⏳ Ưu tiên DIS RỜI
    if (enableDisMode && FindDis(&xDis, &yDis))
    {
        ClickFixed(xDis, yDis)
        Sleep 100  
        HumanSleep(40, 70)

        if FindSell(&xSell, &ySell)
        {
            HumanSleep(50, 90)
            ClickFixed(xSell, ySell)
            RecordSuccessfulSell()
            HumanSleep(50, 100)
        }
        return
    }

    ; ⏳ Ưu tiên SURCHARGE
    if (enableSurcharge && FindSurcharge(&xSurcharge, &ySurcharge))
    {
        ClickFixed(xSurcharge, ySurcharge)
        Sleep 100  
        HumanSleep(40, 70)

        if FindSell(&xSell, &ySell)
        {
            HumanSleep(50, 90)
            ClickFixed(xSell, ySell)
            RecordSuccessfulSell()
            HumanSleep(50, 100)
        }
        return
    }

    if FindSell(&xSell, &ySell)
    {
        HumanSleep(40, 70) 
        ClickFixed(xSell, ySell)
        RecordSuccessfulSell()
        HumanSleep(50, 100)
        return
    }

    if FindRestock(&xRestock, &yRestock)
    {
        if FindRefuse(&xRefuse, &yRefuse)
        {
            ClickFixed(xRefuse, yRefuse)
            HumanSleep(50, 80)
            lastClickTick := A_TickCount
            return
        }
    }

    if FindBuy(&x, &y)
    {
        ClickFixed(x, y)
        HumanSleep(40, 70)
        lastClickTick := A_TickCount
        return
    }

    ; ⏳ NÚT ACCEPT
    if FindAccept(&xAccept, &yAccept)
    {
        HumanSleep(40, 70)
        ClickFixed(xAccept, yAccept)
        HumanSleep(50, 100)
        lastClickTick := A_TickCount
        return
    }

    ; ⏳ NÚT OK NPC ĐẾN BÁN ĐỒ
    if FindOknpc(&xOk, &yOk)
    {
        HumanSleep(40, 70)
        ClickFixed(xOk, yOk)
        HumanSleep(50, 100)
        lastClickTick := A_TickCount
        return
    }
}

FindSell(&x, &y)
{
    x := 1208, y := 722
    if PixelSearch(&outX, &outY, 1208, 722, 1208, 722, 0xC3FFB2, 10)
    {
        if PixelSearch(&outX, &outY, 1279, 810, 1279, 810, 0x6EFF2E, 10)
            if PixelSearch(&outX, &outY, 1394, 772, 1394, 772, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindRefuse(&x, &y)
{
    x := 269, y := 726
    if PixelSearch(&outX, &outY, 269, 726, 269, 726, 0xFB7553, 10)
    {
        if PixelSearch(&outX, &outY, 318, 776, 318, 776, 0xF2ECEF, 10)
            if PixelSearch(&outX, &outY, 469, 782, 469, 782, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindDis(&x, &y)
{
    x := 1198, y := 376
    if PixelSearch(&outX, &outY, 1198, 376, 1198, 376, 0xA3497D, 10)
    {
        if PixelSearch(&outX, &outY, 1270, 453, 1270, 453, 0xFF211E, 10)
            if PixelSearch(&outX, &outY, 1348, 442, 1348, 442, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindRestock(&x, &y)
{
    x := 1200, y := 726
    if PixelSearch(&outX, &outY, 1200, 726, 1200, 726, 0xFFE78E, 10)
    {
        if PixelSearch(&outX, &outY, 1223, 777, 1223, 777, 0xFFFFFF, 10)
            if PixelSearch(&outX, &outY, 1384, 783, 1384, 783, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindSurcharge(&x, &y)
{
    x := 1286, y := 554
    if PixelSearch(&outX, &outY, 1286, 554, 1286, 554, 0xA3497C, 10)
    {
        if PixelSearch(&outX, &outY, 1362, 607, 1362, 607, 0x65E321, 10)
            if PixelSearch(&outX, &outY, 1431, 601, 1431, 601, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindBuy(&x, &y)
{
    x := 1207, y := 733
    if PixelSearch(&outX, &outY, 1207, 733, 1207, 733, 0xFFBD29, 10)
    {
        if PixelSearch(&outX, &outY, 1253, 793, 1253, 793, 0xFF9F03, 10)
            if PixelSearch(&outX, &outY, 1397, 779, 1397, 779, 0xFFFFFF, 10)
                return true
    }
    return false
}

; 📌 HÀM TÌM NÚT ACCEPT
FindAccept(&x, &y)
{
    x := 1210, y := 749
    if PixelSearch(&outX, &outY, 1210, 749, 1210, 749, 0x28F862, 10)
    {
        if PixelSearch(&outX, &outY, 1462, 817, 1462, 817, 0x18F355, 10)
            if PixelSearch(&outX, &outY, 1509, 784, 1509, 784, 0xFFFFFF, 10)
                return true
    }
    return false
}

; 📌 HÀM TÌM NÚT OK CỦA NPC ĐẾN BÁN ĐỒ
FindOknpc(&x, &y)
{
    x := 922, y := 981
    if PixelSearch(&outX, &outY, 922, 981, 922, 981, 0x22F65D, 10)
    {
        if PixelSearch(&outX, &outY, 990, 979, 990, 979, 0x22F65E, 10)
            if PixelSearch(&outX, &outY, 967, 979, 967, 979, 0xFFFFFF, 10)
                return true
    }
    return false
}

; 📌 HÀM TÌM BẢNG CẢNH BÁO NPC (WARNING NPC)
FindWarningNpc(&x, &y)
{
    x := 924, y := 371
    if PixelSearch(&outX, &outY, 924, 371, 924, 371, 0xFFFFFF, 10)
    {
        if PixelSearch(&outX, &outY, 915, 755, 915, 755, 0xF7481E, 10)
            if PixelSearch(&outX, &outY, 1004, 755, 1004, 755, 0x21F65D, 10)
                return true
    }
    return false
}

; 📌 HÀM TÌM BẢNG RECONNECT & RETRY (MỚI THÊM)
FindReconnect(&x, &y)
{
    x := 950, y := 793
    if PixelSearch(&outX, &outY, 955, 398, 955, 398, 0x381E2D, 10)
    {
        if PixelSearch(&outX, &outY, 953, 734, 953, 734, 0x26F760, 10)
            if PixelSearch(&outX, &outY, 1373, 344, 1373, 344, 0xFFFFFF, 10)
                return true
    }
    return false
}

FindImage(img, &x, &y)
{
    if !FileExist(img)
        return false
    try
    {
        return ImageSearch(&x, &y, 0, 0, A_ScreenWidth, A_ScreenHeight, "*100 " . img)
    }
    catch
    {
        return false
    }
}

FindImageEvent(img, &x, &y)
{
    if !FileExist(img)
        return false
    try
    {
        return ImageSearch(&x, &y, 700, 180, 830, 330, "*150 " . img)
    }
    catch
    {
        return false
    }
}

ClickFixed(x, y)
{
    HumanClick(x, y)
}

UpdateCounterUI()
{
    global countSell, txtCount, counterGui
    try
    {
        txtCount.Value := countSell
        counterGui.GetPos(&outX, &outY)
        IniWrite(outX, configFile, "UI", "PosX")
        IniWrite(outY, configFile, "UI", "PosY")
    }
}

ResetCounter(btn, info)
{
    global countSell, lastClickTick, stallStage, hasDispersed

    countSell := 0
    hasDispersed := false

    IniWrite(0, configFile, "Stats", "CountSell")
    lastClickTick := A_TickCount
    stallStage := 0

    UpdateCounterUI()
    ShowBarNotice("COUNT RESET", 1000, "Yellow")
}

; ============================================================
; ⌨️ ĐĂNG KÝ PHÍM NÓNG
; ============================================================
F5::StartAuto()
F6::StopAuto()
F7::CycleSurDisFeature()        

; 📌 PHÍM F4: AUTO CLICK LIÊN TỤC TẠI CHỖ (150MS)
F4::
{
    global autoClicking
    autoClicking := !autoClicking
    if (autoClicking)
    {
        SetTimer(DoAutoClick, 150)
        ShowBarNotice("⚡ AUTO CLICK (F4): BẬT", 1500, "Lime")
    }
    else
    {
        SetTimer(DoAutoClick, 0)
        ShowBarNotice("⏹ AUTO CLICK (F4): TẮT", 1500, "Red")
    }
}

DoAutoClick()
{
    Click
}

F8::CycleStrategyMode()        
F10::ToggleBlackout()
^F10::ToggleShutdownFeature()  
^x::ExitApp()

^f::
{
    ShowBarNotice("🔄 ĐANG KHỞI ĐỘNG LẠI SCRIPT...", 1000, "Yellow")
    Sleep 300
    Reload
}

F12::
{
    global helpGui, isHelpVisible, configFile
    isHelpVisible := !isHelpVisible
    if (isHelpVisible)
    {
        curW := IniRead(configFile, "HelpUI", "Width", 330)
        curH := IniRead(configFile, "HelpUI", "Height", 340)
        curX := IniRead(configFile, "HelpUI", "PosX", 200)
        curY := IniRead(configFile, "HelpUI", "PosY", 200)
        helpGui.Show("w" curW " h" curH " x" curX " y" curY " NoActivate")
        ShowBarNotice("BẢNG ĐIỀU KHIỂN: HIỆN", 1500, "Lime")
    }
    else
    {
        try
        {
            helpGui.GetPos(&outX, &outY, &outW, &outH)
            IniWrite(outX, configFile, "HelpUI", "PosX")
            IniWrite(outY, configFile, "HelpUI", "PosY")
            IniWrite(outW, configFile, "HelpUI", "Width")
            IniWrite(outH, configFile, "HelpUI", "Height")
        }
        helpGui.Hide()
        ShowBarNotice("BẢNG ĐIỀU KHIỂN: ẨN", 1500, "Yellow")
    }
}

^z::
{
    MouseGetPos &mouseX, &mouseY
    coordsStr := mouseX . ", " . mouseY
    A_Clipboard := coordsStr
    ShowBarNotice("📌 ĐÃ COPY TỌA ĐỘ: " . coordsStr, 1500, "Aqua")
}

; ============================================================
; ⌨️ PHÍM NÓNG THỦ CÔNG: NumpadDot (.) & NumpadEnter - LẬP TỨC, KHÔNG CẦN F5
; ============================================================
NumpadDot::Click "153 756"
NumpadEnter::Click "747 833"
