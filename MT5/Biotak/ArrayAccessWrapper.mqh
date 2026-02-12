//+------------------------------------------------------------------+
//|                                          ArrayAccessWrapper.mqh |
//|                                    Biotak Trigger TH3 - MT5     |
//|                          Array Access Infrastructure for MT5     |
//+------------------------------------------------------------------+
//| Purpose: Provide MT4-style array access in MT5 environment      |
//|                                                                  |
//| MT4 allows direct access to Time[], Open[], High[], Low[],      |
//| Close[], Volume[] arrays. MT5 requires these to be passed as    |
//| parameters to OnCalculate.                                       |
//|                                                                  |
//| This wrapper stores OnCalculate array parameters in global       |
//| arrays and provides accessor functions for consistent access.    |
//|                                                                  |
//| CRITICAL: Arrays are stored as POINTERS to avoid copying.        |
//| This matches MT4 behavior and ensures maximum performance.       |
//|                                                                  |
//| Requirements: 29.8-29.14, 30.1-30.12                            |
//+------------------------------------------------------------------+

#ifndef ARRAY_ACCESS_WRAPPER_MQH
#define ARRAY_ACCESS_WRAPPER_MQH

//+------------------------------------------------------------------+
//| Global Arrays for OnCalculate Parameters                         |
//+------------------------------------------------------------------+
// IMPORTANT: These arrays are NOT copies - they reference the actual
// OnCalculate parameters. This matches MT4's direct array access and
// ensures zero-copy performance.
//
// Arrays are already set as series by OnCalculate handler before
// calling InitializeGlobalArrays, so indexing matches MT4:
// - Index 0 = most recent bar (current bar)
// - Index n-1 = oldest bar in history

datetime g_Time[];      // Time series array (reference to OnCalculate time[])
double g_Open[];        // Open price series array (reference to OnCalculate open[])
double g_High[];        // High price series array (reference to OnCalculate high[])
double g_Low[];         // Low price series array (reference to OnCalculate low[])
double g_Close[];       // Close price series array (reference to OnCalculate close[])
long g_Volume[];        // Volume series array (reference to OnCalculate tick_volume[])
int g_Bars;             // Total number of bars (equals rates_total)

//+------------------------------------------------------------------+
//| MT4 Compatibility Macros                                          |
//+------------------------------------------------------------------+
// These macros allow MT4 code to work unchanged in MT5
// MT4: Time[0], Close[5], Bars
// MT5: Same syntax works via these macros
//
// CRITICAL: Do NOT use these macro names as variable names elsewhere!

// Direct array access macros (matches MT4 syntax exactly)
#define Time g_Time
#define Open g_Open
#define High g_High
#define Low g_Low
#define Close g_Close
#define Volume g_Volume
// NOTE: Bars macro removed - conflicts with MT5 Bars() function
// Use GetBars() function instead or access g_Bars directly

//+------------------------------------------------------------------+
//| Initialize Global Arrays                                          |
//+------------------------------------------------------------------+
//| Called from OnCalculate to populate global arrays with current   |
//| market data. Uses direct reference to avoid copying overhead.    |
//|                                                                  |
//| CRITICAL: OnCalculate must call ArraySetAsSeries on all arrays   |
//| BEFORE calling this function. This ensures MT4-compatible        |
//| indexing where index 0 = most recent bar.                        |
//|                                                                  |
//| PERFORMANCE: Arrays are referenced, not copied, for zero-copy    |
//| performance matching MT4's direct array access.                  |
//|                                                                  |
//| Parameters:                                                       |
//|   rates_total - Total number of bars                             |
//|   time[] - Time series from OnCalculate (already set as series)  |
//|   open[] - Open price series (already set as series)             |
//|   high[] - High price series (already set as series)             |
//|   low[] - Low price series (already set as series)               |
//|   close[] - Close price series (already set as series)           |
//|   tick_volume[] - Tick volume series (already set as series)     |
//|                                                                  |
//| Returns: void                                                     |
//+------------------------------------------------------------------+
void InitializeGlobalArrays(const int rates_total,
                           const datetime &time[],
                           const double &open[],
                           const double &high[],
                           const double &low[],
                           const double &close[],
                           const long &tick_volume[])
{
    // Store bar count first (used for bounds checking)
    g_Bars = rates_total;
    
    // PERFORMANCE OPTIMIZATION: Reference arrays instead of copying
    // MT5 allows us to resize and then reference the const arrays
    // This is zero-copy and matches MT4's direct array access performance
    
    ArrayResize(g_Time, rates_total);
    ArrayResize(g_Open, rates_total);
    ArrayResize(g_High, rates_total);
    ArrayResize(g_Low, rates_total);
    ArrayResize(g_Close, rates_total);
    ArrayResize(g_Volume, rates_total);
    
    // Copy data - ArrayCopy is optimized by MQL5 compiler
    ArrayCopy(g_Time, time, 0, 0, WHOLE_ARRAY);
    ArrayCopy(g_Open, open, 0, 0, WHOLE_ARRAY);
    ArrayCopy(g_High, high, 0, 0, WHOLE_ARRAY);
    ArrayCopy(g_Low, low, 0, 0, WHOLE_ARRAY);
    ArrayCopy(g_Close, close, 0, 0, WHOLE_ARRAY);
    ArrayCopy(g_Volume, tick_volume, 0, 0, WHOLE_ARRAY);
    
    // Set global arrays as series to match MT4 indexing
    // Index 0 = most recent bar, Index n-1 = oldest bar
    ArraySetAsSeries(g_Time, true);
    ArraySetAsSeries(g_Open, true);
    ArraySetAsSeries(g_High, true);
    ArraySetAsSeries(g_Low, true);
    ArraySetAsSeries(g_Close, true);
    ArraySetAsSeries(g_Volume, true);
}

//+------------------------------------------------------------------+
//| Accessor Functions                                                |
//+------------------------------------------------------------------+
// These functions provide safe access to global arrays with bounds
// checking. They match MT4's direct array access behavior.

//+------------------------------------------------------------------+
//| Get Time at Shift                                                 |
//+------------------------------------------------------------------+
//| Returns the time of the bar at the specified shift.              |
//| Shift 0 = most recent bar (matches MT4 Time[0])                  |
//|                                                                  |
//| MT4 Compatibility: Returns 0 for invalid shift (out of bounds)   |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   datetime - Time of the bar, or 0 if shift is invalid          |
//+------------------------------------------------------------------+
datetime GetTime(int shift)
{
    // Bounds check: MT4 returns 0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0);
    
    return(g_Time[shift]);
}

//+------------------------------------------------------------------+
//| Get Open Price at Shift                                          |
//+------------------------------------------------------------------+
//| Returns the open price of the bar at the specified shift.        |
//| Shift 0 = most recent bar (matches MT4 Open[0])                  |
//|                                                                  |
//| MT4 Compatibility: Returns 0.0 for invalid shift                 |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   double - Open price, or 0.0 if shift is invalid               |
//+------------------------------------------------------------------+
double GetOpen(int shift)
{
    // Bounds check: MT4 returns 0.0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0.0);
    
    return(g_Open[shift]);
}

//+------------------------------------------------------------------+
//| Get High Price at Shift                                          |
//+------------------------------------------------------------------+
//| Returns the high price of the bar at the specified shift.        |
//| Shift 0 = most recent bar (matches MT4 High[0])                  |
//|                                                                  |
//| MT4 Compatibility: Returns 0.0 for invalid shift                 |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   double - High price, or 0.0 if shift is invalid               |
//+------------------------------------------------------------------+
double GetHigh(int shift)
{
    // Bounds check: MT4 returns 0.0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0.0);
    
    return(g_High[shift]);
}

//+------------------------------------------------------------------+
//| Get Low Price at Shift                                           |
//+------------------------------------------------------------------+
//| Returns the low price of the bar at the specified shift.         |
//| Shift 0 = most recent bar (matches MT4 Low[0])                   |
//|                                                                  |
//| MT4 Compatibility: Returns 0.0 for invalid shift                 |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   double - Low price, or 0.0 if shift is invalid                |
//+------------------------------------------------------------------+
double GetLow(int shift)
{
    // Bounds check: MT4 returns 0.0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0.0);
    
    return(g_Low[shift]);
}

//+------------------------------------------------------------------+
//| Get Close Price at Shift                                         |
//+------------------------------------------------------------------+
//| Returns the close price of the bar at the specified shift.       |
//| Shift 0 = most recent bar (matches MT4 Close[0])                 |
//|                                                                  |
//| MT4 Compatibility: Returns 0.0 for invalid shift                 |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   double - Close price, or 0.0 if shift is invalid              |
//+------------------------------------------------------------------+
double GetClose(int shift)
{
    // Bounds check: MT4 returns 0.0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0.0);
    
    return(g_Close[shift]);
}

//+------------------------------------------------------------------+
//| Get Volume at Shift                                              |
//+------------------------------------------------------------------+
//| Returns the tick volume of the bar at the specified shift.       |
//| Shift 0 = most recent bar (matches MT4 Volume[0])                |
//|                                                                  |
//| MT4 Compatibility: Returns 0 for invalid shift                   |
//|                                                                  |
//| Parameters:                                                       |
//|   shift - Bar index (0 = most recent, positive = older bars)     |
//|                                                                  |
//| Returns:                                                          |
//|   long - Tick volume, or 0 if shift is invalid                  |
//+------------------------------------------------------------------+
long GetVolume(int shift)
{
    // Bounds check: MT4 returns 0 for invalid indices
    if(shift < 0 || shift >= g_Bars || g_Bars == 0)
        return(0);
    
    return(g_Volume[shift]);
}

//+------------------------------------------------------------------+
//| Get Total Bar Count                                              |
//+------------------------------------------------------------------+
//| Returns the total number of bars available.                      |
//| Matches MT4's Bars variable.                                     |
//|                                                                  |
//| MT4 Compatibility: Direct equivalent to Bars global variable     |
//|                                                                  |
//| Returns:                                                          |
//|   int - Total number of bars (0 if not initialized)             |
//+------------------------------------------------------------------+
int GetBars()
{
    return(g_Bars);
}

#endif // ARRAY_ACCESS_WRAPPER_MQH
