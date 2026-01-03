//+------------------------------------------------------------------+
//|                                     Biotak Trigger TH3 - DEBUG.mq4 |
//|                                    🔧 DEBUG BUILD - For Development |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property version   "3.05"
#property strict
#property indicator_chart_window
#property description "🔧 DEBUG BUILD - For Development Only"
#property description "Use 'Biotak Trigger TH3.mq4' for Production"

// ═══════════════════════════════════════════════════════════════════
// Force DEBUG mode BEFORE including BuildConfig
// ═══════════════════════════════════════════════════════════════════
#define DEBUG_BUILD

#include "Biotak\BuildConfig.mqh"
#include "Biotak\PropertiesAndInputs.mqh"
#include "Biotak\ConstantsAndEnums.mqh"
#include "Biotak\GlobalVariables.mqh"
#include "Biotak\PerformanceMonitor.mqh"
#include "Biotak\UtilityFunctions.mqh"
#include "Biotak\TimeframeFunctions.mqh"
#include "Biotak\FractalTimeframes.mqh"
#include "Biotak\StandardTimeframes.mqh"
#include "Biotak\THCalculations.mqh"
#include "Biotak\BasePriceManager.mqh"
#include "Biotak\ObjectFunctions.mqh"
#include "Biotak\ExtendedDrawingFunctions.mqh"
#include "Biotak\LabelFunctions.mqh"
#include "Biotak\AlertFunctions.mqh"
#include "Biotak\HistoricalDataFunctions.mqh"
#include "Biotak\EventHandlers.mqh"

//+------------------------------------------------------------------+
int OnInit()
{
    return OnInitHandler();
}

void OnDeinit(const int reason)
{
    OnDeinitHandler(reason);
}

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
    return OnCalculateHandler(rates_total, prev_calculated, time, open, high, low, close, tick_volume, real_volume, spread);
}

void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
    OnChartEventHandler(id, lparam, dparam, sparam);
}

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
    Comment("");
    EventKillTimer();
}
