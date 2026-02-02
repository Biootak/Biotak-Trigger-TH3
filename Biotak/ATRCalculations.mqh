//+------------------------------------------------------------------+
//|                                            ATRCalculations.mqh   |
//|                                                                  |
//| ATR-Based Calculations for Biotak Trigger TH3                   |
//| محاسبات مبتنی بر ATR برای بایوتک تریگر                          |
//|                                                                  |
//| This module implements ATR_BASIS calculation mode matching       |
//| the Java/MotiveWave implementation exactly.                      |
//|                                                                  |
//| Key Features:                                                    |
//| - Weighted ATR calculation (multiple periods with weights)       |
//| - Hybrid ATR (current TF + fractal scaling for others)          |
//| - Batch ATR calculation for performance                          |
//| - Full compatibility with existing TH_BASIS mode                 |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link "@biotak"
#property strict

//+------------------------------------------------------------------+
//| ATR Calculation Constants (matching Java OptimizedCalculations)  |
//| ثابت‌های محاسبه ATR (مطابق با جاوا)                              |
//+------------------------------------------------------------------+

// Default periods for Weighted ATR (matching Java)
// دوره‌های پیش‌فرض برای ATR وزن‌دار
#define ATR_PERIOD_1    5
#define ATR_PERIOD_2    10
#define ATR_PERIOD_3    21
#define ATR_PERIOD_4    66
#define ATR_PERIOD_5    132
#define ATR_PERIOD_6    264

// Weights for each period (matching Java)
// وزن‌ها برای هر دوره
#define ATR_WEIGHT_1    1
#define ATR_WEIGHT_2    1
#define ATR_WEIGHT_3    2
#define ATR_WEIGHT_4    3
#define ATR_WEIGHT_5    5
#define ATR_WEIGHT_6    8

// Total weight = 1+1+2+3+5+8 = 20
#define ATR_TOTAL_WEIGHT 20

//+------------------------------------------------------------------+
//| ATR Cache Structure for Performance                              |
//| ساختار کش ATR برای بهینه‌سازی                                    |
//+------------------------------------------------------------------+
struct ATRCacheEntry {
    double weightedATR;          // Cached weighted ATR value
    datetime lastUpdate;         // Last update time
    int barCount;                // Bar count when cached
    int cachedTimeframe;         // Timeframe when cached (for lock detection)
    bool valid;                  // Is cache valid?
};

// Global ATR cache
static ATRCacheEntry g_atrCache;
static bool g_atrCacheInitialized = false;

//+------------------------------------------------------------------+
//| Initialize ATR Cache                                             |
//+------------------------------------------------------------------+
void InitializeATRCache() {
    g_atrCache.weightedATR = 0.0;
    g_atrCache.lastUpdate = 0;
    g_atrCache.barCount = 0;
    g_atrCache.cachedTimeframe = 0;
    g_atrCache.valid = false;
    g_atrCacheInitialized = true;
}

//+------------------------------------------------------------------+
//| Cleanup ATR Cache (call from OnDeinit)                           |
//+------------------------------------------------------------------+
void CleanupATRCache() {
    g_atrCache.valid = false;
    g_atrCacheInitialized = false;
}

//+------------------------------------------------------------------+
//| Get effective timeframe (respects timeframe lock)                |
//| دریافت تایم‌فریم مؤثر (با احترام به قفل تایم‌فریم)               |
//+------------------------------------------------------------------+
int GetEffectiveTimeframe() {
    // Use locked timeframe if lock is active, otherwise use chart timeframe
    // اگه قفل فعاله از تایم‌فریم قفل شده استفاده کن، وگرنه از تایم‌فریم چارت
    if(g_timeframeLocked && g_lockedPeriod > 0) {
        return g_lockedPeriod;
    }
    return Period();
}

//+------------------------------------------------------------------+
//| Get bar count for effective timeframe                            |
//| دریافت تعداد کندل‌ها برای تایم‌فریم مؤثر                         |
//+------------------------------------------------------------------+
int GetEffectiveBars() {
    int tf = GetEffectiveTimeframe();
    if(tf == Period()) {
        return Bars;
    }
    return iBars(Symbol(), tf);
}

//+------------------------------------------------------------------+
//| Calculate True Range for a single bar                            |
//| محاسبه True Range برای یک کندل                                   |
//|                                                                  |
//| Formula: TR = max(High-Low, |High-PrevClose|, |Low-PrevClose|)  |
//| NOTE: Respects timeframe lock - uses locked TF data if active    |
//+------------------------------------------------------------------+
double CalculateTrueRange(const int barIndex) {
    int tf = GetEffectiveTimeframe();
    int totalBars = GetEffectiveBars();
    
    if(barIndex < 0 || barIndex >= totalBars) return 0.0;
    
    double high, low, prevClose;
    
    // Use iHigh/iLow/iClose/iOpen for timeframe-aware access
    // استفاده از iHigh/iLow/iClose/iOpen برای دسترسی آگاه از تایم‌فریم
    if(tf == Period()) {
        // Current chart timeframe - use direct array access (faster)
        high = High[barIndex];
        low = Low[barIndex];
        
        // For first bar, use Open as previous close
        if(barIndex >= Bars - 1) {
            prevClose = Open[barIndex];
        } else {
            prevClose = Close[barIndex + 1];  // Previous bar's close (MQL4 indexing)
        }
    } else {
        // Locked timeframe - use iHigh/iLow/iClose/iOpen
        high = iHigh(Symbol(), tf, barIndex);
        low = iLow(Symbol(), tf, barIndex);
        
        // For first bar, use Open as previous close
        if(barIndex >= totalBars - 1) {
            prevClose = iOpen(Symbol(), tf, barIndex);
        } else {
            prevClose = iClose(Symbol(), tf, barIndex + 1);  // Previous bar's close
        }
    }
    
    // Validate values
    if(high <= 0 || low <= 0 || prevClose <= 0) return 0.0;
    
    // Calculate True Range components
    double hl = high - low;
    double hc = MathAbs(high - prevClose);
    double lc = MathAbs(low - prevClose);
    
    // Return maximum
    double tr = hl;
    if(hc > tr) tr = hc;
    if(lc > tr) tr = lc;
    
    return tr;
}

//+------------------------------------------------------------------+
//| Calculate Simple ATR for a given period                          |
//| محاسبه ATR ساده برای یک دوره مشخص                                |
//|                                                                  |
//| Matches Java: OptimizedCalculations.calculateATROptimized()      |
//| NOTE: Respects timeframe lock - uses GetEffectiveBars()          |
//+------------------------------------------------------------------+
double CalculateSimpleATR(const int period) {
    if(period <= 0) return 0.0;
    
    // Use GetEffectiveBars() to respect timeframe lock
    // استفاده از GetEffectiveBars() برای احترام به قفل تایم‌فریم
    int barsAvailable = GetEffectiveBars();
    if(barsAvailable <= period) return 0.0;
    
    double sumTR = 0.0;
    int validBars = 0;
    
    // Calculate ATR from most recent bars (index 0 = current bar)
    for(int i = 0; i < period && i < barsAvailable; i++) {
        double tr = CalculateTrueRange(i);
        if(tr > 0) {
            sumTR += tr;
            validBars++;
        }
    }
    
    return (validBars > 0) ? (sumTR / validBars) : 0.0;
}

//+------------------------------------------------------------------+
//| Batch ATR Calculation for Multiple Periods                       |
//| محاسبه دسته‌ای ATR برای چند دوره                                 |
//|                                                                  |
//| OPTIMIZATION: Calculates TR once and reuses for all periods      |
//| Matches Java: OptimizedCalculations.calculateATRBatch()          |
//| NOTE: Respects timeframe lock - uses GetEffectiveBars()          |
//+------------------------------------------------------------------+
void CalculateATRBatch(double &results[]) {
    // Initialize results array
    ArrayResize(results, 6);
    ArrayInitialize(results, 0.0);
    
    // Use GetEffectiveBars() to respect timeframe lock
    // استفاده از GetEffectiveBars() برای احترام به قفل تایم‌فریم
    int barsAvailable = GetEffectiveBars();
    if(barsAvailable <= ATR_PERIOD_6) {
        // Not enough data - calculate what we can
        results[0] = CalculateSimpleATR(ATR_PERIOD_1);
        results[1] = CalculateSimpleATR(ATR_PERIOD_2);
        results[2] = CalculateSimpleATR(ATR_PERIOD_3);
        results[3] = CalculateSimpleATR(ATR_PERIOD_4);
        results[4] = CalculateSimpleATR(ATR_PERIOD_5);
        results[5] = CalculateSimpleATR(ATR_PERIOD_6);
        return;
    }
    
    // Pre-calculate True Range for all bars we need
    int maxPeriod = ATR_PERIOD_6;
    double trValues[];
    ArrayResize(trValues, maxPeriod);
    
    for(int i = 0; i < maxPeriod; i++) {
        trValues[i] = CalculateTrueRange(i);
    }
    
    // Calculate ATR for each period using pre-computed TR values
    int periods[] = {ATR_PERIOD_1, ATR_PERIOD_2, ATR_PERIOD_3, 
                     ATR_PERIOD_4, ATR_PERIOD_5, ATR_PERIOD_6};
    
    for(int p = 0; p < 6; p++) {
        int period = periods[p];
        double sum = 0.0;
        int count = 0;
        
        for(int i = 0; i < period && i < maxPeriod; i++) {
            if(trValues[i] > 0) {
                sum += trValues[i];
                count++;
            }
        }
        
        results[p] = (count > 0) ? (sum / count) : 0.0;
    }
    
    // Free array
    ArrayFree(trValues);
}


//+------------------------------------------------------------------+
//| Calculate Weighted ATR                                           |
//| محاسبه ATR وزن‌دار                                                |
//|                                                                  |
//| Formula (matching Java OptimizedCalculations.calculateWeightedATR): |
//| ATR = (ATR₅×1 + ATR₁₀×1 + ATR₂₁×2 + ATR₆₆×3 + ATR₁₃₂×5 + ATR₂₆₄×8) / 20 |
//|                                                                  |
//| This provides a more stable ATR value by combining multiple      |
//| periods with different weights.                                  |
//| NOTE: Respects timeframe lock - invalidates cache on TF change   |
//+------------------------------------------------------------------+
double CalculateWeightedATR() {
    // Get effective timeframe (respects lock)
    int effectiveTF = GetEffectiveTimeframe();
    int effectiveBars = GetEffectiveBars();
    
    // Check cache first
    if(g_atrCacheInitialized && g_atrCache.valid) {
        // Cache is valid if:
        // 1. Bar count hasn't changed significantly
        // 2. Less than 30 seconds since last update
        // 3. Timeframe hasn't changed (important for lock detection)
        datetime currentTime = TimeCurrent();
        
        if(MathAbs(effectiveBars - g_atrCache.barCount) <= 1 && 
           (currentTime - g_atrCache.lastUpdate) < 30 &&
           g_atrCache.cachedTimeframe == effectiveTF) {
            return g_atrCache.weightedATR;
        }
    }
    
    // Initialize cache if needed
    if(!g_atrCacheInitialized) {
        InitializeATRCache();
    }
    
    // Calculate ATR for all periods in batch
    double atrValues[];
    CalculateATRBatch(atrValues);
    
    // CRITICAL FIX: Validate array size before access
    if(ArraySize(atrValues) < 6) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("❌ CalculateWeightedATR: ATR batch calculation failed, array size=", ArraySize(atrValues));
        #endif
        return 0;
    }
    
    // Calculate weighted sum
    double weightedSum = 0.0;
    int totalWeight = 0;
    
    int weights[] = {ATR_WEIGHT_1, ATR_WEIGHT_2, ATR_WEIGHT_3, 
                     ATR_WEIGHT_4, ATR_WEIGHT_5, ATR_WEIGHT_6};
    
    for(int i = 0; i < 6; i++) {
        if(atrValues[i] > 0) {
            weightedSum += atrValues[i] * weights[i];
            totalWeight += weights[i];
        }
    }
    
    double result = (totalWeight > 0) ? (weightedSum / totalWeight) : 0.0;
    
    // Update cache (including timeframe for lock detection)
    g_atrCache.weightedATR = result;
    g_atrCache.lastUpdate = TimeCurrent();
    g_atrCache.barCount = effectiveBars;
    g_atrCache.cachedTimeframe = effectiveTF;
    g_atrCache.valid = true;
    
    #ifdef ENABLE_DEBUG_LOGS
    static datetime s_lastATRLog = 0;
    if(TimeCurrent() - s_lastATRLog > 300) {  // Log every 5 minutes
        Print("========== WEIGHTED ATR CALCULATION ==========");
        Print("ATR₅: ", DoubleToString(atrValues[0], Digits));
        Print("ATR₁₀: ", DoubleToString(atrValues[1], Digits));
        Print("ATR₂₁: ", DoubleToString(atrValues[2], Digits));
        Print("ATR₆₆: ", DoubleToString(atrValues[3], Digits));
        Print("ATR₁₃₂: ", DoubleToString(atrValues[4], Digits));
        Print("ATR₂₆₄: ", DoubleToString(atrValues[5], Digits));
        Print("Weighted ATR: ", DoubleToString(result, Digits));
        Print("==============================================");
        s_lastATRLog = TimeCurrent();
    }
    #endif
    
    // Free array AFTER debug logging
    ArrayFree(atrValues);
    
    return result;
}

//+------------------------------------------------------------------+
//| Calculate Hybrid ATR for Target Timeframe                        |
//| محاسبه ATR ترکیبی برای تایم‌فریم هدف                             |
//|                                                                  |
//| Uses Weighted ATR for current timeframe and scales using         |
//| fractal relationship for other timeframes.                       |
//|                                                                  |
//| Formula (matching Java OptimizedCalculations.calculateHybridATR): |
//| ATR_target = ATR_current × √(target_minutes / current_minutes)   |
//+------------------------------------------------------------------+
double CalculateHybridATR(const int currentMinutes, const int targetMinutes) {
    if(currentMinutes <= 0 || targetMinutes <= 0) return 0.0;
    
    // Calculate weighted ATR for current timeframe
    double currentATR = CalculateWeightedATR();
    
    if(currentATR <= 0) return 0.0;
    
    // If same timeframe, return current ATR
    if(currentMinutes == targetMinutes) {
        return currentATR;
    }
    
    // Scale using fractal relationship: ATR scales with √(timeframe ratio)
    // ATR_target = ATR_current × √(target_minutes / current_minutes)
    double ratio = MathSqrt((double)targetMinutes / (double)currentMinutes);
    
    return currentATR * ratio;
}

//+------------------------------------------------------------------+
//| Get Current Timeframe in Minutes                                 |
//| دریافت تایم‌فریم فعلی به دقیقه                                   |
//+------------------------------------------------------------------+
int GetCurrentTimeframeMinutes() {
    int period = Period();
    
    switch(period) {
        case PERIOD_M1:  return 1;
        case PERIOD_M5:  return 5;
        case PERIOD_M15: return 15;
        case PERIOD_M30: return 30;
        case PERIOD_H1:  return 60;
        case PERIOD_H4:  return 240;
        case PERIOD_D1:  return 1440;
        case PERIOD_W1:  return 10080;
        case PERIOD_MN1: return 43200;
        default:         return period;  // For custom timeframes
    }
}

//+------------------------------------------------------------------+
//| Calculate ATR-Based Step Value                                   |
//| محاسبه مقدار Step بر اساس ATR                                    |
//|                                                                  |
//| This replaces TH calculation when ATR_BASIS is selected.         |
//| Returns step value in PRICE units (same as TH).                  |
//+------------------------------------------------------------------+
double CalculateATRBasedStep() {
    // Get weighted ATR for current timeframe
    double weightedATR = CalculateWeightedATR();
    
    if(weightedATR <= 0) {
        Print("⚠️ CalculateATRBasedStep: Invalid weighted ATR value");
        return 0.0;
    }
    
    // ATR is already in price units, return directly
    // This matches how TH returns price units
    return weightedATR;
}

//+------------------------------------------------------------------+
//| Calculate ATR-Based Fractal Values                               |
//| محاسبه مقادیر فراکتال بر اساس ATR                                |
//|                                                                  |
//| Structure = ATR (current timeframe)                              |
//| Pattern = 0.5 × Structure                                        |
//| Trigger = 0.25 × Structure                                       |
//+------------------------------------------------------------------+
void CalculateATRFractalValues(double &structureValue, double &patternValue, double &triggerValue) {
    // Get ATR-based step as structure
    structureValue = CalculateATRBasedStep();
    
    // Pattern = 0.5 * Structure (same ratio as TH)
    patternValue = structureValue * 0.5;
    
    // Trigger = 0.25 * Structure (same ratio as TH)
    triggerValue = structureValue * 0.25;
}

//+------------------------------------------------------------------+
//| Get ATR for Specific Timeframe (with fractal scaling)            |
//| دریافت ATR برای تایم‌فریم مشخص (با مقیاس‌بندی فراکتالی)          |
//|                                                                  |
//| Uses hybrid approach: actual ATR for current TF, scaled for others |
//+------------------------------------------------------------------+
double GetATRForTimeframe(const int targetMinutes) {
    int currentMinutes = GetCurrentTimeframeMinutes();
    return CalculateHybridATR(currentMinutes, targetMinutes);
}

//+------------------------------------------------------------------+
//| Invalidate ATR Cache (call when data changes significantly)      |
//| باطل کردن کش ATR                                                 |
//+------------------------------------------------------------------+
void InvalidateATRCache() {
    g_atrCache.valid = false;
}

//+------------------------------------------------------------------+
//| Get ATR Cache Statistics (for debugging)                         |
//| دریافت آمار کش ATR (برای دیباگ)                                  |
//+------------------------------------------------------------------+
string GetATRCacheStats() {
    if(!g_atrCacheInitialized || !g_atrCache.valid) {
        return "ATR Cache: Not initialized or invalid";
    }
    
    return StringFormat("ATR Cache: Value=%.6f, Age=%d sec, Bars=%d",
                       g_atrCache.weightedATR,
                       (int)(TimeCurrent() - g_atrCache.lastUpdate),
                       g_atrCache.barCount);
}
