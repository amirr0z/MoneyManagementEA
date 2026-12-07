#ifndef __MMEA_SETUP_ANALYZER_MQH__
#define __MMEA_SETUP_ANALYZER_MQH__
#include "Config.mqh"
#include "LineManager.mqh"
#include "PriceService.mqh"
#include "RiskManager.mqh"
#include "TradeSetup.mqh"

//====================================================================
// Setup analyzer
//====================================================================
class CMMSetupAnalyzer
{
 private:
   CMMLineManager *m_lines;
   CMMPriceService *m_price;
   CMMRiskManager *m_risk;
   double m_tpRR;

 public:
   CMMSetupAnalyzer()
   {
      m_lines = NULL;
      m_price = NULL;
      m_risk = NULL;
      m_tpRR = 2.0;
   }
   void Initialize(CMMLineManager &lines, CMMPriceService &price, CMMRiskManager &risk)
   {
      m_lines = &lines;
      m_price = &price;
      m_risk = &risk;
   }
   void SetTPRR(const double value)
   {
      m_tpRR = MathMax(0.01, value);
   }
   double TPRR() const
   {
      return m_tpRR;
   }
   bool Build(CMMTradeSetup &setup)
   {
      setup.Reset();
      if (m_lines == NULL || m_price == NULL || m_risk == NULL)
      {
         setup.Error = "Analyzer not initialized.";
         return false;
      }
      setup.HasSL = m_lines.HasSL();
      setup.HasEntry = m_lines.HasEntry();
      setup.RiskType = m_risk.RiskType();
      setup.RiskValue = m_risk.RiskValue();
      setup.RiskPercent = setup.RiskType == MMEA_RISK_PERCENT ? setup.RiskValue : 0.0;
      setup.SpreadPoints = m_price.SpreadPoints();
      //--------------------------------------------------------------
      // SL required
      //--------------------------------------------------------------
      if (!setup.HasSL)
      {
         setup.Error = "SL line is required.";
         return false;
      }
      setup.SL = m_lines.SL();
      if (setup.SL <= 0.0)
      {
         setup.Error = "Invalid SL.";
         return false;
      }
      //--------------------------------------------------------------
      // Entry
      //--------------------------------------------------------------
      if (setup.HasEntry)
      {
         setup.Entry = m_lines.Entry();
         if (setup.Entry <= 0.0)
         {
            setup.Error = "Invalid Entry.";
            return false;
         }
      }
      else
      {
         double bid = m_price.Bid();
         double ask = m_price.Ask();
         if (bid <= 0.0 || ask <= 0.0)
         {
            setup.Error = "No valid market price.";
            return false;
         }
         //-----------------------------------------------------------
         // Determine BUY / SELL from SL.
         //-----------------------------------------------------------
         if (setup.SL < bid)
         {
            setup.Direction = MMEA_DIRECTION_BUY;
            setup.OrderType = ORDER_TYPE_BUY;
            setup.Entry = ask;
         }
         else if (setup.SL > ask)
         {
            setup.Direction = MMEA_DIRECTION_SELL;
            setup.OrderType = ORDER_TYPE_SELL;
            setup.Entry = bid;
         }
         else
         {
            setup.Error = "SL is inside the spread.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Pending direction
      //--------------------------------------------------------------
      if (setup.HasEntry)
      {
         if (setup.SL < setup.Entry)
         {
            setup.Direction = MMEA_DIRECTION_BUY;
         }
         else if (setup.SL > setup.Entry)
         {
            setup.Direction = MMEA_DIRECTION_SELL;
         }
         else
         {
            setup.Error = "Entry and SL cannot be equal.";
            return false;
         }
         double bid = m_price.Bid();
         double ask = m_price.Ask();
         if (setup.Direction == MMEA_DIRECTION_BUY)
         {
            if (setup.Entry > ask)
            {
               setup.OrderType = ORDER_TYPE_BUY_STOP;
            }
            else
            {
               setup.OrderType = ORDER_TYPE_BUY_LIMIT;
            }
         }
         else
         {
            if (setup.Entry < bid)
            {
               setup.OrderType = ORDER_TYPE_SELL_STOP;
            }
            else
            {
               setup.OrderType = ORDER_TYPE_SELL_LIMIT;
            }
         }
      }
      //--------------------------------------------------------------
      // Validate direction
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         if (setup.SL >= setup.Entry)
         {
            setup.Error = "BUY SL must be below Entry.";
            return false;
         }
      }
      else
      {
         if (setup.SL <= setup.Entry)
         {
            setup.Error = "SELL SL must be above Entry.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Raw SL distance
      //--------------------------------------------------------------
      setup.RiskDistance = MathAbs(setup.Entry - setup.SL);
      if (setup.RiskDistance < m_price.Point())
      {
         setup.Error = "SL distance is too small.";
         return false;
      }
      //--------------------------------------------------------------
      // TP based on R:R
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         setup.TP = m_price.Normalize(setup.Entry + setup.RiskDistance * m_tpRR);
      }
      else
      {
         setup.TP = m_price.Normalize(setup.Entry - setup.RiskDistance * m_tpRR);
      }

      //--------------------------------------------------------------
      // Spread adjustment
      //
      // SL behavior remains unchanged:
      // BUY  -> SL further away
      // SELL -> SL further away
      //
      // TP behavior is configurable:
      // CLOSER -> TP moves closer by spread
      // ADD    -> TP moves farther away by spread
      // IGNORE -> TP is not affected by spread
      //--------------------------------------------------------------
      double spread = m_price.SpreadDistance();
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         // SL: existing behavior
         setup.ActualSL = m_price.Normalize(setup.SL - spread);
         // TP: configurable behavior
         switch (InpTPSpreadMode)
         {
         case MMEA_TP_SPREAD_CLOSER:
            setup.ActualTP = m_price.Normalize(setup.TP - spread);
            break;
         case MMEA_TP_SPREAD_ADD:
            setup.ActualTP = m_price.Normalize(setup.TP + spread);
            break;
         case MMEA_TP_SPREAD_IGNORE:
            setup.ActualTP = setup.TP;
            break;
         }
      }
      else
      {
         // SL: existing behavior
         setup.ActualSL = m_price.Normalize(setup.SL + spread);
         // TP: configurable behavior
         switch (InpTPSpreadMode)
         {
         case MMEA_TP_SPREAD_CLOSER:
            setup.ActualTP = m_price.Normalize(setup.TP + spread);
            break;
         case MMEA_TP_SPREAD_ADD:
            setup.ActualTP = m_price.Normalize(setup.TP - spread);
            break;
         case MMEA_TP_SPREAD_IGNORE:
            setup.ActualTP = setup.TP;
            break;
         }
      }
      //--------------------------------------------------------------
      // Validate actual levels
      //--------------------------------------------------------------
      if (setup.Direction == MMEA_DIRECTION_BUY)
      {
         if (setup.ActualSL >= setup.Entry)
         {
            setup.Error = "Spread-adjusted BUY SL invalid.";
            return false;
         }
         if (setup.ActualTP <= setup.Entry)
         {
            setup.Error = "Spread-adjusted BUY TP invalid.";
            return false;
         }
      }
      else
      {
         if (setup.ActualSL <= setup.Entry)
         {
            setup.Error = "Spread-adjusted SELL SL invalid.";
            return false;
         }
         if (setup.ActualTP >= setup.Entry)
         {
            setup.Error = "Spread-adjusted SELL TP invalid.";
            return false;
         }
      }
      //--------------------------------------------------------------
      // Calculate risk using the ACTUAL SL.
      //
      // This is important because this is the SL that will actually
      // be sent to the broker.
      //--------------------------------------------------------------
      ENUM_ORDER_TYPE marketDirection = setup.Direction == MMEA_DIRECTION_BUY ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      setup.Lots = m_risk.CalculateLots(marketDirection, setup.Entry, setup.ActualSL);
      if (setup.Lots <= 0.0)
      {
         setup.Error = "Calculated lot size is below minimum.";
         return false;
      }
      setup.RiskMoney = m_risk.CalculateRiskMoney(marketDirection, setup.Entry, setup.ActualSL, setup.Lots);
      if (setup.RiskMoney <= 0.0)
      {
         setup.Error = "Unable to calculate monetary risk.";
         return false;
      }
      setup.Valid = true;
      return true;
   }
};
#endif