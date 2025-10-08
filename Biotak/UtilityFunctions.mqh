double GetSymbolPoint() {
    static double point = 0;
    if(point == 0) {
        // Use MODE_POINT which is the standard tick size for the symbol
        // This is equivalent to Point() built-in function
        point = MarketInfo(Symbol(), MODE_POINT);
        
        // For most forex pairs, MODE_POINT and MODE_TICKSIZE are the same
        // But to be absolutely sure, we use MODE_POINT which matches Java's tickSize
        if(point == 0) {
            Print("GetSymbolPoint: Failed to get point value for symbol ", Symbol());
            return 0;
        }
    }
    return point;
}

double GetArrayMax(const double &array[]) {
    int size=ArraySize(array);
    if(size<=0) return EMPTY_VALUE;
    double maxValue=array[0];
    for(int i=1; i<size; i++) if(array[i]>maxValue) maxValue=array[i];
    return maxValue;
}

double GetArrayMin(const double &array[]) {
    int size=ArraySize(array);
    if(size<=0) return EMPTY_VALUE;
    double minValue=array[0];
    for(int i=1; i<size; i++) if(array[i]<minValue) minValue=array[i];
    return minValue;
}

void CheckArraySizes() {
    if(ArraySize(g_thCache) <= 0) {
        ArrayResize(g_thCache, MAX_LINES);
        for(int i=0; i<MAX_LINES; i++) {
            g_thCache[i].valid = false;
            g_thCache[i].value = EMPTY_VALUE;
            g_thCache[i].lastUpdate = 0;
        }
    }

    if(ArraySize(g_storedTHs) <= 0) {
        ArrayResize(g_storedTHs, MAX_LINES);
    }

    if(ArraySize(g_labelPositions) <= 0) {
        ArrayResize(g_labelPositions, MAX_LINES);
    }
}

//+------------------------------------------------------------------+
//| Calculate pips distance between two prices                       |
//+------------------------------------------------------------------+
double CalculatePipsDistance(const double price1, const double price2) {
    return NormalizeDouble(MathAbs(price1 - price2) / Point() / 10.0, 1);
}

//+------------------------------------------------------------------+
//| Format tooltip with distance in pips                            |
//+------------------------------------------------------------------+
string FormatTooltipWithDistance(const string baseTooltip, const double priceLevel) {
    double pips = CalculatePipsDistance(priceLevel, g_currentPrice);
    return StringFormat("%s, Distance: +/- %.1f pips", baseTooltip, pips);
}

//+------------------------------------------------------------------+
//| Get midpoint price based on start point type                    |
//+------------------------------------------------------------------+
double GetMidpointPrice(ENUM_TH_START_POINT_TYPE startPointType) {
    switch(startPointType) {
        case TH_START_POINT_HISTORICAL_HIGH:
            return g_highestHigh;
        case TH_START_POINT_HISTORICAL_LOW:
            return g_lowestLow;
        case TH_START_POINT_CUSTOM_PRICE:
        {
            double customPrice = (g_customTHStartPrice > 0.0) ? g_customTHStartPrice : inpCustomTHStartPrice;
            return (customPrice > 0.0) ? customPrice : (g_highestHigh + g_lowestLow) / 2.0;
        }
        case TH_START_POINT_MIDPOINT:
        default:
            return (g_highestHigh + g_lowestLow) / 2.0;
    }
}

//+------------------------------------------------------------------+
//| Delete custom price global variables for a symbol               |
//+------------------------------------------------------------------+
void DeleteCustomPriceGlobalVariables(const string symbolName) {
    if (GlobalVariableCheck("Biotak_CustomTHStartPrice_" + symbolName)) {
        GlobalVariableDel("Biotak_CustomTHStartPrice_" + symbolName);
    }
    if (GlobalVariableCheck("Biotak_THStartPointType_" + symbolName)) {
        GlobalVariableDel("Biotak_THStartPointType_" + symbolName);
    }
}
