//+------------------------------------------------------------------+
//|                                      MoneyManagementEA.mq5        |
//+------------------------------------------------------------------+
#property strict
#property version "2.0"
#property description "Chart-based position sizing and trade execution tool with SL/Entry lines, risk controls, and position management."
#property link "https://github.com/amirr0z/MoneyManagementEA#readme"
#include "Config.mqh"
#include "LineManager.mqh"
#include "OrderManager.mqh"
#include "Panel.mqh"
#include "PriceService.mqh"
#include "RiskManager.mqh"
#include "SetupAnalyzer.mqh"
#include "TradeSetup.mqh"

//====================================================================
// Main EA
//====================================================================
class CMoneyManagementEA
{
 private:
   CMMPriceService m_price;
   CMMLineManager m_lines;
   CMMRiskManager m_risk;
   CMMSetupAnalyzer m_analyzer;
   CMMOrderManager m_orders;
   CMMPanel m_panel;
   CMMTradeSetup m_setup;
   string m_status;
   bool m_initialized;
   bool m_editFocused;
   ulong m_lastExitAlertDeal;

 private:
   //=================================================================
   // Handle SL & TP Hit Sound
   //=================================================================
   void HandleTradeTransaction(const MqlTradeTransaction &trans)
   {
      if (!InpSLTPAlert)
         return;
      if (trans.type != TRADE_TRANSACTION_DEAL_ADD)
         return;
      ulong deal = trans.deal;
      if (deal == 0 || deal == m_lastExitAlertDeal)
         return;
      if (!HistoryDealSelect(deal))
         return;
      if (HistoryDealGetString(deal, DEAL_SYMBOL) != _Symbol)
         return;
      ulong magic = (ulong)HistoryDealGetInteger(deal, DEAL_MAGIC);
      if (magic != InpMagicNumber)
         return;
      ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(deal, DEAL_ENTRY);
      if (entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
         return;
      ENUM_DEAL_REASON reason = (ENUM_DEAL_REASON)HistoryDealGetInteger(deal, DEAL_REASON);
      if (reason != DEAL_REASON_SL && reason != DEAL_REASON_TP)
         return;
      m_lastExitAlertDeal = deal;
      string symbol = HistoryDealGetString(deal, DEAL_SYMBOL);
      double volume = HistoryDealGetDouble(deal, DEAL_VOLUME);
      if (reason == DEAL_REASON_SL || reason == DEAL_REASON_TP)
         if (InpSLTPSound != "")
            PlaySound(InpSLTPSound);
   }
   //=================================================================
   // Risk value formatting
   //=================================================================
   string FormatRiskValue(const double value) const
   {
      int digits = 2;
      if (m_risk.RiskType() == MMEA_RISK_LOTS)
      {
         double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
         digits = 0;
         while (digits < 8 && MathAbs(step - NormalizeDouble(step, digits)) > 0.000000001)
            digits++;
      }
      return DoubleToString(value, digits);
   }
   //=================================================================
   // Read active risk value
   //=================================================================
   bool ReadRisk()
   {
      double value = StringToDouble(m_panel.GetEditValue(MMEA_RISK_EDIT));
      if (value <= 0.0)
      {
         m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
         m_status = "Risk value must be greater than 0.";
         return false;
      }
      if (m_risk.RiskType() == MMEA_RISK_PERCENT && value > 100.0)
      {
         m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
         m_status = "Risk percentage must not exceed 100.";
         return false;
      }
      if (m_risk.RiskType() == MMEA_RISK_LOTS)
      {
         double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
         double maxVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
         if (value < minVolume || value > maxVolume)
         {
            m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
            m_status = "Lot size is outside symbol volume limits.";
            return false;
         }
      }
      if (!m_risk.SetRiskValue(value))
      {
         m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
         m_status = "Invalid value for selected risk mode.";
         return false;
      }
      m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
      return true;
   }
   //=================================================================
   // Read TP R:R
   //=================================================================
   bool ReadRR()
   {
      string text = m_panel.GetEditValue(MMEA_RR_EDIT);
      double value = StringToDouble(text);
      if (value <= 0.0)
      {
         m_status = "TP R:R must be greater than 0.";
         return false;
      }
      m_analyzer.SetTPRR(value);
      m_panel.SetEditValue(MMEA_RR_EDIT, DoubleToString(value, 2));
      return true;
   }
   //=================================================================
   // Refresh
   //=================================================================
   void RefreshSetup()
   {
      //--------------------------------------------------------------
      // Live line descriptions
      //--------------------------------------------------------------
      double currentPrice = (m_price.Bid() + m_price.Ask()) / 2.0;
      m_lines.UpdateDescriptions(currentPrice);
      //--------------------------------------------------------------
      // Build setup
      //--------------------------------------------------------------
      if (m_analyzer.Build(m_setup))
      {
         m_status = "Ready to execute.";
      }
      else
      {
         m_status = m_setup.Error;
      }
      //--------------------------------------------------------------
      // Panel
      //--------------------------------------------------------------
      m_panel.Update(m_setup, m_status);
   }
   //=================================================================
   // Create SL
   //=================================================================
   void CreateSL()
   {
      if (m_lines.HasSL())
      {
         if (m_lines.HasEntry())
            m_lines.DeleteEntry();
         m_lines.DeleteSL();
         m_status = "SL line removed.";
         RefreshSetup();
         return;
      }
      double bid = m_price.Bid();
      double ask = m_price.Ask();
      if (bid <= 0.0 || ask <= 0.0)
      {
         m_status = "Waiting for market price.";
         RefreshSetup();
         return;
      }
      double market = (bid + ask) / 2.0;
      double distance = MathMax(market * 0.0002, 100.0 * m_price.Point());
      double sl = m_price.Normalize(market - distance);
      if (m_lines.CreateSL(sl))
      {
         m_status = "SL created. Drag it to desired level.";
      }
      else
      {
         m_status = "Failed to create SL.";
      }
      RefreshSetup();
   }
   //=================================================================
   // Create Entry
   //=================================================================
   void CreateEntry()
   {
      if (m_lines.HasEntry())
      {
         m_lines.DeleteEntry();
         m_status = "Entry line removed. Market mode.";
         RefreshSetup();
         return;
      }
      if (!m_lines.HasSL())
      {
         m_status = "Create SL first.";
         RefreshSetup();
         return;
      }
      double bid = m_price.Bid();
      double ask = m_price.Ask();
      double sl = m_lines.SL();
      if (bid <= 0.0 || ask <= 0.0)
      {
         m_status = "Waiting for market price.";
         RefreshSetup();
         return;
      }
      double market = (bid + ask) / 2.0;
      bool buy = sl < market;
      double minimum = MathMax(m_price.StopsLevelDistance(), 10.0 * m_price.Point());
      double entry;
      if (buy)
      {
         entry = m_price.Normalize(ask + minimum);
      }
      else
      {
         entry = m_price.Normalize(bid - minimum);
      }
      if (m_lines.CreateEntry(entry))
      {
         m_status = "Entry created. Drag it to choose LIMIT/STOP.";
      }
      else
      {
         m_status = "Failed to create Entry.";
      }
      RefreshSetup();
   }
   //=================================================================
   // Execute
   //=================================================================
   void Execute()
   {
      //--------------------------------------------------------------
      // Read current panel values
      //--------------------------------------------------------------
      if (!ReadRisk())
      {
         RefreshSetup();
         return;
      }
      if (!ReadRR())
      {
         RefreshSetup();
         return;
      }
      //--------------------------------------------------------------
      // Build
      //--------------------------------------------------------------
      if (!m_analyzer.Build(m_setup))
      {
         m_status = m_setup.Error;
         m_panel.Update(m_setup, m_status);
         return;
      }
      //--------------------------------------------------------------
      // Execute ONLY here.
      //--------------------------------------------------------------
      string message;
      bool success = m_orders.Execute(m_setup, InpExecuteInstantIfEntryTooClose, message);
      if (success)
      {
         m_status = message;
         m_lines.DeleteTradingLines();
      }
      else
      {
         m_status = message;
      }
      m_panel.Update(m_setup, m_status);
   }

 public:
   CMoneyManagementEA()
   {
      m_status = "Initializing...";
      m_initialized = false;
      m_editFocused = false;
      m_lastExitAlertDeal = 0;
   }
   //=================================================================
   // Initialize
   //=================================================================
   bool Initialize()
   {
      if (!m_price.Initialize())
      {
         Print("MMEA: price service initialization failed.");
         return false;
      }
      //--------------------------------------------------------------
      // Defaults
      //--------------------------------------------------------------
      m_risk.SetRiskType(MMEA_RISK_PERCENT);
      m_risk.SetRiskValue(0.5);
      m_analyzer.Initialize(m_lines, m_price, m_risk);
      m_analyzer.SetTPRR(1.0);
      //--------------------------------------------------------------
      // Orders
      //--------------------------------------------------------------
      m_orders.Initialize(InpMagicNumber, InpDeviationPoints);
      //--------------------------------------------------------------
      // Chart events & Properties
      //--------------------------------------------------------------
      ChartSetInteger(0, CHART_EVENT_OBJECT_CREATE, true);
      ChartSetInteger(0, CHART_EVENT_OBJECT_DELETE, true);
      ChartSetInteger(0, CHART_SHOW_OBJECT_DESCR, true);
      ChartSetInteger(0, CHART_SHOW_ASK_LINE, true);
      ChartSetInteger(0, CHART_SHOW_BID_LINE, true);
      //--------------------------------------------------------------
      // Panel
      //--------------------------------------------------------------
      m_panel.Create(m_risk.RiskType(), FormatRiskValue(m_risk.RiskValue()), m_analyzer.TPRR());
      //--------------------------------------------------------------
      // Timer
      //--------------------------------------------------------------
      EventSetTimer(1);
      m_initialized = true;
      m_status = "Ready. Create SL / Entry.";
      RefreshSetup();
      return true;
   }
   //=================================================================
   // Deinitialize
   //=================================================================
   void Deinitialize()
   {
      EventKillTimer();
      //--------------------------------------------------------------
      // ONLY delete objects belonging to this EA.
      //--------------------------------------------------------------
      m_lines.DeleteOwnedObjects();
      m_initialized = false;
   }
   //=================================================================
   // Tick
   //=================================================================
   void Tick()
   {
      if (!m_initialized)
         return;
      //--------------------------------------------------------------
      // Tick only updates the live calculation and line descriptions.
      //--------------------------------------------------------------
      RefreshSetup();
   }
   //=================================================================
   // Timer
   //=================================================================
   void Timer()
   {
      if (!m_initialized)
         return;
      RefreshSetup();
   }
   //=================================================================
   // Chart event
   //=================================================================
   void ChartEvent(const int id,
                   const long &lparam,
                   const double &dparam,
                   const string &sparam)
   {
      //--------------------------------------------------------------
      // Track edit focus so shortcuts never interfere with typing.
      //--------------------------------------------------------------
      if (id == CHARTEVENT_CLICK)
      {
         m_editFocused = false;
         return;
      }
      if (id == CHARTEVENT_OBJECT_CLICK && sparam == MMEA_RISK_LABEL)
      {
         m_editFocused = false;
         m_risk.CycleRiskType();
         m_panel.SetRiskType(m_risk.RiskType());
         m_panel.SetEditValue(MMEA_RISK_EDIT, FormatRiskValue(m_risk.RiskValue()));
         m_status = "Risk mode changed.";
         RefreshSetup();
         return;
      }
      if (id == CHARTEVENT_OBJECT_CLICK &&
          (sparam == MMEA_RISK_EDIT || sparam == MMEA_RR_EDIT))
      {
         m_editFocused = true;
         return;
      }
      //--------------------------------------------------------------
      // Keyboard shortcuts (chart must have focus).
      // dparam > 1 represents an auto-repeat while a key is held.
      //--------------------------------------------------------------
      if (id == CHARTEVENT_KEYDOWN)
      {
         if (!InpEnableShortcuts || m_editFocused || dparam > 1.0 ||
             TerminalInfoInteger(TERMINAL_KEYSTATE_MENU) != 0)
            return;

         bool controlPressed = TerminalInfoInteger(TERMINAL_KEYSTATE_CONTROL) != 0;
         bool shiftPressed = TerminalInfoInteger(TERMINAL_KEYSTATE_SHIFT) != 0;

         switch ((int)lparam)
         {
         case 'S':
            if (!controlPressed && !shiftPressed)
               CreateSL();
            return;
         case 'E':
            if (!controlPressed && !shiftPressed)
               CreateEntry();
            return;
         case 'X':
            if (shiftPressed && !controlPressed)
               Execute();
            return;
         case 'C':
            if (!controlPressed && !shiftPressed)
            {
               m_lines.DeleteTradingLines();
               m_status = "Trading lines cleaned.";
               RefreshSetup();
            }
            return;
         case 'D':
            if (!controlPressed && !shiftPressed)
            {
               m_orders.DeleteOurPendingOrders();
               m_status = "Our pending orders deleted.";
               RefreshSetup();
            }
            return;
         case 'Q':
            if (controlPressed && !shiftPressed)
            {
               m_orders.CloseOurPositions();
               m_status = "Our positions closed.";
               RefreshSetup();
            }
            return;
         case 'H':
         {
            if (controlPressed && shiftPressed)
            {
               string message;
               m_orders.CloseHalfOurPositions(message);
               m_status = message;
               RefreshSetup();
            }
            return;
         }
         }
         return;
      }
      //--------------------------------------------------------------
      // Line moved
      //--------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_DRAG || id == CHARTEVENT_OBJECT_CHANGE)
      {
         if (sparam == MMEA_SL_LINE || sparam == MMEA_ENTRY_LINE)
         {
            m_status = "Setup changed.";
            RefreshSetup();
            return;
         }
      }
      //--------------------------------------------------------------
      // Line deleted
      //--------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_DELETE)
      {
         if (sparam == MMEA_SL_LINE || sparam == MMEA_ENTRY_LINE)
         {
            m_status = "Trading line removed.";
            RefreshSetup();
            return;
         }
      }
      //--------------------------------------------------------------
      // Edit finished
      //--------------------------------------------------------------
      if (id == CHARTEVENT_OBJECT_ENDEDIT)
      {
         m_editFocused = false;
         if (sparam == MMEA_RISK_EDIT)
         {
            if (ReadRisk())
            {
               m_status = "Risk updated.";
            }
            RefreshSetup();
            return;
         }
         if (sparam == MMEA_RR_EDIT)
         {
            if (ReadRR())
            {
               m_status = "TP R:R updated.";
            }
            RefreshSetup();
            return;
         }
      }
      //--------------------------------------------------------------
      // Buttons
      //--------------------------------------------------------------
      if (id != CHARTEVENT_OBJECT_CLICK)
         return;
      m_editFocused = false;
      //--------------------------------------------------------------
      // SL
      //--------------------------------------------------------------
      if (sparam == MMEA_SL_BUTTON)
      {
         CreateSL();
      }
      //--------------------------------------------------------------
      // ENTRY
      //--------------------------------------------------------------
      else if (sparam == MMEA_ENTRY_BUTTON)
      {
         CreateEntry();
      }
      //--------------------------------------------------------------
      // EXECUTE
      //--------------------------------------------------------------
      else if (sparam == MMEA_EXECUTE_BUTTON)
      {
         Execute();
      }
      //--------------------------------------------------------------
      // CLEAN
      //--------------------------------------------------------------
      else if (sparam == MMEA_CLEAN_BUTTON)
      {
         m_lines.DeleteTradingLines();
         m_status = "Trading lines cleaned.";
         RefreshSetup();
      }
      //--------------------------------------------------------------
      // CLOSE POSITIONS
      //--------------------------------------------------------------
      else if (sparam == MMEA_CLOSE_POS_BUTTON)
      {
         m_orders.CloseOurPositions();
         m_status = "Our positions closed.";
         RefreshSetup();
      }
      //--------------------------------------------------------------
      // CLOSE HALF POSITIONS
      //--------------------------------------------------------------
      else if (sparam == MMEA_CLOSE_HALF_POS_BUTTON)
      {
         string message;
         m_orders.CloseHalfOurPositions(message);
         m_status = message;
         RefreshSetup();
      }
      //--------------------------------------------------------------
      // DELETE PENDING
      //--------------------------------------------------------------
      else if (sparam == MMEA_CLOSE_PEND_BUTTON)
      {
         m_orders.DeleteOurPendingOrders();
         m_status = "Our pending orders deleted.";
         RefreshSetup();
      }
      //--------------------------------------------------------------
      // Release button
      //--------------------------------------------------------------
      if (ObjectFind(0, sparam) >= 0)
      {
         ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      }
   }

   void TradeTransaction(const MqlTradeTransaction &trans)
   {
      HandleTradeTransaction(trans);
   }
};
//====================================================================
// Global EA
//====================================================================
CMoneyManagementEA g_ea;
//====================================================================
// MT5 events
//====================================================================
int OnInit()
{
   Print("==========================================");
   Print("Money Management EA");
   Print("==========================================");
   if (!g_ea.Initialize())
      return INIT_FAILED;
   return INIT_SUCCEEDED;
}
//--------------------------------------------------------------------
void OnDeinit(const int reason)
{
   g_ea.Deinitialize();
}
//--------------------------------------------------------------------
void OnTick()
{
   g_ea.Tick();
}
//--------------------------------------------------------------------
void OnTimer()
{
   g_ea.Timer();
}
//--------------------------------------------------------------------
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   g_ea.ChartEvent(id, lparam, dparam, sparam);
}
//--------------------------------------------------------------------
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
{
   g_ea.TradeTransaction(trans);
}
//+------------------------------------------------------------------+