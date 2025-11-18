//+------------------------------------------------------------------+
//|                                              DetailedDebug.mq4   |
//|                    Detailed debugging script for level comparison |
//+------------------------------------------------------------------+
#property strict
#property script_show_inputs

input double inpCustomPrice = 1.10000;  // Custom Price (anchor)
input double inpPercentage = 0.0208;    // TH Percentage (M1 = 0.0208%)
input int inpLevelsToShow = 3;          // Number of levels to show

void OnStart()
{
    Print("========================================");
    Print("DETAILED TH CALCULATION DEBUG");
    Print("========================================");
    Print("");
    
    // CRITICAL: Get base price from Close of last completed bar (matching MotiveWave exactly)
    // MotiveWave: series.getBidClose(totalBars - 1) = Close of last candle
    // MT4: iClose(_Symbol, _Period, 0) = Close[0]
    double basePrice = iClose(_Symbol, _Period, 0);  // NOT Bid!
    
    Print("--- INSTRUMENT INFO ---");
    Print("Symbol: ", Symbol());
    Print("Bid: ", DoubleToString(basePrice, Digits));
    Print("Ask: ", DoubleToString(Ask, Digits));
    Print("Spread: ", DoubleToString((Ask - Bid) * MathPow(10, Digits), 1), " points");
    Print("Digits: ", Digits);
    Print("Point(): ", DoubleToString(Point(), Digits));
    Print("TickSize: ", DoubleToString(MarketInfo(Symbol(), MODE_TICKSIZE), Digits));
    Print("");
    
    // Test if Point() == TickSize
    double point = Point();
    double tickSize = MarketInfo(Symbol(), MODE_TICKSIZE);
    bool areEqual = (point == tickSize);
    
    Print("--- POINT vs TICKSIZE ---");
    Print("Are they equal? ", areEqual ? "YES ✓" : "NO ✗");
    if(!areEqual) {
        Print("WARNING: Point() != TickSize!");
        Print("Difference: ", DoubleToString(MathAbs(point - tickSize), Digits + 2));
    }
    Print("");
    
    // Calculate TH in price units (NO ROUNDING)
    double thPriceUnits = (basePrice * inpPercentage) / 100.0;
    
    Print("--- TH CALCULATION (Price Units) ---");
    Print("Base Price for TH: ", DoubleToString(basePrice, Digits));
    Print("Percentage: ", DoubleToString(inpPercentage, 6), "%");
    Print("TH (price units) RAW: ", DoubleToString(thPriceUnits, Digits + 5));
    Print("TH (price units) at Digits: ", DoubleToString(thPriceUnits, Digits));
    Print("");
    
    // Calculate TH in points
    double thPoints = thPriceUnits / point;
    
    Print("--- TH CALCULATION (Points) ---");
    Print("TH (in points) RAW: ", DoubleToString(thPoints, 5));
    Print("TH (in points) rounded to 1: ", DoubleToString(thPoints, 1));
    Print("TH (in points) rounded to 0: ", DoubleToString(thPoints, 0));
    Print("");
    
    // Convert back to price
    double thBackToPrice = thPoints * point;
    
    Print("--- BACK TO PRICE ---");
    Print("TH back to price: ", DoubleToString(thBackToPrice, Digits));
    Print("Difference from original: ", DoubleToString(thBackToPrice - thPriceUnits, Digits + 5));
    Print("");
    
    // Calculate levels
    Print("========================================");
    Print("LEVEL CALCULATIONS");
    Print("========================================");
    Print("Anchor (Custom Price): ", DoubleToString(inpCustomPrice, Digits));
    Print("");
    
    for(int i = 1; i <= inpLevelsToShow; i++) {
        double levelPrice_Raw = inpCustomPrice + (thPriceUnits * i);
        double levelPrice_Rounded = inpCustomPrice + (thBackToPrice * i);
        
        Print("--- LEVEL ", i, " ---");
        Print("Using RAW TH: ", DoubleToString(levelPrice_Raw, Digits));
        Print("Using ROUNDED TH: ", DoubleToString(levelPrice_Rounded, Digits));
        Print("Difference: ", DoubleToString(levelPrice_Raw - levelPrice_Rounded, Digits + 5));
        Print("");
    }
    
    Print("========================================");
    Print("RECOMMENDATION FOR MOTIVEWAVE MATCH");
    Print("========================================");
    Print("MotiveWave uses: thStepPriceUnits / tickSize (NO rounding)");
    Print("MT4 should use: ", DoubleToString(thPriceUnits, Digits));
    Print("NOT: ", DoubleToString(thBackToPrice, Digits));
    Print("");
    Print("To match exactly:");
    Print("1. Use TH in PRICE units directly: ", DoubleToString(thPriceUnits, Digits));
    Print("2. Add to anchor without point conversion");
    Print("3. Level formula: anchor + (TH_price_units × multiplier)");
    Print("");
    
    // Show the exact formula
    Print("========================================");
    Print("EXACT FORMULA FOR MT4 TO MATCH MW");
    Print("========================================");
    Print("double thPriceUnits = (basePrice * percentage) / 100.0;");
    Print("double level = customPrice + thPriceUnits;  // NO point conversion!");
    Print("");
    Print("DO NOT USE:");
    Print("double thPoints = thPriceUnits / Point();");
    Print("double level = customPrice + (thPoints * Point());");
    Print("Because: points conversion introduces rounding errors!");
}
