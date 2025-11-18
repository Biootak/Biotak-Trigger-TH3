//+------------------------------------------------------------------+
//|                                           DebugComparison.mq4   |
//|                         Script to debug TH calculation differences |
//+------------------------------------------------------------------+
#property strict
#property script_show_inputs

input double inpCustomPrice = 0;  // Custom Price to test (0 = use current bid)
input double inpPercentage = 0.0208;  // TH Percentage (M1 = 0.0208%)

void OnStart()
{
    double testPrice = (inpCustomPrice > 0) ? inpCustomPrice : Bid;
    
    Print("=== TH CALCULATION DEBUG ===");
    Print("Symbol: ", Symbol());
    Print("Test Price: ", DoubleToString(testPrice, Digits));
    Print("Percentage: ", DoubleToString(inpPercentage, 6), "%");
    Print("");
    
    // Test Point vs TickSize
    double point = Point();
    double tickSize = MarketInfo(Symbol(), MODE_TICKSIZE);
    double minLot = MarketInfo(Symbol(), MODE_MINLOT);
    
    Print("Point(): ", DoubleToString(point, Digits));
    Print("TickSize: ", DoubleToString(tickSize, Digits));
    Print("Digits: ", Digits);
    Print("Are they same? ", (point == tickSize) ? "YES" : "NO");
    Print("");
    
    // Calculate TH in price units
    double thPriceUnits = (testPrice * inpPercentage) / 100.0;
    Print("TH (price units): ", DoubleToString(thPriceUnits, Digits));
    Print("");
    
    // Calculate TH in points (MT4 way)
    double thPoints_Point = thPriceUnits / point;
    double thPoints_TickSize = thPriceUnits / tickSize;
    
    Print("TH (in points using Point()): ", DoubleToString(thPoints_Point, 2));
    Print("TH (in points using TickSize): ", DoubleToString(thPoints_TickSize, 2));
    Print("");
    
    // Convert back to price to see difference
    double backToPrice_Point = thPoints_Point * point;
    double backToPrice_TickSize = thPoints_TickSize * tickSize;
    
    Print("Back to price (using Point): ", DoubleToString(backToPrice_Point, Digits));
    Print("Back to price (using TickSize): ", DoubleToString(backToPrice_TickSize, Digits));
    Print("");
    
    // Calculate first level above custom price
    double level1_Point = testPrice + backToPrice_Point;
    double level1_TickSize = testPrice + backToPrice_TickSize;
    
    Print("=== LEVEL 1 (above custom price) ===");
    Print("Using Point(): ", DoubleToString(level1_Point, Digits));
    Print("Using TickSize: ", DoubleToString(level1_TickSize, Digits));
    Print("Difference: ", DoubleToString(level1_Point - level1_TickSize, Digits));
    Print("");
    
    // Also test with NormalizeDouble
    double thNormalized = NormalizeDouble(thPriceUnits, Digits);
    double level1_Normalized = testPrice + thNormalized;
    
    Print("=== WITH NormalizeDouble ===");
    Print("TH (normalized): ", DoubleToString(thNormalized, Digits));
    Print("Level 1: ", DoubleToString(level1_Normalized, Digits));
    Print("");
    
    Print("=== RECOMMENDATION ===");
    if(point == tickSize) {
        Print("Point() and TickSize are SAME - no issue here");
    } else {
        Print("Point() and TickSize are DIFFERENT!");
        Print("MT4 should use: TickSize (", DoubleToString(tickSize, Digits), ")");
        Print("MotiveWave uses: getTickSize() - should match");
    }
}
