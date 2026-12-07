#ifndef __MMEA_CONFIG_MQH__
#define __MMEA_CONFIG_MQH__
//====================================================================
// Risk calculation mode
//====================================================================
enum ENUM_MMEA_RISK_TYPE
{
   MMEA_RISK_LOTS = 0,
   MMEA_RISK_AMOUNT = 1,
   MMEA_RISK_PERCENT = 2
};
//====================================================================
// Spread mode
//====================================================================
enum ENUM_MMEA_SPREAD_MODE
{
   MMEA_SPREAD_IGNORE = 0,
   MMEA_SPREAD_MANUAL = 1,
   MMEA_SPREAD_AUTO = 2
};
//====================================================================
// Panel position
//====================================================================
enum ENUM_MMEA_PANEL_CORNER
{
   MMEA_PANEL_UPPER_LEFT = 0,
   MMEA_PANEL_UPPER_RIGHT,
   MMEA_PANEL_LOWER_LEFT,
   MMEA_PANEL_LOWER_RIGHT
};
//====================================================================
// Setup direction
//====================================================================
enum ENUM_MMEA_SETUP_DIRECTION
{
   MMEA_DIRECTION_NONE = 0,
   MMEA_DIRECTION_BUY,
   MMEA_DIRECTION_SELL
};
//====================================================================
// TP Spreade mode
//====================================================================
enum ENUM_MMEA_TP_SPREAD_MODE
{
   MMEA_TP_SPREAD_CLOSER = 0,
   MMEA_TP_SPREAD_ADD = 1,
   MMEA_TP_SPREAD_IGNORE = 2
};
//====================================================================
// Inputs
//====================================================================
input group "========== Trading ==========";
input ulong InpMagicNumber = 26090101;
input int InpDeviationPoints = 20;
input group "========== Keyboard ==========";
input bool InpEnableShortcuts = true;
input group "========== Exit Alerts ==========";
input bool InpSLTPAlert = true;
input string InpSLTPSound = "alert.wav";
input group "========== Spread ==========";
input ENUM_MMEA_SPREAD_MODE InpSpreadMode = MMEA_SPREAD_AUTO;
input double InpManualSpreadPoints = 0.0;
input ENUM_MMEA_TP_SPREAD_MODE InpTPSpreadMode = MMEA_TP_SPREAD_IGNORE;
input group "========== Pending Orders ==========";
input bool InpExecuteInstantIfEntryTooClose = true;
input group "========== Lines ==========";
input color InpSLColor = clrRed;
input color InpEntryColor = clrDodgerBlue;
input int InpLineWidth = 2;
input ENUM_LINE_STYLE InpLineStyle = STYLE_SOLID;
input group "========== Panel ==========";
input ENUM_MMEA_PANEL_CORNER InpPanelCorner = MMEA_PANEL_UPPER_RIGHT;
input double InpUIScale = 1.0;
input color InpPanelBackgroundColor = clrBlack;
input color InpPanelBorderColor = clrDimGray;
input color InpPanelTextColor = clrWhite;
input color InpButtonBackgroundColor = C'62,62,62';
input color InpButtonTextColor = clrWhite;
input color InpEditBackgroundColor = DimGray;
input color InpEditTextColor = clrWhite;
//====================================================================
// Object prefix
//====================================================================
#define MMEA_PREFIX "MMEA_"
#define MMEA_PANEL MMEA_PREFIX "PANEL"
#define MMEA_TITLE MMEA_PREFIX "TITLE"
#define MMEA_RISK_LABEL MMEA_PREFIX "RISK_LABEL"
#define MMEA_RISK_EDIT MMEA_PREFIX "RISK_EDIT"
#define MMEA_RR_LABEL MMEA_PREFIX "RR_LABEL"
#define MMEA_RR_EDIT MMEA_PREFIX "RR_EDIT"
#define MMEA_SL_BUTTON MMEA_PREFIX "SL_BUTTON"
#define MMEA_ENTRY_BUTTON MMEA_PREFIX "ENTRY_BUTTON"
#define MMEA_EXECUTE_BUTTON MMEA_PREFIX "EXECUTE_BUTTON"
#define MMEA_CLEAN_BUTTON MMEA_PREFIX "CLEAN_BUTTON"
#define MMEA_CLOSE_POS_BUTTON MMEA_PREFIX "CLOSE_POSITIONS"
#define MMEA_CLOSE_HALF_POS_BUTTON MMEA_PREFIX "CLOSE_HALF_POSITIONS"
#define MMEA_CLOSE_PEND_BUTTON MMEA_PREFIX "CLOSE_PENDING"
#define MMEA_LOTS_INFO MMEA_PREFIX "LOTS_INFO"
#define MMEA_SPREAD_INFO MMEA_PREFIX "SPREAD_INFO"
#define MMEA_STATUS_INFO MMEA_PREFIX "STATUS_INFO"
#define MMEA_SL_LINE MMEA_PREFIX "SL_LINE"
#define MMEA_ENTRY_LINE MMEA_PREFIX "ENTRY_LINE"
#define MMEA_SECTION_LINE MMEA_PREFIX "SESCTION_LINE"
#endif