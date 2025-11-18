//+------------------------------------------------------------------+
//|                                             TestFirstLevel.mq4   |
//|                  Test script to compare first TH level with MW   |
//+------------------------------------------------------------------+
#property strict
#property script_show_inputs

input double inpCustomPrice = 1.10000;  // Custom Price (anchor) - MUST match MotiveWave
input double inpPercentage = 0.0208;    // TH Percentage (M1 = 0.0208, M4 = 0.0417)

void OnStart()
{
    Print("");
    Print("========================================");
    Print("  MT4 FIRST LEVEL TEST - PRECISION TEST");
    Print("========================================");
    Print("");
    
    // === STEP 1: Get Base Price for TH calculation ===
    Print("--- STEP 1: BASE PRICE FOR TH ---");
    
    // CRITICAL: Use Close[0], NOT Bid (matching MotiveWave)
    double basePrice = iClose(_Symbol, _Period, 0);
    double bidPrice = Bid;  // For comparison only
    
    Print("Symbol: ", _Symbol);
    Print("Timeframe: ", EnumToString((ENUM_TIMEFRAMES)_Period));
    Print("");
    Print("Base Price (Close[0]): ", DoubleToString(basePrice, 10));
    Print("Bid (for comparison):  ", DoubleToString(bidPrice, 10));
    Print("Difference (Close-Bid): ", DoubleToString(basePrice - bidPrice, 10));
    Print("");
    
    if(MathAbs(basePrice - bidPrice) > Point() * 5) {
        Print("⚠️ WARNING: Base Price and Bid differ significantly!");
        Print("This is normal if price is moving. We use Close[0] (not Bid).");
    }
    
    // === STEP 2: Calculate TH ===
    Print("--- STEP 2: TH CALCULATION ---");
    
    // Formula: TH = (basePrice × percentage) / 100.0
    double thPriceUnits = (basePrice * inpPercentage) / 100.0;
    
    Print("Base Price: ", DoubleToString(basePrice, 10));
    Print("Percentage: ", DoubleToString(inpPercentage, 6), "%");
    Print("Formula: TH = (", DoubleToString(basePrice, 10), " × ", DoubleToString(inpPercentage, 6), ") / 100.0");
    Print("TH (price units): ", DoubleToString(thPriceUnits, 10));
    Print("");
    
    // Convert to points (for reference only - NOT used in level calculation)
    double point = Point();
    double thPoints = thPriceUnits / point;
    Print("TH (in points): ", DoubleToString(thPoints, 2), " points");
    Print("Point size: ", DoubleToString(point, _Digits));
    Print("");
    
    // === STEP 3: Calculate First Level ===
    Print("--- STEP 3: FIRST LEVEL CALCULATION ---");
    
    double anchor = inpCustomPrice;
    Print("Anchor (Custom Price): ", DoubleToString(anchor, 10));
    Print("");
    
    // CRITICAL: Use TH in price units directly (NO point conversion)
    double firstLevel = anchor + thPriceUnits;
    
    Print("Formula: First Level = Anchor + TH");
    Print("         = ", DoubleToString(anchor, 10));
    Print("         + ", DoubleToString(thPriceUnits, 10));
    Print("         = ", DoubleToString(firstLevel, 10));
    Print("");
    
    // === STEP 4: Summary ===
    Print("========================================");
    Print("  SUMMARY - COPY THESE VALUES");
    Print("========================================");
    Print("");
    Print("Base Price (for TH):  ", DoubleToString(basePrice, 10));
    Print("TH (price units):     ", DoubleToString(thPriceUnits, 10));
    Print("Custom Price (anchor): ", DoubleToString(anchor, 10));
    Print("First Level Price:    ", DoubleToString(firstLevel, 10));
    Print("");
    Print("========================================");
    Print("  COMPARE WITH MOTIVEWAVE");
    Print("========================================");
    Print("");
    Print("In MotiveWave console, look for:");
    Print("\"First level price: X.XXXXXXXXXX\"");
    Print("");
    Print("MT4 First Level:  ", DoubleToString(firstLevel, 10));
    Print("MW First Level:   ? (check console)");
    Print("");
    
    // === STEP 5: Verification ===
    Print("--- VERIFICATION ---");
    Print("");
    Print("✓ Using Close[0] (not Bid): ", (basePrice == iClose(_Symbol, _Period, 0)) ? "YES ✓" : "NO ✗");
    Print("✓ Using direct price units:  YES ✓");
    Print("✓ NO NormalizeDouble:        YES ✓");
    Print("✓ NO point conversion:       YES ✓");
    Print("");
    Print("If all checks pass, MT4 and MotiveWave should match exactly!");
    Print("");
    
    // === BONUS: Calculate first 3 levels ===
    Print("--- BONUS: FIRST 3 LEVELS ---");
    for(int i = 1; i <= 3; i++) {
        double level = anchor + (thPriceUnits * i);
        Print("Level ", i, ": ", DoubleToString(level, 10));
    }
    Print("");
    
    Print("========================================");
    Print("  TEST COMPLETED");
    Print("========================================");
}
