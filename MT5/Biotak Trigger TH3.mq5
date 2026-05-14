//+------------------------------------------------------------------+
//|                                       Biotak Trigger TH3.mq5     |
//|                        MetaTrader 5 Version                       |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "5.00"
#property strict
#property indicator_chart_window
#property description "Version 5.00 - MT5: Complete Port with Modular Architecture"
#property description "Clean modular design | Security enhanced | Performance optimized"

// ═══════════════════════════════════════════════════════════════════
// BUILD CONFIG - Must be first include!
// برای تغییر مود، فایل BuildConfig.mqh را ویرایش کنید
// ═══════════════════════════════════════════════════════════════════
#include "Biotak\\BuildConfig.mqh"

#include "Biotak\\PropertiesAndInputs.mqh"
#include "Biotak\\ConstantsAndEnums.mqh"
#include "Biotak\\InputValidator.mqh"
#include "Biotak\\GlobalVariables.mqh"

// ═══════════════════════════════════════════════════════════════════
// Security & Performance Enhancements
// ═══════════════════════════════════════════════════════════════════
#include "Biotak\\FloatingPointHelper.mqh"
#include "Biotak\\ObjectCountManager.mqh"
#include "Biotak\\PerformanceOptimizations.mqh"
#include "Biotak\\InputValidationEnhanced.mqh"

#ifdef DEBUG_BUILD
#include "Biotak\\Tests\\SecurityAuditTests.mqh"
#endif

#include "Biotak\\UtilityFunctions.mqh"
#include "Biotak\\TimeframeFunctions.mqh"
#include "Biotak\\FractalTimeframes.mqh"
#include "Biotak\\StandardTimeframes.mqh"
#include "Biotak\\THCalculations.mqh"
#include "Biotak\\ATRCalculations.mqh"
#include "Biotak\\BasePriceManager.mqh"
#include "Biotak\\TH3Tool.mqh"
#include "Biotak\\FrequencyLearning.mqh"
#include "Biotak\\ObjectFunctions.mqh"
#include "Biotak\\ExtendedDrawingFunctions.mqh"
#include "Biotak\\LabelFunctions.mqh"
#include "Biotak\\AlertFunctions.mqh"
#include "Biotak\\HistoricalDataFunctions.mqh"
#include "Biotak\\EventHandlers.mqh"

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
    return OnInitHandler();
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                       |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    OnDeinitHandler(reason);
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
    return OnCalculateHandler(rates_total, prev_calculated, time, open, high, low, close, tick_volume, volume, spread);
}

//+------------------------------------------------------------------+
//| ChartEvent function                                              |
//+------------------------------------------------------------------+
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
  OnChartEventHandler(id,lparam,dparam,sparam);
}

//+------------------------------------------------------------------+
//| Timer function - clears temporary messages                       |
//+------------------------------------------------------------------+
void OnTimer()
{
    // Clear the step mode label after timer fires
    if(ObjectFind(0, g_stepModeLabelName) >= 0) {
        ObjectDelete(0, g_stepModeLabelName);
    }
    // Clear the basis mode label after timer fires
    if(ObjectFind(0, g_basisModeLabelName) >= 0) {
        ObjectDelete(0, g_basisModeLabelName);
    }
    // Clear the factor label after timer fires
    if(ObjectFind(0, g_factorLabelName) >= 0) {
        ObjectDelete(0, g_factorLabelName);
    }
    // Also clear any comment (for backward compatibility)
    Comment("");
    // Kill the timer
    EventKillTimer();
}
