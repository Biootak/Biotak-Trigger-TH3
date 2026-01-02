string GetFractalTimeframeForCurrent() {
    string currentTimeframe=GetCurrentTimeframe();
    if(currentTimeframe=="M1") return "M1";
    if(currentTimeframe=="M5") return "M4";
    if(currentTimeframe=="M15"||currentTimeframe=="M30") return "M16";
    if(currentTimeframe=="H1") return "H1+M4";
    if(currentTimeframe=="H4") return "H4+M16";
    if(currentTimeframe=="D1") return "H17+M4";
    if(currentTimeframe=="W1") return "D11+H9+M4";
    if(currentTimeframe=="MN1") return "D45+H12+M16";
    return "UNKNOWN";
}

string GetStructureTimeframeForCurrent() {
    string currentTimeframe=GetCurrentTimeframe();
    int currentIndex=-1;
    for(int i=0; i<ArraySize(FRACTAL_TIMEFRAMES); i++) {
        if(FRACTAL_TIMEFRAMES[i] == GetFractalTimeframeForCurrent()) {
            currentIndex=i;
            break;
        }
    }
    if(currentIndex!=-1 && currentIndex+2<ArraySize(FRACTAL_TIMEFRAMES)) {
        return FRACTAL_TIMEFRAMES[currentIndex+2];
    }
    return "UNKNOWN";
}

string GetCorrespondingFractalTimeframe(const string standardTimeframe) {
    if(standardTimeframe=="D1") return "H17+M4";
    if(standardTimeframe=="W1") return "D11+H9+M4";
    if(standardTimeframe=="MN1") return "D45+H12+M16";
    return "";
}

double GetLowerTimeframeTH(const string currentTimeframe, int offset) {
    if(StringLen(currentTimeframe) == 0) {
        DEBUG_PRINT("GetLowerTimeframeTH - Error: Empty timeframe string");
        return EMPTY_VALUE;
    }
    if(offset < 0) {
        DEBUG_PRINTF("GetLowerTimeframeTH - Error: Invalid offset value: ", offset);
        return EMPTY_VALUE;
    }
    int arraySize = ArraySize(FRACTAL_TIMEFRAMES);
    int percentageArraySize = ArraySize(MODIFIED_FRACTAL_PERCENTAGES);
    if(arraySize <= 0 || percentageArraySize <= 0) {
        DEBUG_PRINTF2("GetLowerTimeframeTH - Error: Empty arrays - FRACTAL_TIMEFRAMES: ", IntegerToString(arraySize),
              ", MODIFIED_FRACTAL_PERCENTAGES: " + IntegerToString(percentageArraySize));
        return EMPTY_VALUE;
    }
    if(arraySize != percentageArraySize) {
        DEBUG_PRINTF2("GetLowerTimeframeTH - Error: Array size mismatch - FRACTAL_TIMEFRAMES: ", IntegerToString(arraySize),
              ", MODIFIED_FRACTAL_PERCENTAGES: " + IntegerToString(percentageArraySize));
        return EMPTY_VALUE;
    }
    // Debug: Print("GetLowerTimeframeTH - Looking for timeframe: ", currentTimeframe, " with offset: ", offset);
    int matchIndex = -1;
    for(int i=0; i<arraySize; i++) {
        if(FRACTAL_TIMEFRAMES[i] == currentTimeframe) {
            matchIndex = i;
            break;
        }
    }
    if(matchIndex == -1) {
        DEBUG_PRINTF("GetLowerTimeframeTH - Error: No matching timeframe found for: ", currentTimeframe);
        return EMPTY_VALUE;
    }
    int targetIndex = matchIndex - offset;
    if(targetIndex < 0 || targetIndex >= arraySize) {
        DEBUG_PRINTF3("GetLowerTimeframeTH - Error: Invalid target index. Index: ", IntegerToString(targetIndex),
              ", TF: " + currentTimeframe, ", Offset: " + IntegerToString(offset));
        return EMPTY_VALUE;
    }
    double result = MODIFIED_FRACTAL_PERCENTAGES[targetIndex];
    if(result <= 0.0) {
        DEBUG_PRINTF("GetLowerTimeframeTH - Warning: Zero or negative percentage at index ", targetIndex);
    }
    // Debug: Print("GetLowerTimeframeTH - Found at index ", matchIndex, " returning value: ", result);
    return result;
}

double GetPatternTH() {
    string currentTF = GetFractalTimeframeForCurrent();
    return GetLowerTimeframeTH(currentTF, 1);
}

double GetTriggerTH() {
    string currentTF = GetFractalTimeframeForCurrent();
    return GetLowerTimeframeTH(currentTF, 2);
}

// Get percentage for a specific timeframe (matching MotiveWave implementation)
double GetTimeframePercentage(const string timeframe) {
    int arraySize = ArraySize(FRACTAL_TIMEFRAMES);
    for(int i = 0; i < arraySize; i++) {
        if(FRACTAL_TIMEFRAMES[i] == timeframe) {
            return MODIFIED_FRACTAL_PERCENTAGES[i];
        }
    }
    // Default fallback
    return 1.0;
}
