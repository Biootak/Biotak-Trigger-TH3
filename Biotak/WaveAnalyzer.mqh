//+------------------------------------------------------------------+
//|                                                   WaveAnalyzer.mqh |
//|                     Wave Analysis & Step Detection System         |
//|                     Finds optimal step that matches wave length   |
//+------------------------------------------------------------------+
#property strict

// Structure to hold analysis result
struct WaveAnalysisResult {
    string description;        // e.g. "TF_H1_TH × 3"
    double stepValue;          // The base step value
    double multiplier;         // 3 or 5
    double calculatedLength;   // stepValue × multiplier
    double actualLength;       // Actual wave length
    double error;              // Absolute difference
    double errorPercent;       // Error as percentage
};

// Maximum results to store
#define MAX_ANALYSIS_RESULTS 100

// Global array to store results
WaveAnalysisResult g_analysisResults[];
int g_analysisResultCount = 0;

//+------------------------------------------------------------------+
//| Calculate all step values for all 4 timeframes                  |
//| محاسبه تمام مقادیر گام برای 4 تایم‌فریم                          |
//+------------------------------------------------------------------+
void CalculateAllTimeframeSteps(double basePrice, double steps[], string stepNames[])
{
    // We need to calculate for 4 timeframes: Current, 4x, 16x, 64x
    // But in MQL4, we only have current timeframe data
    // So we'll use fractal multipliers: Trigger (0.25x), Pattern (0.5x), Structure (1x), TH (1x)
    
    double tfPercent = GetTimeframeTH();
    double th = CalculateTH(basePrice, Digits, tfPercent);
    
    double trigger, pattern, structure;
    CalculateFractalValues(th, structure, pattern, trigger);
    
    // For each timeframe level, calculate TH, SS, LS, LS/SS
    int idx = 0;
    
    // Trigger level (0.25x)
    steps[idx] = trigger; stepNames[idx] = "Trigger_TH"; idx++;
    steps[idx] = trigger * 1.5; stepNames[idx] = "Trigger_SS"; idx++;
    steps[idx] = trigger * 2.0; stepNames[idx] = "Trigger_LS"; idx++;
    steps[idx] = (trigger * 2.0) / (trigger * 1.5); stepNames[idx] = "Trigger_LS/SS"; idx++;
    
    // Pattern level (0.5x)
    steps[idx] = pattern; stepNames[idx] = "Pattern_TH"; idx++;
    steps[idx] = pattern * 1.5; stepNames[idx] = "Pattern_SS"; idx++;
    steps[idx] = pattern * 2.0; stepNames[idx] = "Pattern_LS"; idx++;
    steps[idx] = (pattern * 2.0) / (pattern * 1.5); stepNames[idx] = "Pattern_LS/SS"; idx++;
    
    // Structure level (1x)
    steps[idx] = structure; stepNames[idx] = "Structure_TH"; idx++;
    steps[idx] = structure * 1.5; stepNames[idx] = "Structure_SS"; idx++;
    steps[idx] = structure * 2.0; stepNames[idx] = "Structure_LS"; idx++;
    steps[idx] = (structure * 2.0) / (structure * 1.5); stepNames[idx] = "Structure_LS/SS"; idx++;
    
    // TH level (same as Structure for current TF)
    steps[idx] = th; stepNames[idx] = "TH_TH"; idx++;
    steps[idx] = th * 1.5; stepNames[idx] = "TH_SS"; idx++;
    steps[idx] = th * 2.0; stepNames[idx] = "TH_LS"; idx++;
    steps[idx] = (th * 2.0) / (th * 1.5); stepNames[idx] = "TH_LS/SS"; idx++;
}

//+------------------------------------------------------------------+
//| Test combination with arithmetic mean                           |
//+------------------------------------------------------------------+
void TestArithmeticMean(double steps[], string stepNames[], int indices[], int count, 
                       double waveLength, double multipliers[])
{
    double sum = 0;
    string desc = "(";
    
    for(int i = 0; i < count; i++) {
        sum += steps[indices[i]];
        desc += stepNames[indices[i]];
        if(i < count - 1) desc += " + ";
    }
    desc += ") / " + IntegerToString(count);
    
    double avgStep = sum / count;
    
    for(int m = 0; m < ArraySize(multipliers); m++) {
        string fullDesc = desc + " × " + DoubleToString(multipliers[m], 0);
        AddAnalysisResult(fullDesc, avgStep, multipliers[m], waveLength);
    }
}

//+------------------------------------------------------------------+
//| Test combination with geometric mean                            |
//+------------------------------------------------------------------+
void TestGeometricMean(double steps[], string stepNames[], int indices[], int count,
                      double waveLength, double multipliers[])
{
    double product = 1.0;
    string desc = "GeomMean(";
    
    for(int i = 0; i < count; i++) {
        product *= steps[indices[i]];
        desc += stepNames[indices[i]];
        if(i < count - 1) desc += ", ";
    }
    desc += ")";
    
    double geomMean = MathPow(product, 1.0 / count);
    
    for(int m = 0; m < ArraySize(multipliers); m++) {
        string fullDesc = desc + " × " + DoubleToString(multipliers[m], 0);
        AddAnalysisResult(fullDesc, geomMean, multipliers[m], waveLength);
    }
}

//+------------------------------------------------------------------+
//| Test combination with harmonic mean                             |
//+------------------------------------------------------------------+
void TestHarmonicMean(double steps[], string stepNames[], int indices[], int count,
                     double waveLength, double multipliers[])
{
    double sumReciprocals = 0;
    string desc = "HarmMean(";
    
    for(int i = 0; i < count; i++) {
        if(steps[indices[i]] > 0) {
            sumReciprocals += 1.0 / steps[indices[i]];
        }
        desc += stepNames[indices[i]];
        if(i < count - 1) desc += ", ";
    }
    desc += ")";
    
    if(sumReciprocals > 0) {
        double harmMean = count / sumReciprocals;
        
        for(int m = 0; m < ArraySize(multipliers); m++) {
            string fullDesc = desc + " × " + DoubleToString(multipliers[m], 0);
            AddAnalysisResult(fullDesc, harmMean, multipliers[m], waveLength);
        }
    }
}

//+------------------------------------------------------------------+
//| Test combination with difference                                |
//+------------------------------------------------------------------+
void TestDifference(double steps[], string stepNames[], int i, int j,
                   double waveLength, double multipliers[])
{
    double diff = MathAbs(steps[i] - steps[j]);
    if(diff <= 0) return;
    
    string desc = "|" + stepNames[i] + " - " + stepNames[j] + "|";
    
    for(int m = 0; m < ArraySize(multipliers); m++) {
        string fullDesc = desc + " × " + DoubleToString(multipliers[m], 0);
        AddAnalysisResult(fullDesc, diff, multipliers[m], waveLength);
    }
}

//+------------------------------------------------------------------+
//| Add analysis result to global array                             |
//+------------------------------------------------------------------+
void AddAnalysisResult(string desc, double step, double mult, double waveLen)
{
    if(g_analysisResultCount >= MAX_ANALYSIS_RESULTS) return;
    
    WaveAnalysisResult result;
    result.description = desc;
    result.stepValue = step;
    result.multiplier = mult;
    result.calculatedLength = step * mult;
    result.actualLength = waveLen;
    result.error = MathAbs(result.calculatedLength - waveLen);
    result.errorPercent = (result.error / waveLen) * 100.0;
    
    // Only add if error is reasonable (< 10%)
    if(result.errorPercent < 10.0) {
        ArrayResize(g_analysisResults, g_analysisResultCount + 1);
        g_analysisResults[g_analysisResultCount] = result;
        g_analysisResultCount++;
    }
}

//+------------------------------------------------------------------+
//| Analyze wave and find best matching step                        |
//| موج رو تحلیل کن و بهترین گام رو پیدا کن                         |
//| Tests ALL possible combinations of 16 base steps                |
//+------------------------------------------------------------------+
void AnalyzeWave(datetime tStart, double pStart, datetime tEnd, double pEnd, string waveName)
{
    // Reset results
    g_analysisResultCount = 0;
    ArrayResize(g_analysisResults, 0);
    
    // Calculate wave length
    double waveLength = MathAbs(pEnd - pStart);
    
    if(waveLength <= 0) {
        Print("❌ Invalid wave length: ", waveLength);
        return;
    }
    
    // Use midpoint as base price
    double basePrice = (pStart + pEnd) / 2.0;
    
    Print("═══════════════════════════════════════════════════════════");
    Print("🔍 WAVE ANALYSIS: ", waveName);
    Print("   Start: ", TimeToString(tStart), " @ ", DoubleToString(pStart, Digits));
    Print("   End:   ", TimeToString(tEnd), " @ ", DoubleToString(pEnd, Digits));
    Print("   Length: ", DoubleToString(waveLength, Digits), " (", DoubleToString(waveLength / Point, 1), " pips)");
    Print("═══════════════════════════════════════════════════════════");
    
    // Calculate all 16 base steps (4 timeframes × 4 parameters)
    double steps[16];
    string stepNames[16];
    CalculateAllTimeframeSteps(basePrice, steps, stepNames);
    
    Print("📊 Base Steps (16 values):");
    for(int i = 0; i < 16; i++) {
        Print("   ", stepNames[i], ": ", DoubleToString(steps[i], Digits));
    }
    Print("───────────────────────────────────────────────────────────");
    
    double multipliers[2] = {3.0, 5.0};
    
    Print("🔬 Testing combinations...");
    uint startTime = GetTickCount();
    
    // 1. Single steps (16 tests)
    for(int i = 0; i < 16; i++) {
        for(int m = 0; m < 2; m++) {
            string desc = stepNames[i] + " × " + DoubleToString(multipliers[m], 0);
            AddAnalysisResult(desc, steps[i], multipliers[m], waveLength);
        }
    }
    
    // 2. Two-step combinations (120 pairs × 4 operations = 480 tests)
    for(int i = 0; i < 16; i++) {
        for(int j = i + 1; j < 16; j++) {
            int indices[2];
            indices[0] = i;
            indices[1] = j;
            
            // Arithmetic mean: (a + b) / 2
            TestArithmeticMean(steps, stepNames, indices, 2, waveLength, multipliers);
            
            // Geometric mean: √(a × b)
            TestGeometricMean(steps, stepNames, indices, 2, waveLength, multipliers);
            
            // Harmonic mean: 2 / (1/a + 1/b)
            TestHarmonicMean(steps, stepNames, indices, 2, waveLength, multipliers);
            
            // Difference: |a - b|
            TestDifference(steps, stepNames, i, j, waveLength, multipliers);
        }
    }
    
    // 3. Three-step combinations (560 triplets × 3 operations = 1,680 tests)
    // Only test meaningful operations (arithmetic, geometric, harmonic means)
    for(int i = 0; i < 16; i++) {
        for(int j = i + 1; j < 16; j++) {
            for(int k = j + 1; k < 16; k++) {
                int indices[3];
                indices[0] = i;
                indices[1] = j;
                indices[2] = k;
                
                TestArithmeticMean(steps, stepNames, indices, 3, waveLength, multipliers);
                TestGeometricMean(steps, stepNames, indices, 3, waveLength, multipliers);
                TestHarmonicMean(steps, stepNames, indices, 3, waveLength, multipliers);
            }
        }
    }
    
    // 4. Four-step combinations (1,820 quads × 3 operations = 5,460 tests)
    // Sample only every 10th combination to keep it fast
    int quadCount = 0;
    for(int i = 0; i < 16; i++) {
        for(int j = i + 1; j < 16; j++) {
            for(int k = j + 1; k < 16; k++) {
                for(int l = k + 1; l < 16; l++) {
                    quadCount++;
                    if(quadCount % 10 != 0) continue; // Sample every 10th
                    
                    int indices[4];
                    indices[0] = i;
                    indices[1] = j;
                    indices[2] = k;
                    indices[3] = l;
                    
                    TestArithmeticMean(steps, stepNames, indices, 4, waveLength, multipliers);
                    TestGeometricMean(steps, stepNames, indices, 4, waveLength, multipliers);
                    TestHarmonicMean(steps, stepNames, indices, 4, waveLength, multipliers);
                }
            }
        }
    }
    
    uint elapsed = GetTickCount() - startTime;
    Print("⏱️ Analysis completed in ", elapsed, " ms | Tested ", g_analysisResultCount, " combinations");
    Print("───────────────────────────────────────────────────────────");
    
    // Sort results by error (ascending)
    for(int i = 0; i < g_analysisResultCount - 1; i++) {
        for(int j = i + 1; j < g_analysisResultCount; j++) {
            if(g_analysisResults[j].error < g_analysisResults[i].error) {
                WaveAnalysisResult temp = g_analysisResults[i];
                g_analysisResults[i] = g_analysisResults[j];
                g_analysisResults[j] = temp;
            }
        }
    }
    
    // Print top 20 results
    Print("🏆 TOP 20 MATCHES (sorted by error):");
    int maxResults = MathMin(20, g_analysisResultCount);
    for(int i = 0; i < maxResults; i++) {
        WaveAnalysisResult r = g_analysisResults[i];
        Print(StringFormat("   %d. %s", i+1, r.description));
        Print(StringFormat("      Step: %.5f | Calculated: %.5f | Actual: %.5f", 
                          r.stepValue, r.calculatedLength, r.actualLength));
        Print(StringFormat("      Error: %.5f (%.3f%%)", r.error, r.errorPercent));
        
        // Highlight perfect matches (< 0.1% error)
        if(r.errorPercent < 0.1) {
            Print("      ⭐⭐⭐ PERFECT MATCH!");
        } else if(r.errorPercent < 1.0) {
            Print("      ⭐⭐ EXCELLENT MATCH!");
        } else if(r.errorPercent < 3.0) {
            Print("      ⭐ GOOD MATCH!");
        }
    }
    
    if(g_analysisResultCount == 0) {
        Print("❌ No matches found within 10% error threshold");
    }
    
    Print("═══════════════════════════════════════════════════════════");
}

//+------------------------------------------------------------------+
//| Analyze AB=CD pattern waves                                     |
//| تحلیل موج‌های پترن AB=CD                                         |
//+------------------------------------------------------------------+
void AnalyzeABCDWaves(datetime tA, double pA, datetime tB, double pB, 
                      datetime tC, double pC)
{
    Print("\n");
    Print("╔═══════════════════════════════════════════════════════════╗");
    Print("║           AB=CD PATTERN WAVE ANALYSIS                     ║");
    Print("╚═══════════════════════════════════════════════════════════╝");
    
    // Analyze wave A→B
    AnalyzeWave(tA, pA, tB, pB, "Wave A→B");
    
    Print("\n");
    
    // Analyze wave B→C
    AnalyzeWave(tB, pB, tC, pC, "Wave B→C");
    
    Print("\n");
}
