//+------------------------------------------------------------------+
//|                                           Biotak Trigger TH3.mq5 |
//|                                    MT5 Version - Pixel Perfect   |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "3.10"
#property indicator_chart_window
#property description "Version 3.10 - GOLD: Post-Audit - All Critical Issues Fixed"
#property description "Race conditions fixed | Memory leaks eliminated | Buffer overflow prevented"
#property indicator_buffers 0
#property indicator_plots 0

// ═══════════════════════════════════════════════════════════════════
// BUILD CONFIG - Must be first include!
// برای تغییر مود، فایل BuildConfig.mqh را ویرایش کنید
// ═══════════════════════════════════════════════════════════════════
#include "Biotak\BuildConfig.mqh"

// ═══════════════════════════════════════════════════════════════════
// MT5 MIGRATION: Time Series and Array Access Wrappers
// These wrappers provide MT4-compatible access to time series data
// ═══════════════════════════════════════════════════════════════════
#include "Biotak\TimeSeriesWrapper.mqh"
#include "Biotak\ArrayAccessWrapper.mqh"

#include "Biotak\PropertiesAndInputs.mqh"
#include "Biotak\ConstantsAndEnums.mqh"
#include "Biotak\InputValidator.mqh"
#include "Biotak\GlobalVariables.mqh"

// ═══════════════════════════════════════════════════════════════════
// GOLD FIX: Security & Performance Enhancements
// ═══════════════════════════════════════════════════════════════════
#include "Biotak\FloatingPointHelper.mqh"
#include "Biotak\ObjectCountManager.mqh"
#include "Biotak\PerformanceOptimizations.mqh"
#include "Biotak\InputValidationEnhanced.mqh"

#ifdef DEBUG_BUILD
#include "Biotak\Tests\SecurityAuditTests.mqh"
#endif

#include "Biotak\UtilityFunctions.mqh"
#include "Biotak\TimeframeFunctions.mqh"
#include "Biotak\FractalTimeframes.mqh"
#include "Biotak\StandardTimeframes.mqh"
#include "Biotak\THCalculations.mqh"
#include "Biotak\ATRCalculations.mqh"
#include "Biotak\BasePriceManager.mqh"
#include "Biotak\TH3Tool.mqh"
#include "Biotak\FrequencyLearning.mqh"
#include "Biotak\ObjectFunctions.mqh"
#include "Biotak\ExtendedDrawingFunctions.mqh"
#include "Biotak\LabelFunctions.mqh"
#include "Biotak\AlertFunctions.mqh"
#include "Biotak\HistoricalDataFunctions.mqh"
#include "Biotak\EventHandlers.mqh"

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
    // MT5 MIGRATION: Initialize time series cache
    InitTimeSeriesCache();
    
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
                const long &real_volume[],
                const int &spread[])
{
    // CRITICAL: Set arrays as series to match MT4 indexing
    // MT4: Index 0 = most recent bar, Index n-1 = oldest bar
    // MT5: Must explicitly set arrays as series to achieve same indexing
    ArraySetAsSeries(time, true);
    ArraySetAsSeries(open, true);
    ArraySetAsSeries(high, true);
    ArraySetAsSeries(low, true);
    ArraySetAsSeries(close, true);
    ArraySetAsSeries(tick_volume, true);
    ArraySetAsSeries(real_volume, true);
    ArraySetAsSeries(spread, true);
    
    // Initialize global arrays for MT4-style access
    // This populates g_Time, g_Open, g_High, g_Low, g_Close, g_Volume, g_Bars
    InitializeGlobalArrays(rates_total, time, open, high, low, close, tick_volume);
    
    // Call existing MT4 handler logic
    return OnCalculateHandler(rates_total, prev_calculated, time, open, high, low, close, tick_volume, real_volume, spread);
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