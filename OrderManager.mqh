#ifndef __MMEA_ORDER_MANAGER_MQH__
#define __MMEA_ORDER_MANAGER_MQH__
#include "Config.mqh"
#include "TradeSetup.mqh"
#include <Trade/Trade.mqh>

//====================================================================
// Order manager
//====================================================================
class CMMOrderManager
{
 private:
   CTrade m_trade;
   ulong m_magic;
   int m_deviation;

 public:
   void Initialize(const ulong magic,
                   const int deviation)
   {
      m_magic = magic;
      m_deviation = deviation;
      m_trade.SetExpertMagicNumber(m_magic);
      m_trade.SetDeviationInPoints(m_deviation);
      m_trade.SetAsyncMode(false);
   }
   bool IsPendingType(const ENUM_ORDER_TYPE type) const
   {
      return type == ORDER_TYPE_BUY_LIMIT || type == ORDER_TYPE_SELL_LIMIT || type == ORDER_TYPE_BUY_STOP || type == ORDER_TYPE_SELL_STOP;
   }
   bool IsOurPosition(const ulong ticket) const
   {
      if (!PositionSelectByTicket(ticket))
         return false;
      string symbol = PositionGetString(POSITION_SYMBOL);
      ulong magic = (ulong)PositionGetInteger(POSITION_MAGIC);
      return symbol == _Symbol && magic == m_magic;
   }
   bool IsOurPending(const ulong ticket) const
   {
      if (!OrderSelect(ticket))
         return false;
      string symbol = OrderGetString(ORDER_SYMBOL);
      ulong magic = (ulong)OrderGetInteger(ORDER_MAGIC);
      ENUM_ORDER_TYPE type = (ENUM_ORDER_TYPE)
          OrderGetInteger(ORDER_TYPE);
      return symbol == _Symbol && magic == m_magic && IsPendingType(type);
   }
   bool ExecuteMarket(const CMMTradeSetup &setup, string &message)
   {
      ResetLastError();
      bool result = false;

      if (setup.Direction == MMEA_DIRECTION_BUY)
         result = m_trade.Buy(setup.Lots, _Symbol, 0.0, setup.ActualSL, setup.ActualTP, "MMEA");
      else
         result = m_trade.Sell(setup.Lots, _Symbol, 0.0, setup.ActualSL, setup.ActualTP, "MMEA");

      if (!result)
      {
         message = "Market order failed: " + IntegerToString((int)m_trade.ResultRetcode()) + " - " + m_trade.ResultRetcodeDescription();
         return false;
      }
      message = setup.Direction == MMEA_DIRECTION_BUY ? "BUY executed." : "SELL executed.";
      return true;
   }
   bool ExecutePending(const CMMTradeSetup &setup, string &message)
   {
      ResetLastError();
      bool result = false;
      switch (setup.OrderType)
      {
      case ORDER_TYPE_BUY_LIMIT:
         result = m_trade.BuyLimit(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_SELL_LIMIT:
         result = m_trade.SellLimit(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_BUY_STOP:
         result = m_trade.BuyStop(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      case ORDER_TYPE_SELL_STOP:
         result = m_trade.SellStop(setup.Lots, setup.Entry, _Symbol, setup.ActualSL, setup.ActualTP, ORDER_TIME_GTC, 0, "MMEA");
         break;
      default:
         message = "Unsupported pending order type.";
         return false;
      }
      if (!result)
      {
         message = "Pending order failed: " + IntegerToString((int)m_trade.ResultRetcode()) + " - " + m_trade.ResultRetcodeDescription();
         return false;
      }
      message = "Pending order placed.";
      return true;
   }
   bool IsPriceTooClose(const CMMTradeSetup &setup) const
   {
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if (bid <= 0.0 || ask <= 0.0)
      {
         return false;
      }
      double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
      double minimum = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * point;
      if (minimum <= 0.0)
         minimum = point;
      double market = setup.Direction == MMEA_DIRECTION_BUY ? ask : bid;
      return MathAbs(setup.Entry - market) < minimum;
   }
   bool IsPriceRelatedRetcode() const
   {
      uint code = m_trade.ResultRetcode();
      return code == TRADE_RETCODE_INVALID_PRICE || code == TRADE_RETCODE_INVALID_STOPS || code == TRADE_RETCODE_PRICE_OFF || code == TRADE_RETCODE_REQUOTE || code == TRADE_RETCODE_PRICE_CHANGED;
   }
   bool Execute(const CMMTradeSetup &setup, const bool instantFallback, string &message)
   {
      if (!setup.Valid)
      {
         message = "Invalid setup.";
         return false;
      }
      //--------------------------------------------------------------
      // Market order
      //--------------------------------------------------------------
      if (!setup.HasEntry)
      {
         return ExecuteMarket(setup, message);
      }
      //--------------------------------------------------------------
      // Pending order
      //--------------------------------------------------------------
      bool tooClose = IsPriceTooClose(setup);
      if (tooClose && instantFallback)
      {
         return ExecuteMarket(setup, message);
      }
      //--------------------------------------------------------------
      // Try pending
      //--------------------------------------------------------------
      if (ExecutePending(setup, message))
      {
         return true;
      }
      //--------------------------------------------------------------
      // Fallback only for price-related rejection.
      //--------------------------------------------------------------
      if (instantFallback && IsPriceRelatedRetcode())
      {
         string fallbackMessage;
         if (ExecuteMarket(setup, fallbackMessage))
         {
            message = "Pending rejected/too close -> " + "executed at market.";
            return true;
         }
         message = fallbackMessage;
      }
      return false;
   }
   void CloseOurPositions()
   {
      m_trade.SetExpertMagicNumber(m_magic);
      for (int i = PositionsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if (ticket == 0)
            continue;
         if (!IsOurPosition(ticket))
            continue;
         if (!m_trade.PositionClose(ticket))
         {
            Print("MMEA: failed to close position ", ticket, " : ", m_trade.ResultRetcodeDescription());
         }
      }
   }
   //=================================================================
   // Close half of each owned position
   //=================================================================
   bool CloseHalfOurPositions(string &message)
   {
      m_trade.SetExpertMagicNumber(m_magic);

      int found = 0;
      int closed = 0;
      int failed = 0;
      string lastError = "";

      double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double volumeStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      if (minVolume <= 0.0 || volumeStep <= 0.0)
      {
         message = "Half close failed: invalid symbol volume settings.";
         return false;
      }

      int volumeDigits = 0;
      while (volumeDigits < 8 &&
             MathAbs(volumeStep - NormalizeDouble(volumeStep, volumeDigits)) > 0.000000001)
      {
         volumeDigits++;
      }

      ENUM_ACCOUNT_MARGIN_MODE marginMode =
         (ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE);

      for (int i = PositionsTotal() - 1; i >= 0; i--)
      {
         ulong ticket = PositionGetTicket(i);
         if (ticket == 0 || !IsOurPosition(ticket))
            continue;

         found++;
         double positionVolume = PositionGetDouble(POSITION_VOLUME);
         ENUM_POSITION_TYPE positionType =
            (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);

         // Round down to the broker's volume step so we never close
         // more than half of the current position.
         double closeVolume =
            MathFloor((positionVolume * 0.5) / volumeStep + 1e-10) * volumeStep;
         closeVolume = NormalizeDouble(closeVolume, volumeDigits);
         double remainingVolume =
            NormalizeDouble(positionVolume - closeVolume, volumeDigits);

         // Keep both the closing deal and the remaining position valid.
         if (closeVolume < minVolume || remainingVolume < minVolume)
         {
            failed++;
            lastError = "Position volume is too small for a valid half close (ticket " +
                        (string)ticket + ").";
            continue;
         }

         bool requestSent = false;
         if (marginMode == ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
         {
            requestSent = m_trade.PositionClosePartial(ticket, closeVolume);
         }
         else
         {
            // Netting accounts reduce a position with an opposite deal.
            if (positionType == POSITION_TYPE_BUY)
               requestSent = m_trade.Sell(closeVolume, _Symbol, 0.0, 0.0, 0.0, "MMEA half close");
            else
               requestSent = m_trade.Buy(closeVolume, _Symbol, 0.0, 0.0, 0.0, "MMEA half close");
         }

         uint retcode = m_trade.ResultRetcode();
         if (requestSent &&
             (retcode == TRADE_RETCODE_DONE || retcode == TRADE_RETCODE_DONE_PARTIAL))
         {
            closed++;
         }
         else
         {
            failed++;
            lastError = "Ticket " + (string)ticket + ": " +
                        m_trade.ResultRetcodeDescription();
            Print("MMEA: half close failed for position ", ticket, " : ",
                  m_trade.ResultRetcodeDescription());
         }
      }

      if (found == 0)
      {
         message = "No matching open positions to partially close.";
         return false;
      }

      if (failed == 0)
      {
         message = "Half close completed: " + IntegerToString(closed) +
                   " position(s) partially closed.";
         return closed > 0;
      }

      message = "Half close: " + IntegerToString(closed) + " succeeded, " +
                IntegerToString(failed) + " failed. " + lastError;
      return closed > 0;
   }
   void DeleteOurPendingOrders()
   {
      m_trade.SetExpertMagicNumber(m_magic);
      for (int i = OrdersTotal() - 1; i >= 0; i--)
      {
         ulong ticket = OrderGetTicket(i);
         if (ticket == 0)
            continue;
         if (!IsOurPending(ticket))
            continue;
         if (!m_trade.OrderDelete(ticket))
         {
            Print("MMEA: failed to delete pending ", ticket, " : ", m_trade.ResultRetcodeDescription());
         }
      }
   }
};
#endif