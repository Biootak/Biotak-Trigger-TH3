//+------------------------------------------------------------------+
//|                                      GlobalVariablesManager.mqh |
//+------------------------------------------------------------------+
// ⚠️ WARNING: THIS FILE IS NOT CURRENTLY USED IN THE ACTIVE INDICATOR
// This is an OOP-based global variable manager that was created but never integrated.
// The active code uses GlobalVariables.mqh (procedural version with static variables).
// DO NOT include this file unless you are migrating to OOP architecture.
// See README.txt for details.
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "1.0"
#property strict

// کلاس مدیریت متغیرهای سراسری برای بهبود امنیت و ساختار کد
class CGlobalVariablesManager
{
private:
    // متغیرهای داخلی
    double m_highestHigh;
    double m_lowestLow;
    double m_currentPrice;
    bool m_isHidden;
    datetime m_lastCalculation;
    datetime m_lastHistoricalUpdate;
    bool m_initialized;
    bool m_calculatedOnce;
    double m_dailyClosePriceForTH;
    bool m_redrawTHLevelsNeeded;
    
    // متغیرهای انتخاب قیمت سفارشی
    bool m_waitingForCustomPriceClick;
    string m_customPriceHorizontalLineName;
    bool m_customPriceLineCreated;
    double m_customTHStartPrice;
    ENUM_TH_START_POINT_TYPE m_thStartPointType;
    datetime m_lastClickTime;
    
    // نام نماد برای استفاده در متغیرهای سراسری
    string m_symbolName;
    
public:
    // سازنده
    CGlobalVariablesManager()
    {
        m_highestHigh = EMPTY_VALUE;
        m_lowestLow = EMPTY_VALUE;
        m_currentPrice = 0.0;
        m_isHidden = false;
        m_lastCalculation = 0;
        m_lastHistoricalUpdate = 0;
        m_initialized = false;
        m_calculatedOnce = false;
        m_dailyClosePriceForTH = EMPTY_VALUE;
        m_redrawTHLevelsNeeded = true;
        
        m_waitingForCustomPriceClick = false;
        m_customPriceHorizontalLineName = "CustomPriceHorizontalLine";
        m_customPriceLineCreated = false;
        m_customTHStartPrice = 0.0;
        m_thStartPointType = TH_START_POINT_MIDPOINT;
        m_lastClickTime = 0;
        
        m_symbolName = Symbol();
    }
    
    // مخرب
    ~CGlobalVariablesManager()
    {
        // پاکسازی متغیرهای سراسری در صورت نیاز
    }
    
    // متدهای دسترسی به متغیرهای سراسری
    
    // سطح بالای تاریخی
    void SetHighestHigh(double value) { m_highestHigh = value; }
    double GetHighestHigh() const { return m_highestHigh; }
    
    // سطح پایین تاریخی
    void SetLowestLow(double value) { m_lowestLow = value; }
    double GetLowestLow() const { return m_lowestLow; }
    
    // قیمت فعلی
    void SetCurrentPrice(double value) { m_currentPrice = value; }
    double GetCurrentPrice() const { return m_currentPrice; }
    
    // وضعیت مخفی بودن
    void SetIsHidden(bool value) { m_isHidden = value; }
    bool GetIsHidden() const { return m_isHidden; }
    
    // زمان آخرین محاسبه
    void SetLastCalculation(datetime value) { m_lastCalculation = value; }
    datetime GetLastCalculation() const { return m_lastCalculation; }
    
    // زمان آخرین به‌روزرسانی تاریخی
    void SetLastHistoricalUpdate(datetime value) { m_lastHistoricalUpdate = value; }
    datetime GetLastHistoricalUpdate() const { return m_lastHistoricalUpdate; }
    
    // وضعیت مقداردهی اولیه
    void SetInitialized(bool value) { m_initialized = value; }
    bool GetInitialized() const { return m_initialized; }
    
    // وضعیت محاسبه شده یکبار
    void SetCalculatedOnce(bool value) { m_calculatedOnce = value; }
    bool GetCalculatedOnce() const { return m_calculatedOnce; }
    
    // قیمت بسته شدن روزانه برای TH
    void SetDailyClosePriceForTH(double value) { m_dailyClosePriceForTH = value; }
    double GetDailyClosePriceForTH() const { return m_dailyClosePriceForTH; }
    
    // نیاز به ترسیم مجدد سطوح TH
    void SetRedrawTHLevelsNeeded(bool value) { m_redrawTHLevelsNeeded = value; }
    bool GetRedrawTHLevelsNeeded() const { return m_redrawTHLevelsNeeded; }
    
    // وضعیت انتظار برای کلیک قیمت سفارشی
    void SetWaitingForCustomPriceClick(bool value) { m_waitingForCustomPriceClick = value; }
    bool GetWaitingForCustomPriceClick() const { return m_waitingForCustomPriceClick; }
    
    // نام خط افقی قیمت سفارشی
    string GetCustomPriceHorizontalLineName() const { return m_customPriceHorizontalLineName; }
    
    // وضعیت ایجاد خط قیمت سفارشی
    void SetCustomPriceLineCreated(bool value) { m_customPriceLineCreated = value; }
    bool GetCustomPriceLineCreated() const { return m_customPriceLineCreated; }
    
    // قیمت شروع TH سفارشی
    void SetCustomTHStartPrice(double value) 
    { 
        m_customTHStartPrice = value; 
        // ذخیره در متغیر سراسری ترمینال
        GlobalVariableSet("Biotak_CustomTHStartPrice_" + m_symbolName, value);
    }
    double GetCustomTHStartPrice() const { return m_customTHStartPrice; }
    
    // نوع نقطه شروع TH
    void SetTHStartPointType(ENUM_TH_START_POINT_TYPE value) 
    { 
        m_thStartPointType = value; 
        // ذخیره در متغیر سراسری ترمینال
        GlobalVariableSet("Biotak_THStartPointType_" + m_symbolName, (double)value);
    }
    ENUM_TH_START_POINT_TYPE GetTHStartPointType() const { return m_thStartPointType; }
    
    // زمان آخرین کلیک
    void SetLastClickTime(datetime value) { m_lastClickTime = value; }
    datetime GetLastClickTime() const { return m_lastClickTime; }
    
    // بازیابی متغیرهای سراسری از ترمینال
    bool LoadGlobalVariables()
    {
        bool result = true;
        
        // بررسی و بازیابی قیمت شروع TH سفارشی
        if(GlobalVariableCheck("Biotak_CustomTHStartPrice_" + m_symbolName)) {
            m_customTHStartPrice = GlobalVariableGet("Biotak_CustomTHStartPrice_" + m_symbolName);
        } else {
            result = false;
        }
        
        // بررسی و بازیابی نوع نقطه شروع TH
        if(GlobalVariableCheck("Biotak_THStartPointType_" + m_symbolName)) {
            m_thStartPointType = (ENUM_TH_START_POINT_TYPE)(int)GlobalVariableGet("Biotak_THStartPointType_" + m_symbolName);
        } else {
            result = false;
        }
        
        // بررسی و بازیابی وضعیت مخفی بودن
        string gvar_name = "Biotak_isHidden_" + IntegerToString(ChartID());
        if(GlobalVariableCheck(gvar_name)) {
            m_isHidden = (bool)GlobalVariableGet(gvar_name);
        } else {
            result = false;
        }
        
        return result;
    }
    
    // ذخیره متغیرهای سراسری در ترمینال
    void SaveGlobalVariables()
    {
        // ذخیره قیمت شروع TH سفارشی
        GlobalVariableSet("Biotak_CustomTHStartPrice_" + m_symbolName, m_customTHStartPrice);
        
        // ذخیره نوع نقطه شروع TH
        GlobalVariableSet("Biotak_THStartPointType_" + m_symbolName, (double)m_thStartPointType);
        
        // ذخیره وضعیت مخفی بودن
        string gvar_name = "Biotak_isHidden_" + IntegerToString(ChartID());
        GlobalVariableSet(gvar_name, (double)m_isHidden);
    }
    
    // حذف متغیرهای سراسری از ترمینال
    void DeleteGlobalVariables()
    {
        // حذف قیمت شروع TH سفارشی
        if(GlobalVariableCheck("Biotak_CustomTHStartPrice_" + m_symbolName)) {
            GlobalVariableDel("Biotak_CustomTHStartPrice_" + m_symbolName);
        }
        
        // حذف نوع نقطه شروع TH
        if(GlobalVariableCheck("Biotak_THStartPointType_" + m_symbolName)) {
            GlobalVariableDel("Biotak_THStartPointType_" + m_symbolName);
        }
        
        // حذف وضعیت مخفی بودن
        string gvar_name = "Biotak_isHidden_" + IntegerToString(ChartID());
        if(GlobalVariableCheck(gvar_name)) {
            GlobalVariableDel(gvar_name);
        }
    }
    
    // پاکسازی آبجکت‌های قیمت سفارشی
    void CleanupCustomPriceObjects(bool resetGlobalVars = false, bool forceDelete = false)
    {
        // حذف خط افقی در صورت نیاز
        if(m_waitingForCustomPriceClick || forceDelete) {
            ObjectDelete(0, m_customPriceHorizontalLineName);
            m_customPriceLineCreated = false;
        }
        
        m_waitingForCustomPriceClick = false;
        
        // اگر resetGlobalVars درست باشد، متغیرهای سراسری را نیز بازنشانی کنید
        if(resetGlobalVars) {
            DeleteGlobalVariables();
            m_customTHStartPrice = 0.0;
            m_thStartPointType = TH_START_POINT_MIDPOINT;
        }
    }
};

// نمونه سراسری از کلاس مدیریت متغیرهای سراسری
CGlobalVariablesManager g_globalVarsManager;

//+------------------------------------------------------------------+
//| Delete custom price global variables for a symbol               |
//| این تابع برای استفاده در کد procedural فعلی طراحی شده است      |
//+------------------------------------------------------------------+
void DeleteCustomPriceGlobalVariables(const string symbolName) {
    if (GlobalVariableCheck("Biotak_CustomTHStartPrice_" + symbolName)) {
        GlobalVariableDel("Biotak_CustomTHStartPrice_" + symbolName);
    }
    if (GlobalVariableCheck("Biotak_THStartPointType_" + symbolName)) {
        GlobalVariableDel("Biotak_THStartPointType_" + symbolName);
    }
}
