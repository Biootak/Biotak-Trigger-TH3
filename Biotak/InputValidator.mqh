//+------------------------------------------------------------------+
//|                                              InputValidator.mqh    |
//|                                                                  |
//| Logic for validating user input parameters                       |
//+------------------------------------------------------------------+
#property copyright "© Formula by Professor Saeed Khakestar, Indicator by Biotak."
#property link      "@biotak"
#property strict

//+------------------------------------------------------------------+
//| Validate all input parameters                                    |
//| Returns INIT_SUCCEEDED or error code                             |
//+------------------------------------------------------------------+
int ValidateInputs()
{
    // Safety: Limit max levels to prevent performance issues
    if(inpMaxTHLevelsAbove > MAX_SAFE_LEVELS) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ WARNING: inpMaxTHLevelsAbove (", inpMaxTHLevelsAbove, ") exceeds MAX_SAFE_LEVELS (", MAX_SAFE_LEVELS, ")");
        Print("⚠️ Please reduce inpMaxTHLevelsAbove to ", MAX_SAFE_LEVELS, " or less for optimal performance");
        #endif
    }
    if(inpMaxTHLevelsBelow > MAX_SAFE_LEVELS) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ WARNING: inpMaxTHLevelsBelow (", inpMaxTHLevelsBelow, ") exceeds MAX_SAFE_LEVELS (", MAX_SAFE_LEVELS, ")");
        Print("⚠️ Please reduce inpMaxTHLevelsBelow to ", MAX_SAFE_LEVELS, " or less for optimal performance");
        #endif
    }
    
    // Validate Structure base multiplier
    if(inpStructureBaseMultiplier < 2 || inpStructureBaseMultiplier > 9) {
        #ifdef ENABLE_DEBUG_LOGS
        Print("⚠️ ERROR: Invalid Structure base multiplier (", inpStructureBaseMultiplier, "). Must be between 2 and 9");
        Print("⚠️ Using default value of 3");
        #endif
        // Note: Cannot modify input parameter, but validation will use default in calculations
    }
    
    // CRITICAL: Validate Factor Step inputs
    if(inpFactorValue < 0.01 || inpFactorValue > 10000) {
        Print("⚠️ ERROR: Invalid Factor Value (", inpFactorValue, "). Must be between 0.01 and 10000");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpFactorAdjustStep <= 0 || inpFactorAdjustStep > 100) {
        Print("⚠️ ERROR: Invalid Factor Adjust Step (", inpFactorAdjustStep, "). Must be between 0.01 and 100");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpFactorLevelWidth <= 0 || inpFactorLevelWidth > 10) {
        Print("⚠️ ERROR: Invalid Factor Level Width (", inpFactorLevelWidth, "). Must be between 1 and 10");
        return INIT_PARAMETERS_INCORRECT;
    }
    
    // CRITICAL: Validate Harmonic Pattern inputs
    if(inpEnableHarmonicPattern) {
        // Validate Harmonic Ratio with strict bounds
        if(inpHarmonicRatio < MIN_HARMONIC_RATIO || inpHarmonicRatio > MAX_HARMONIC_RATIO) {
            Print("❌ ERROR: Invalid Harmonic Ratio (", DoubleToString(inpHarmonicRatio, 3), ")");
            Print("   Must be between ", DoubleToString(MIN_HARMONIC_RATIO, 3), 
                  " and ", DoubleToString(MAX_HARMONIC_RATIO, 1));
            Print("   Recommended values: 1.333 (Golden), 1.5 (Medium), 2.0 (Max)");
            return INIT_PARAMETERS_INCORRECT;
        }
        
        // Warning if ratio is too close to 1.0 (subtle alternation)
        if(inpHarmonicRatio < 1.05) {
            Print("⚠️ WARNING: Harmonic Ratio (", DoubleToString(inpHarmonicRatio, 3), 
                  ") is very close to 1.0");
            Print("   Alternation will be subtle. Consider using 1.333 or higher for clearer pattern");
        }
        
        // Validate Harmonic colors are different
        if(inpHarmonicBaseColor == inpHarmonicLargeColor) {
            Print("⚠️ WARNING: Base and Large step colors are identical");
            Print("   Consider using different colors for better visual distinction");
        }
        
        // Validate Harmonic widths
        if(inpHarmonicBaseWidth <= 0 || inpHarmonicBaseWidth > 10) {
            Print("❌ ERROR: Invalid Harmonic Base Width (", inpHarmonicBaseWidth, "). Must be between 1 and 10");
            return INIT_PARAMETERS_INCORRECT;
        }
        if(inpHarmonicLargeWidth <= 0 || inpHarmonicLargeWidth > 10) {
            Print("❌ ERROR: Invalid Harmonic Large Width (", inpHarmonicLargeWidth, "). Must be between 1 and 10");
            return INIT_PARAMETERS_INCORRECT;
        }
        
        // ═══════════════════════════════════════════════════════════════
        // CHECK CONFLICTS WITH OTHER FEATURES
        // ═══════════════════════════════════════════════════════════════
        
        // Conflict 1: Custom Price Mode
        if(inpTHStartPointType == TH_START_POINT_CUSTOM_PRICE) {
            Print("⚠️ WARNING: Harmonic Pattern with Custom Price Mode");
            Print("   Harmonic always uses Historical High/Low midpoint as center");
            Print("   Custom Price will be ignored in Harmonic Mode");
            Print("   Recommendation: Use Historical High/Low/Midpoint for best results");
        }
        
        // Conflict 2: Structure/Trigger Levels
        if(inpShowStructureTHLines || inpShowTriggerTHLevels) {
            Print("ℹ️ INFO: Harmonic Pattern Priority");
            Print("   Harmonic colors will override Structure/Trigger colors");
            Print("   All levels will be drawn (no Structure filtering)");
            Print("   This preserves the alternating pattern rhythm");
        }
        
        #ifdef ENABLE_DEBUG_LOGS
        Print("✅ Harmonic Pattern Validation: PASSED");
        Print("   Ratio: ", DoubleToString(inpHarmonicRatio, 3), 
              " (", DoubleToString((inpHarmonicRatio - 1.0) * 100, 1), "% larger)");
        Print("   Base Color: ", IntegerToString(inpHarmonicBaseColor), 
              " | Large Color: ", IntegerToString(inpHarmonicLargeColor));
        Print("   Base Width: ", inpHarmonicBaseWidth, 
              " | Large Width: ", inpHarmonicLargeWidth);
        #endif
    }
    
    if(inpFontSize <= 0 || inpFontSize > 100) {
        Print("ValidateInputs: Invalid font size value (", inpFontSize, "). Must be between 1 and 100");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpInitialX < 0 || inpInitialY < 0) {
        Print("ValidateInputs: Invalid initial position values (X:", inpInitialX, ", Y:", inpInitialY, "). Must be non-negative");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpHorizontalSpacingFractal < 0 || inpVerticalSpacingStandard < 0 ||
       inpHorizontalSpacingStandard < 0 || inpVerticalSpacingStructureLabels < 0) {
        Print("ValidateInputs: Invalid spacing values. All spacing parameters must be non-negative");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpHighLineWidth <= 0 || inpLowLineWidth <= 0 || inpTriggerTHLevelWidth <= 0) {
        Print("ValidateInputs: Invalid line width values. All line widths must be positive");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpLabelSpacing < 0 || inpMaxLabelWidth <= 0) {
        Print("ValidateInputs: Invalid label spacing or width values");
        return INIT_PARAMETERS_INCORRECT;
    }
    if(inpMaxTHLevelsAbove <= 0 || inpMaxTHLevelsBelow <= 0) {
        Print("ValidateInputs: Invalid max TH levels value. Must be positive");
        return INIT_PARAMETERS_INCORRECT;
    }
    
    return INIT_SUCCEEDED;
}
