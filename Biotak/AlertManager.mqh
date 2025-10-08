//+------------------------------------------------------------------+
//|                                             AlertManager.mqh |
//+------------------------------------------------------------------+
// ⚠️ WARNING: THIS FILE IS NOT CURRENTLY USED IN THE ACTIVE INDICATOR
// This is an OOP-based alert manager that was created but never integrated.
// The active code uses AlertFunctions.mqh (procedural version).
// DO NOT include this file unless you are migrating to OOP architecture.
// See README.txt for details.
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "1.0"
#property strict

// کلاس مدیریت هشدارها برای بهبود عملکرد و امنیت
class CAlertManager
{
private:
    // متغیرهای داخلی
    bool m_enableHighLowAlerts;
    bool m_enableTHAlerts;
    bool m_enableEmailAlerts;
    bool m_enablePushNotifications;
    string m_alertSoundFile;
    
    // آرایه‌های ذخیره سطوح هشدار فعال شده
    double m_triggeredHighLevels[];
    double m_triggeredLowLevels[];
    double m_triggeredTHLevelsAbove[];
    double m_triggeredTHLevelsBelow[];
    bool m_triggeredMidpoint;
    
    // زمان آخرین هشدار برای جلوگیری از هشدارهای تکراری
    datetime m_lastAlertTime;
    int m_alertCooldownSeconds;
    
public:
    // سازنده
    CAlertManager()
    {
        m_enableHighLowAlerts = false;
        m_enableTHAlerts = false;
        m_enableEmailAlerts = false;
        m_enablePushNotifications = false;
        m_alertSoundFile = "alert.wav";
        m_lastAlertTime = 0;
        m_alertCooldownSeconds = 60; // زمان انتظار بین هشدارها (ثانیه)
        m_triggeredMidpoint = false;
        
        // مقداردهی اولیه آرایه‌ها
        ArrayResize(m_triggeredHighLevels, 0);
        ArrayResize(m_triggeredLowLevels, 0);
        ArrayResize(m_triggeredTHLevelsAbove, 0);
        ArrayResize(m_triggeredTHLevelsBelow, 0);
    }
    
    // مخرب
    ~CAlertManager()
    {
        // پاکسازی منابع در صورت نیاز
    }
    
    // تنظیم پارامترهای هشدار
    void SetAlertParameters(bool enableHighLowAlerts, bool enableTHAlerts, 
                           bool enableEmailAlerts, bool enablePushNotifications,
                           string alertSoundFile, int alertCooldownSeconds)
    {
        m_enableHighLowAlerts = enableHighLowAlerts;
        m_enableTHAlerts = enableTHAlerts;
        m_enableEmailAlerts = enableEmailAlerts;
        m_enablePushNotifications = enablePushNotifications;
        m_alertSoundFile = alertSoundFile;
        m_alertCooldownSeconds = alertCooldownSeconds;
    }
    
    // بررسی و ارسال هشدارها
    void CheckAlerts(const string objectPrefix, double currentPrice, double highestHigh, double lowestLow)
    {
        // بررسی اعتبار پارامترهای ورودی
        if(objectPrefix == "" || currentPrice <= 0) {
            Print("CheckAlerts: Invalid parameters - objectPrefix: ", objectPrefix, ", currentPrice: ", currentPrice);
            return;
        }
        
        // بررسی زمان انتظار بین هشدارها
        datetime currentTime = TimeCurrent();
        if(currentTime - m_lastAlertTime < m_alertCooldownSeconds) {
            return; // هنوز زمان کافی از هشدار قبلی نگذشته است
        }
        
        bool alertTriggered = false;
        string alertMessage = "";
        
        // هشدارهای سطوح بالا/پایین تاریخی
        if(m_enableHighLowAlerts) {
            // بررسی سطح بالای تاریخی
            if(currentPrice >= highestHigh && !IsLevelAlreadyTriggered(m_triggeredHighLevels, highestHigh)) {
                alertMessage = "Price reached Historical High Level: " + DoubleToString(highestHigh, Digits);
                AddTriggeredLevel(m_triggeredHighLevels, highestHigh);
                alertTriggered = true;
            }
            
            // بررسی سطح پایین تاریخی
            if(currentPrice <= lowestLow && !IsLevelAlreadyTriggered(m_triggeredLowLevels, lowestLow)) {
                if(alertTriggered) alertMessage += "\n";
                alertMessage += "Price reached Historical Low Level: " + DoubleToString(lowestLow, Digits);
                AddTriggeredLevel(m_triggeredLowLevels, lowestLow);
                alertTriggered = true;
            }
        }
        
        // هشدارهای سطوح TH
        if(m_enableTHAlerts) {
            string prefix = objectPrefix + "TH_Level_";
            
            // بررسی سطح میانی
            string lineNameMid = prefix + "Mid";
            if(ObjectFind(0, lineNameMid) >= 0) {
                double midpointLevel = ObjectGetDouble(0, lineNameMid, OBJPROP_PRICE1);
                if(midpointLevel != EMPTY_VALUE && MathAbs(currentPrice - midpointLevel) < Point && !m_triggeredMidpoint) {
                    if(alertTriggered) alertMessage += "\n";
                    alertMessage += "Price reached Trigger TH Midpoint Level: " + DoubleToString(midpointLevel, Digits);
                    m_triggeredMidpoint = true;
                    alertTriggered = true;
                }
            }
            
            // بررسی سطوح TH بالا و پایین
            CheckTHLevels(prefix, currentPrice, alertMessage, alertTriggered);
        }
        
        // ارسال هشدار در صورت وجود
        if(alertTriggered) {
            // ذخیره زمان آخرین هشدار
            m_lastAlertTime = currentTime;
            
            // پخش صدای هشدار
            PlaySound(m_alertSoundFile);
            
            // نمایش هشدار در نمودار
            Alert(alertMessage);
            
            // ارسال ایمیل در صورت فعال بودن
            if(m_enableEmailAlerts) {
                SendMail("Biotak Trigger TH3 Alert", alertMessage);
            }
            
            // ارسال اعلان در صورت فعال بودن
            if(m_enablePushNotifications) {
                SendNotification(alertMessage);
            }
        }
    }
    
    // بررسی سطوح TH بالا و پایین
    void CheckTHLevels(const string prefix, double currentPrice, string &alertMessage, bool &alertTriggered)
    {
        // محدودیت تعداد سطوح برای بررسی
        int maxLevelsToCheck = 256;
        
        for(int stepCount = 1; stepCount <= maxLevelsToCheck; stepCount++) {
            // بررسی سطوح بالا
            string lineNameAbove = prefix + "TriggerTH_Up_" + IntegerToString(stepCount);
            if(ObjectFind(0, lineNameAbove) >= 0) {
                double levelAbove = ObjectGetDouble(0, lineNameAbove, OBJPROP_PRICE1);
                if(levelAbove != EMPTY_VALUE && currentPrice >= levelAbove && 
                   !IsLevelAlreadyTriggered(m_triggeredTHLevelsAbove, levelAbove)) {
                    if(alertTriggered) alertMessage += "\n";
                    alertMessage += "Price reached Trigger TH Level Above: " + DoubleToString(levelAbove, Digits);
                    AddTriggeredLevel(m_triggeredTHLevelsAbove, levelAbove);
                    alertTriggered = true;
                }
            } else {
                // اگر آبجکت وجود ندارد، از حلقه خارج شوید
                break;
            }
        }
        
        for(int stepCount = 1; stepCount <= maxLevelsToCheck; stepCount++) {
            // بررسی سطوح پایین
            string lineNameBelow = prefix + "TriggerTH_Down_" + IntegerToString(stepCount);
            if(ObjectFind(0, lineNameBelow) >= 0) {
                double levelBelow = ObjectGetDouble(0, lineNameBelow, OBJPROP_PRICE1);
                if(levelBelow != EMPTY_VALUE && currentPrice <= levelBelow && 
                   !IsLevelAlreadyTriggered(m_triggeredTHLevelsBelow, levelBelow)) {
                    if(alertTriggered) alertMessage += "\n";
                    alertMessage += "Price reached Trigger TH Level Below: " + DoubleToString(levelBelow, Digits);
                    AddTriggeredLevel(m_triggeredTHLevelsBelow, levelBelow);
                    alertTriggered = true;
                }
            } else {
                // اگر آبجکت وجود ندارد، از حلقه خارج شوید
                break;
            }
        }
    }
    
    // بررسی آیا سطح قبلاً فعال شده است
    bool IsLevelAlreadyTriggered(const double &levels[], double level)
    {
        int size = ArraySize(levels);
        for(int i = 0; i < size; i++) {
            if(MathAbs(levels[i] - level) < Point) {
                return true;
            }
        }
        return false;
    }
    
    // اضافه کردن سطح به لیست سطوح فعال شده
    void AddTriggeredLevel(double &levels[], double level)
    {
        int size = ArraySize(levels);
        ArrayResize(levels, size + 1);
        levels[size] = level;
    }
    
    // بازنشانی سطوح فعال شده
    void ResetTriggeredLevels()
    {
        ArrayResize(m_triggeredHighLevels, 0);
        ArrayResize(m_triggeredLowLevels, 0);
        ArrayResize(m_triggeredTHLevelsAbove, 0);
        ArrayResize(m_triggeredTHLevelsBelow, 0);
        m_triggeredMidpoint = false;
    }
};

// نمونه سراسری از کلاس مدیریت هشدارها
CAlertManager g_alertManager;