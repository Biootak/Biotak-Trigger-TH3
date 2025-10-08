//+------------------------------------------------------------------+
//|                                            ObjectManager.mqh |
//+------------------------------------------------------------------+
// ⚠️ WARNING: THIS FILE IS NOT CURRENTLY USED IN THE ACTIVE INDICATOR
// This is an OOP-based object manager that was created but never integrated.
// The active code uses ObjectFunctions.mqh (procedural version).
// DO NOT include this file unless you are migrating to OOP architecture.
// See README.txt for details.
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "1.0"
#property strict

// کلاس مدیریت آبجکت‌های نمودار برای بهبود کارایی و امنیت
class CObjectManager
{
private:
    // متغیرهای داخلی
    string m_objectPrefix;
    int m_maxTHLevelsAbove;
    int m_maxTHLevelsBelow;
    
    // آرایه‌های نام آبجکت‌ها برای مدیریت بهتر
    string m_createdObjects[];
    
public:
    // سازنده
    CObjectManager()
    {
        m_objectPrefix = "";
        m_maxTHLevelsAbove = 0;
        m_maxTHLevelsBelow = 0;
        ArrayResize(m_createdObjects, 0);
    }
    
    // مخرب
    ~CObjectManager()
    {
        // پاکسازی منابع در صورت نیاز
    }
    
    // تنظیم پارامترهای مدیریت آبجکت
    void SetObjectParameters(const string objectPrefix, int maxTHLevelsAbove, int maxTHLevelsBelow)
    {
        m_objectPrefix = objectPrefix;
        m_maxTHLevelsAbove = maxTHLevelsAbove;
        m_maxTHLevelsBelow = maxTHLevelsBelow;
    }
    
    // ایجاد خط افقی
    bool CreateHLine(const string name, const double price, const color lineColor, 
                     const ENUM_LINE_STYLE lineStyle, const int lineWidth, 
                     const string tooltip = "", const bool selectable = false)
    {
        // بررسی اعتبار پارامترهای ورودی
        if(name == "" || price <= 0) {
            Print("CreateHLine: Invalid parameters - name: ", name, ", price: ", price);
            return false;
        }
        
        // حذف آبجکت قبلی با همین نام در صورت وجود
        ObjectDelete(0, name);
        
        // ایجاد خط افقی جدید
        if(!ObjectCreate(0, name, OBJ_HLINE, 0, 0, price)) {
            Print("CreateHLine: Failed to create horizontal line. Error: ", GetLastError());
            return false;
        }
        
        // تنظیم خصوصیات خط
        ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
        ObjectSetInteger(0, name, OBJPROP_STYLE, lineStyle);
        ObjectSetInteger(0, name, OBJPROP_WIDTH, lineWidth);
        ObjectSetInteger(0, name, OBJPROP_BACK, true);
        ObjectSetInteger(0, name, OBJPROP_SELECTABLE, selectable);
        
        // تنظیم راهنمای ابزار در صورت وجود
        if(tooltip != "") {
            ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
        }
        
        // اضافه کردن نام آبجکت به لیست آبجکت‌های ایجاد شده
        AddObjectToList(name);
        
        return true;
    }
    
    // ایجاد خط عمودی
    bool CreateVLine(const string name, const datetime time, const color lineColor, 
                     const ENUM_LINE_STYLE lineStyle, const int lineWidth, 
                     const string tooltip = "", const bool selectable = false)
    {
        // بررسی اعتبار پارامترهای ورودی
        if(name == "" || time <= 0) {
            Print("CreateVLine: Invalid parameters - name: ", name, ", time: ", time);
            return false;
        }
        
        // حذف آبجکت قبلی با همین نام در صورت وجود
        ObjectDelete(0, name);
        
        // ایجاد خط عمودی جدید
        if(!ObjectCreate(0, name, OBJ_VLINE, 0, time, 0)) {
            Print("CreateVLine: Failed to create vertical line. Error: ", GetLastError());
            return false;
        }
        
        // تنظیم خصوصیات خط
        ObjectSetInteger(0, name, OBJPROP_COLOR, lineColor);
        ObjectSetInteger(0, name, OBJPROP_STYLE, lineStyle);
        ObjectSetInteger(0, name, OBJPROP_WIDTH, lineWidth);
        ObjectSetInteger(0, name, OBJPROP_BACK, true);
        ObjectSetInteger(0, name, OBJPROP_SELECTABLE, selectable);
        
        // تنظیم راهنمای ابزار در صورت وجود
        if(tooltip != "") {
            ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
        }
        
        // اضافه کردن نام آبجکت به لیست آبجکت‌های ایجاد شده
        AddObjectToList(name);
        
        return true;
    }
    
    // ایجاد برچسب متنی
    bool CreateLabel(const string name, const string text, const int x, const int y, 
                     const color textColor, const string fontName, const int fontSize, 
                     const bool fontBold = false, const int corner = CORNER_LEFT_UPPER)
    {
        // بررسی اعتبار پارامترهای ورودی
        if(name == "" || text == "") {
            Print("CreateLabel: Invalid parameters - name: ", name, ", text: ", text);
            return false;
        }
        
        // حذف آبجکت قبلی با همین نام در صورت وجود
        ObjectDelete(0, name);
        
        // ایجاد برچسب متنی جدید
        if(!ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0)) {
            Print("CreateLabel: Failed to create label. Error: ", GetLastError());
            return false;
        }
        
        // تنظیم خصوصیات برچسب
        ObjectSetString(0, name, OBJPROP_TEXT, text);
        ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
        ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
        ObjectSetInteger(0, name, OBJPROP_COLOR, textColor);
        ObjectSetString(0, name, OBJPROP_FONT, fontName);
        ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
        ObjectSetInteger(0, name, OBJPROP_CORNER, corner);
        ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
        
        // تنظیم سبک متن در صورت نیاز به ضخیم بودن
        if(fontBold) {
            ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
            // استفاده از فونت ضخیم به جای تنظیم خاصیت ضخیم
            ObjectSetString(0, name, OBJPROP_FONT, fontName + " Bold");
        }
        
        // اضافه کردن نام آبجکت به لیست آبجکت‌های ایجاد شده
        AddObjectToList(name);
        
        return true;
    }
    
    // ایجاد سطوح TH
    bool CreateTHLevels(const double startPrice, const double thValue, 
                       const color triggerColor, const ENUM_LINE_STYLE triggerStyle, 
                       const int triggerWidth, const color labelColor)
    {
        // بررسی اعتبار پارامترهای ورودی
        if(startPrice <= 0 || thValue <= 0) {
            Print("CreateTHLevels: Invalid parameters - startPrice: ", startPrice, ", thValue: ", thValue);
            return false;
        }
        
        // ایجاد سطح میانی
        string midLineName = m_objectPrefix + "TH_Level_Mid";
        if(!CreateHLine(midLineName, startPrice, triggerColor, triggerStyle, triggerWidth, "TH Midpoint")) {
            return false;
        }
        
        // ایجاد برچسب برای سطح میانی
        string midLabelName = m_objectPrefix + "TH_Label_Mid";
        if(!CreateLabel(midLabelName, "TH Mid: " + DoubleToString(startPrice, Digits), 10, 20, labelColor, "Arial", 8, true)) {
            return false;
        }
        
        // ایجاد سطوح بالا
        double currentLevelAbove = startPrice;
        for(int i = 1; i <= m_maxTHLevelsAbove; i++) {
            currentLevelAbove += thValue;
            
            // ایجاد خط سطح
            string levelNameAbove = m_objectPrefix + "TH_Level_TriggerTH_Up_" + IntegerToString(i);
            if(!CreateHLine(levelNameAbove, currentLevelAbove, triggerColor, triggerStyle, triggerWidth, "TH Level Above " + IntegerToString(i))) {
                return false;
            }
            
            // ایجاد برچسب برای سطح
            string labelNameAbove = m_objectPrefix + "TH_Label_Up_" + IntegerToString(i);
            if(!CreateLabel(labelNameAbove, "TH+" + IntegerToString(i) + ": " + DoubleToString(currentLevelAbove, Digits), 10, 20 + i * 15, labelColor, "Arial", 8, true)) {
                return false;
            }
        }
        
        // ایجاد سطوح پایین
        double currentLevelBelow = startPrice;
        for(int i = 1; i <= m_maxTHLevelsBelow; i++) {
            currentLevelBelow -= thValue;
            
            // ایجاد خط سطح
            string levelNameBelow = m_objectPrefix + "TH_Level_TriggerTH_Down_" + IntegerToString(i);
            if(!CreateHLine(levelNameBelow, currentLevelBelow, triggerColor, triggerStyle, triggerWidth, "TH Level Below " + IntegerToString(i))) {
                return false;
            }
            
            // ایجاد برچسب برای سطح
            string labelNameBelow = m_objectPrefix + "TH_Label_Down_" + IntegerToString(i);
            if(!CreateLabel(labelNameBelow, "TH-" + IntegerToString(i) + ": " + DoubleToString(currentLevelBelow, Digits), 10, 20 + (m_maxTHLevelsAbove + i) * 15, labelColor, "Arial", 8, true)) {
                return false;
            }
        }
        
        return true;
    }
    
    // اضافه کردن نام آبجکت به لیست
    void AddObjectToList(const string name)
    {
        int size = ArraySize(m_createdObjects);
        ArrayResize(m_createdObjects, size + 1);
        m_createdObjects[size] = name;
    }
    
    // حذف همه آبجکت‌های ایجاد شده
    void DeleteAllObjects()
    {
        int size = ArraySize(m_createdObjects);
        for(int i = 0; i < size; i++) {
            ObjectDelete(0, m_createdObjects[i]);
        }
        
        // بازنشانی لیست آبجکت‌ها
        ArrayResize(m_createdObjects, 0);
    }
    
    // حذف آبجکت‌های TH
    void DeleteTHObjects()
    {
        // حذف سطح میانی
        ObjectDelete(0, m_objectPrefix + "TH_Level_Mid");
        ObjectDelete(0, m_objectPrefix + "TH_Label_Mid");
        
        // حذف سطوح بالا
        for(int i = 1; i <= m_maxTHLevelsAbove; i++) {
            ObjectDelete(0, m_objectPrefix + "TH_Level_TriggerTH_Up_" + IntegerToString(i));
            ObjectDelete(0, m_objectPrefix + "TH_Label_Up_" + IntegerToString(i));
        }
        
        // حذف سطوح پایین
        for(int i = 1; i <= m_maxTHLevelsBelow; i++) {
            ObjectDelete(0, m_objectPrefix + "TH_Level_TriggerTH_Down_" + IntegerToString(i));
            ObjectDelete(0, m_objectPrefix + "TH_Label_Down_" + IntegerToString(i));
        }
        
        // به‌روزرسانی لیست آبجکت‌ها
        UpdateObjectList();
    }
    
    // به‌روزرسانی لیست آبجکت‌ها
    void UpdateObjectList()
    {
        // بازنشانی لیست
        ArrayResize(m_createdObjects, 0);
        
        // جستجوی آبجکت‌های موجود با پیشوند مشخص شده
        for(int i = 0; i < ObjectsTotal(0, 0, -1); i++) {
            string name = ObjectName(0, i);
            if(StringFind(name, m_objectPrefix) == 0) {
                AddObjectToList(name);
            }
        }
    }
    
    // مخفی/نمایش آبجکت‌ها
    void ToggleObjectsVisibility(bool isHidden)
    {
        int size = ArraySize(m_createdObjects);
        for(int i = 0; i < size; i++) {
            ObjectSetInteger(0, m_createdObjects[i], OBJPROP_TIMEFRAMES, isHidden ? OBJ_NO_PERIODS : OBJ_ALL_PERIODS);
        }
    }
};

// نمونه سراسری از کلاس مدیریت آبجکت‌ها
CObjectManager g_objectManager;