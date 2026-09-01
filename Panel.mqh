#ifndef __MMEA_PANEL_MQH__
#define __MMEA_PANEL_MQH__
#include "Config.mqh"
#include "TradeSetup.mqh"

//====================================================================
// Panel
//====================================================================
class CMMPanel
{
 private:
   int Scale(const int value) const
   {
      return (int)MathRound(value * InpUIScale);
   }
   void CreateLabel(const string name,
                    const string text,
                    const int x,
                    const int y,
                    const int fontSize = 9)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpPanelTextColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(fontSize));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   void CreateButton(const string name,
                     const string text,
                     const int x,
                     const int y,
                     const int width,
                     const int height)
   {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpButtonTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpButtonBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   }
   //=================================================================
   // IMPORTANT:
   //
   // OBJ_EDIT is explicitly made editable.
   //=================================================================
   void CreateEdit(const string name,
                   const string text,
                   const int x,
                   const int y,
                   const int width,
                   const int height)
   {
      ObjectCreate(0, name, OBJ_EDIT, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, Scale(x));
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, Scale(y));
      ObjectSetInteger(0, name, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, name, OBJPROP_YSIZE, Scale(height));
      //--------------------------------------------------------------
      // Text
      //--------------------------------------------------------------
      ObjectSetString(0, name, OBJPROP_TEXT, text);
      //--------------------------------------------------------------
      // Colors
      //--------------------------------------------------------------
      ObjectSetInteger(0, name, OBJPROP_COLOR, InpEditTextColor);
      ObjectSetInteger(0, name, OBJPROP_BGCOLOR, InpEditBackgroundColor);
      ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, InpPanelBorderColor);
      //--------------------------------------------------------------
      // Font
      //--------------------------------------------------------------
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, Scale(9));
      //--------------------------------------------------------------
      // CRITICAL EDITABLE PROPERTIES
      //--------------------------------------------------------------
      ObjectSetInteger(0, name, OBJPROP_READONLY, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTED, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      //--------------------------------------------------------------
      // Put edit controls above the background and other objects.
      //--------------------------------------------------------------
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 100);
   }

 public:
   void Create(const double risk,
               const double rr)
   {
      Destroy();
      const int width = 350;
      const int height = 225;
      //--------------------------------------------------------------
      // Background
      //--------------------------------------------------------------
      ObjectCreate(0, MMEA_PANEL, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_XDISTANCE, Scale(10));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_YDISTANCE, Scale(10));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_XSIZE, Scale(width));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_YSIZE, Scale(height));
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_BGCOLOR, InpPanelBackgroundColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_COLOR, InpPanelBorderColor);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, MMEA_PANEL, OBJPROP_HIDDEN, true);
      //--------------------------------------------------------------
      // Title
      //--------------------------------------------------------------
      CreateLabel(MMEA_TITLE, "Money Management", 20, 17, 11);
      //--------------------------------------------------------------
      // Risk
      //--------------------------------------------------------------
      CreateLabel(MMEA_RISK_LABEL, "Risk %", 20, 48);
      CreateEdit(MMEA_RISK_EDIT, DoubleToString(risk, 2), 75, 43, 75, 24);
      //--------------------------------------------------------------
      // R:R
      //--------------------------------------------------------------
      CreateLabel(MMEA_RR_LABEL, "TP R:R", 170, 48);
      CreateEdit(MMEA_RR_EDIT, DoubleToString(rr, 2), 225, 43, 75, 24);
      //--------------------------------------------------------------
      // Buttons
      //--------------------------------------------------------------
      CreateButton(MMEA_SL_BUTTON, "SL", 20, 78, 70, 27);
      CreateButton(MMEA_ENTRY_BUTTON, "ENTRY", 95, 78, 80, 27);
      CreateButton(MMEA_EXECUTE_BUTTON, "EXECUTE", 180, 78, 90, 27);
      CreateButton(MMEA_CLEAN_BUTTON, "CLEAN", 275, 78, 50, 27);
      //--------------------------------------------------------------
      // Position management
      //--------------------------------------------------------------
      CreateButton(MMEA_CLOSE_POS_BUTTON, "CLOSE POSITIONS", 20, 112, 145, 27);
      CreateButton(MMEA_CLOSE_PEND_BUTTON, "DELETE PENDING", 170, 112, 155, 27);
      //--------------------------------------------------------------
      // Information
      //--------------------------------------------------------------
      CreateLabel(MMEA_LOTS_INFO, "Lots: -", 20, 148);
      CreateLabel(MMEA_SPREAD_INFO, "Spread: -", 180, 148);
      CreateLabel(MMEA_TYPE_INFO, "Type: WAITING", 20, 169);
      CreateLabel(MMEA_TP_INFO, "TP: -", 180, 169);
      CreateLabel(MMEA_STATUS_INFO, "Ready.", 20, 195);
      ChartRedraw(0);
   }
   //=================================================================
   // Edit value
   //=================================================================
   void SetEditValue(const string name,
                     const string value)
   {
      if (ObjectFind(0, name) < 0)
      {
         return;
      }
      ObjectSetString(0, name, OBJPROP_TEXT, value);
   }
   string GetEditValue(const string name) const
   {
      if (ObjectFind(0, name) < 0)
      {
         return "";
      }
      return ObjectGetString(0, name, OBJPROP_TEXT);
   }
   //=================================================================
   // Information labels
   //=================================================================
   void SetInfo(const string name,
                const string text)
   {
      if (ObjectFind(0, name) >= 0)
      {
         ObjectSetString(0, name, OBJPROP_TEXT, text);
      }
   }
   void Update(const CMMTradeSetup &setup,
               const string status)
   {
      //--------------------------------------------------------------
      // Lots
      //--------------------------------------------------------------
      string lotsText = "Lots: ";
      if (setup.Lots > 0.0)
      {
         lotsText += DoubleToString(setup.Lots, 2);
      }
      else
      {
         lotsText += "-";
      }
      SetInfo(MMEA_LOTS_INFO, lotsText);
      //--------------------------------------------------------------
      // Spread
      //--------------------------------------------------------------
      SetInfo(MMEA_SPREAD_INFO, "Spread: " + DoubleToString(setup.SpreadPoints, 1) + " pts");
      //--------------------------------------------------------------
      // Order type
      //--------------------------------------------------------------
      string typeText = "Type: ";
      switch (setup.OrderType)
      {
      case ORDER_TYPE_BUY:
         typeText += "BUY";
         break;
      case ORDER_TYPE_SELL:
         typeText += "SELL";
         break;
      case ORDER_TYPE_BUY_LIMIT:
         typeText += "BUY LIMIT";
         break;
      case ORDER_TYPE_SELL_LIMIT:
         typeText += "SELL LIMIT";
         break;
      case ORDER_TYPE_BUY_STOP:
         typeText += "BUY STOP";
         break;
      case ORDER_TYPE_SELL_STOP:
         typeText += "SELL STOP";
         break;
      default:
         typeText += "WAITING";
         break;
      }
      SetInfo(MMEA_TYPE_INFO, typeText);
      //--------------------------------------------------------------
      // TP
      //--------------------------------------------------------------
      if (setup.TP > 0.0)
      {
         SetInfo(MMEA_TP_INFO, "TP: " + DoubleToString(setup.TP,
                                                       (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS)));
      }
      else
      {
         SetInfo(MMEA_TP_INFO, "TP: -");
      }
      //--------------------------------------------------------------
      // Status
      //--------------------------------------------------------------
      SetInfo(MMEA_STATUS_INFO, status);
      ChartRedraw(0);
   }
   //=================================================================
   // Destroy panel
   //=================================================================
   void Destroy()
   {
      string objects[] = {
          MMEA_PANEL,
          MMEA_TITLE,
          MMEA_RISK_LABEL,
          MMEA_RISK_EDIT,
          MMEA_RR_LABEL,
          MMEA_RR_EDIT,
          MMEA_SL_BUTTON,
          MMEA_ENTRY_BUTTON,
          MMEA_EXECUTE_BUTTON,
          MMEA_CLEAN_BUTTON,
          MMEA_CLOSE_POS_BUTTON,
          MMEA_CLOSE_PEND_BUTTON,
          MMEA_LOTS_INFO,
          MMEA_SPREAD_INFO,
          MMEA_TYPE_INFO,
          MMEA_TP_INFO,
          MMEA_STATUS_INFO};
      int count = ArraySize(objects);
      for (int i = 0; i < count; i++)
      {
         ObjectDelete(0, objects[i]);
      }
      ChartRedraw(0);
   }
};
#endif