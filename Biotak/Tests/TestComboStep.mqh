//+------------------------------------------------------------------+
//| Test Combo Step Calculations                                     |
//| تست محاسبات مود کامبو                                            |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Test all component calculations                                  |
//+------------------------------------------------------------------+
void TestComboStepCalculations() {
    Print("========== COMBO STEP TEST ==========");
    
    // Test values (example: TH = 100 pips)
    double testTH = 0.01000;  // 100 pips for 5-digit broker
    
    // Calculate fractal values
    double structure, pattern, trigger;
    CalculateFractalValues(testTH, structure, pattern, trigger);
    
    Print("Input TH: ", DoubleToString(testTH, 10));
    Print("Structure: ", DoubleToString(structure, 10), " (should be ", DoubleToString(testTH, 10), ")");
    Print("Pattern: ", DoubleToString(pattern, 10), " (should be ", DoubleToString(testTH * 0.5, 10), ")");
    Print("Trigger: ", DoubleToString(trigger, 10), " (should be ", DoubleToString(testTH * 0.25, 10), ")");
    
    // Test each component
    Print("");
    Print("--- Component Values ---");
    
    // Trigger components
    double triggerTH = GetSharedComponentValue(COMP_TRIGGER_TH, structure, pattern, trigger);
    double triggerSS = GetSharedComponentValue(COMP_TRIGGER_SS, structure, pattern, trigger);
    double triggerLS = GetSharedComponentValue(COMP_TRIGGER_LS, structure, pattern, trigger);
    Print("Trigger-TH: ", DoubleToString(triggerTH, 10), " (expected: ", DoubleToString(trigger, 10), ")");
    Print("Trigger-SS: ", DoubleToString(triggerSS, 10), " (expected: ", DoubleToString(trigger * 1.5, 10), ")");
    Print("Trigger-LS: ", DoubleToString(triggerLS, 10), " (expected: ", DoubleToString(trigger * 2.0, 10), ")");
    
    // Pattern components
    double patternTH = GetSharedComponentValue(COMP_PATTERN_TH, structure, pattern, trigger);
    double patternSS = GetSharedComponentValue(COMP_PATTERN_SS, structure, pattern, trigger);
    double patternLS = GetSharedComponentValue(COMP_PATTERN_LS, structure, pattern, trigger);
    Print("Pattern-TH: ", DoubleToString(patternTH, 10), " (expected: ", DoubleToString(pattern, 10), ")");
    Print("Pattern-SS: ", DoubleToString(patternSS, 10), " (expected: ", DoubleToString(pattern * 1.5, 10), ")");
    Print("Pattern-LS: ", DoubleToString(patternLS, 10), " (expected: ", DoubleToString(pattern * 2.0, 10), ")");
    
    // Structure components
    double structureTH = GetSharedComponentValue(COMP_STRUCTURE_TH, structure, pattern, trigger);
    double structureSS = GetSharedComponentValue(COMP_STRUCTURE_SS, structure, pattern, trigger);
    double structureLS = GetSharedComponentValue(COMP_STRUCTURE_LS, structure, pattern, trigger);
    Print("Structure-TH: ", DoubleToString(structureTH, 10), " (expected: ", DoubleToString(structure, 10), ")");
    Print("Structure-SS: ", DoubleToString(structureSS, 10), " (expected: ", DoubleToString(structure * 1.5, 10), ")");
    Print("Structure-LS: ", DoubleToString(structureLS, 10), " (expected: ", DoubleToString(structure * 2.0, 10), ")");
    
    // Test combo calculations
    Print("");
    Print("--- Combo Examples ---");
    
    // Example 1: Trigger-SS + Pattern-SS (default)
    double combo1 = triggerSS + patternSS;
    Print("Trigger-SS + Pattern-SS = ", DoubleToString(combo1, 10));
    
    // Example 2: Structure-TH + Trigger-TH
    double combo2 = structureTH + triggerTH;
    Print("Structure-TH + Trigger-TH = ", DoubleToString(combo2, 10));
    
    // Example 3: Pattern-LS + Structure-SS
    double combo3 = patternLS + structureSS;
    Print("Pattern-LS + Structure-SS = ", DoubleToString(combo3, 10));
    
    // Validation
    Print("");
    Print("--- Validation ---");
    bool allPassed = true;
    
    if(MathAbs(structure - testTH) > 0.0000001) {
        Print("FAIL: Structure != TH");
        allPassed = false;
    }
    if(MathAbs(pattern - testTH * 0.5) > 0.0000001) {
        Print("FAIL: Pattern != TH * 0.5");
        allPassed = false;
    }
    if(MathAbs(trigger - testTH * 0.25) > 0.0000001) {
        Print("FAIL: Trigger != TH * 0.25");
        allPassed = false;
    }
    if(MathAbs(triggerSS - trigger * 1.5) > 0.0000001) {
        Print("FAIL: Trigger-SS != Trigger * 1.5");
        allPassed = false;
    }
    if(MathAbs(patternLS - pattern * 2.0) > 0.0000001) {
        Print("FAIL: Pattern-LS != Pattern * 2.0");
        allPassed = false;
    }
    
    if(allPassed) {
        Print("ALL TESTS PASSED!");
    }
    
    Print("========================================");
}
