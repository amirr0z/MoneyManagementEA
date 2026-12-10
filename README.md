# Money Management EA

A chart-based trading assistant for MetaTrader 5. Create and adjust Stop Loss and Entry levels directly on the chart, preview position size and spread information, and execute market or pending orders from a compact panel.

**User guide:** This README explains how to install, configure, and use the EA. It is not developer or source-code documentation.

> **Risk notice:** The EA can place and close live trades. Test it on a demo account first, verify the calculated volume and SL/TP levels with your broker, and use it only if you understand the risks of trading leveraged products.

## Features

- Visual, draggable Stop Loss and optional Entry lines.
- Automatic BUY/SELL direction detection from the line positions.
- Market and pending order execution.
- Position sizing by fixed lots, account-currency amount, or account-balance percentage.
- Take Profit calculated from a configurable risk-to-reward ratio.
- Configurable spread handling.
- Buttons and optional keyboard shortcuts for common trade-management actions.
- Close all or half of the EA's matching positions and delete its matching pending orders.
- Optional sound alerts when a matching position exits by Stop Loss or Take Profit.

## Installation

### Install the compiled EA (recommended)

1. Open the [latest GitHub Release](https://github.com/amirr0z/MoneyManagementEA/releases/latest).
2. Download **MoneyManagementEA.ex5** from the release assets.
3. In MetaTrader 5, select **File → Open Data Folder**.
4. Copy the downloaded file into **MQL5/Experts/** (or a subfolder such as **MQL5/Experts/MoneyManagementEA/**).
5. In the Navigator, right-click **Expert Advisors** and choose **Refresh**, then attach **MoneyManagementEA** to your chart.
6. Enable **Algo Trading** if you want the EA to send trade requests.

### Compile from source

1. Download or clone this repository.
2. Copy **MoneyManagementEA.mq5** and all accompanying **.mqh** files into the same folder under **MQL5/Experts/MoneyManagementEA/**.
3. Open **MoneyManagementEA.mq5** in MetaEditor and compile it with **F7**.
4. In MetaTrader 5, refresh the Navigator and attach the EA to your chart.

Keep the source files together. The EA uses the .mqh files in its own folder. Published GitHub Releases include an automatically compiled **.ex5** build.

## Using the chart panel

| Control | What it does |
| --- | --- |
| **Risk L / Risk $ / Risk %** | Click the label to cycle through the three risk modes. The order is **Risk % → Risk L → Risk $ → Risk %**. Each mode keeps its own value while the EA is running. |
| **Risk value field** | Enter the value for the selected risk mode. Invalid values are rejected and the last valid value is restored. |
| **R:R field** | Set the Take Profit risk-to-reward ratio. For example, **2.0** targets a reward distance twice the Stop Loss distance, before the configured TP spread adjustment. |
| **SL** | Create a Stop Loss line if one does not exist. Drag it to the desired price. Click **SL** again to remove it. Removing the SL also removes the Entry line. |
| **ENT** | Create an Entry line (an SL must exist first). Drag it to the desired price. Click **ENT** again to remove it and return to market-entry mode. |
| **WAITING / BUY / SELL / BUY LIMIT / SELL LIMIT / BUY STOP / SELL STOP** | Shows the currently detected order type. Click it to attempt execution of the displayed setup. WAITING means the EA has not determined an order type; always check the status text and review the setup before executing. |
| **CLR** | Remove the EA's SL and Entry lines from the chart. It does not close positions or delete pending orders. |
| **DEL** | Delete pending orders belonging to this EA on the current chart symbol. |
| **CLS** | Close open positions belonging to this EA on the current chart symbol. |
| **HLF** | Close approximately half of each matching open position, respecting the broker's minimum volume and volume step. A position may be skipped if a valid partial close and valid remaining volume are not possible. |
| **Lots** | Displays the currently calculated order volume. |
| **Sprd** | Displays the spread used by the EA, in points, according to the selected spread mode. |
| **Status text** | Displays the current setup state, validation messages, and trade-operation result. |

### Basic workflow

1. Attach the EA to the symbol you intend to trade.
2. Choose a risk mode and enter the desired risk value.
3. Click **SL** and drag the Stop Loss line to your intended stop level.
4. Optionally click **ENT** and drag the Entry line:
   - Without an Entry line, the EA prepares a market order using the current market price.
   - With an Entry line, the EA determines BUY LIMIT, BUY STOP, SELL LIMIT, or SELL STOP from the Entry price relative to the market.
5. Set the **R:R** value.
6. Review the displayed order type, Lots, spread, and setup status.
7. Click the execution button only when the setup is correct.

The EA determines direction from the relationship between Entry and SL: an SL below Entry indicates BUY; an SL above Entry indicates SELL. For a market setup, the SL's position relative to the current bid/ask determines the direction.

**Important:** The EA calculates and validates the setup continuously, but it sends an order only when you click the execution button or use its execution shortcut.

## Risk modes

The risk label cycles through three modes:

| Label | Meaning | Example |
| --- | --- | --- |
| **Risk L** | Uses the entered value as the fixed trade volume in lots. | **0.10** means 0.10 lots. |
| **Risk $** | Uses the entered amount as the intended monetary risk in the account's deposit currency. | **25** means 25 units of the account currency. |
| **Risk %** | Uses a percentage of the account balance as the intended monetary risk. | **1.0** means 1% of balance. |

Initial values are **0.10 lots**, **10.0 account-currency units**, and **0.5%**, respectively. The initial active mode is **Risk %**.

For amount and percentage modes, the EA calculates volume from the distance between Entry and the actual spread-adjusted Stop Loss. Volume is rounded down to the broker's permitted volume step, so the resulting monetary risk can be lower than the target. In fixed-lot mode, the entered volume is used (subject to symbol volume rules), and the displayed risk is calculated from that volume and the Stop Loss.

- Risk values must be greater than zero.
- Risk percentage cannot exceed 100%.
- Fixed lots must be within the symbol's minimum and maximum volume limits.
- Lot values are normalized to the symbol's volume step.
- The **Risk $** label means the account's deposit currency; it is not necessarily USD.

## Inputs and settings

Open the EA's **Inputs** tab after attaching it to a chart.

### Trading

| Setting | Default | Description |
| --- | --- | --- |
| **InpMagicNumber** | **26090101** | Magic number used to identify this EA's trades. Trade-management buttons only target positions and pending orders matching this magic number and the current chart symbol. Use a distinct value if you run separate instances or other EAs. |
| **InpDeviationPoints** | **20** | Maximum price deviation, in points, configured for trade requests. |

### Keyboard

| Setting | Default | Description |
| --- | --- | --- |
| **InpEnableShortcuts** | **true** | Enables or disables the keyboard shortcuts listed below. Panel buttons continue to work when shortcuts are disabled. |

### Exit Alerts

| Setting | Default | Description |
| --- | --- | --- |
| **InpSLTPAlert** | **true** | Enables sound alerts when one of this EA's positions on the current symbol exits due to Stop Loss or Take Profit. |
| **InpSLTPSound** | **alert.wav** | Sound file played for those exits. The file must be available to MetaTrader 5. Leave empty to play no sound. |

### Spread

| Setting | Default | Description |
| --- | --- | --- |
| **InpSpreadMode** | **MMEA_SPREAD_AUTO** | Selects how spread is obtained: **AUTO** uses the current bid/ask spread; **MANUAL** uses the value below; **IGNORE** uses zero spread for the EA's spread adjustment. |
| **InpManualSpreadPoints** | **0.0** | Spread value in points when spread mode is MANUAL. Negative values are treated as zero. |
| **InpTPSpreadMode** | **MMEA_TP_SPREAD_IGNORE** | Controls the spread adjustment applied to Take Profit: **CLOSER** moves TP closer by the selected spread; **ADD** moves TP farther away by the selected spread; **IGNORE** leaves the calculated TP unchanged. |

The selected spread is also used to move the actual Stop Loss farther from Entry: for BUY setups it moves the SL lower, and for SELL setups it moves the SL higher. Choosing TP spread mode **IGNORE** does not disable this SL adjustment; choose spread mode **IGNORE** if you want the EA's spread adjustment distance to be zero.

### Pending Orders

| Setting | Default | Description |
| --- | --- | --- |
| **InpExecuteInstantIfEntryTooClose** | **true** | If an Entry is too close to the market for a pending order, or the broker rejects the pending order for a price-related reason, the EA may fall back to a market order. Set to **false** to disable this fallback. Review the resulting order type and status before execution. |

### Lines

| Setting | Default | Description |
| --- | --- | --- |
| **InpSLColor** | **clrRed** | Stop Loss line color. |
| **InpEntryColor** | **clrDodgerBlue** | Entry line color. |
| **InpLineWidth** | **2** | Width of the SL and Entry lines. |
| **InpLineStyle** | **STYLE_SOLID** | Line style. |

### Panel

| Setting | Default | Description |
| --- | --- | --- |
| **InpPanelCorner** | **MMEA_PANEL_UPPER_RIGHT** | Selects the panel's chart corner: upper-left, upper-right, lower-left, or lower-right. |
| **InpUIScale** | **1.0** | Scales the panel size and its contents. |
| **InpPanelBackgroundColor** | **clrBlack** | Panel background color. |
| **InpPanelBorderColor** | **clrDimGray** | Panel border and button border color. |
| **InpPanelTextColor** | **clrWhite** | Panel label text color. |
| **InpButtonBackgroundColor** | **C'62,62,62'** | Button background color. |
| **InpButtonTextColor** | **clrWhite** | Button text color. |
| **InpEditBackgroundColor** | **DimGray** | Risk and R:R input background color. |
| **InpEditTextColor** | **clrWhite** | Risk and R:R input text color. |

## Keyboard shortcuts

Shortcuts are enabled by default. They work when the chart has focus and an input field is not being edited. The execution and position-closing actions require modifier keys to reduce accidental activation. Execution uses Shift + X rather than Ctrl + X to avoid conflicts with MetaEditor's Cut shortcut.

| Key | Action |
| --- | --- |
| **S** | Create or remove the Stop Loss line. |
| **E** | Create or remove the Entry line. |
| **Shift + X** | Execute the currently prepared setup. |
| **C** | Clear the SL and Entry lines. |
| **D** | Delete matching pending orders. |
| **Shift + Q** | Close matching open positions. |
| **Ctrl + Shift + Q** | Partially close matching positions (approximately half). |

If shortcuts are disabled through **InpEnableShortcuts**, these keys do nothing; the on-panel buttons remain available.

## Trade management scope

The **DEL**, **CLS**, and **HLF** actions are restricted to the current chart symbol and the configured **InpMagicNumber**. They do not intentionally manage trades from other symbols or other magic numbers.

- **DEL** deletes matching pending orders.
- **CLS** closes matching open positions.
- **HLF** attempts to close half of each matching position. The amount is rounded down to the broker's volume step, and the EA requires both the closed portion and remaining position to meet the broker's minimum volume.

Always verify the account, symbol, magic number, and open trades before using bulk management buttons.

## Troubleshooting

- **Panel shows WAITING:** Check that an SL line exists and that the SL/Entry relationship is valid. For market setups, make sure the SL is not inside the current spread.
- **Entry button does nothing useful:** Create an SL first. The Entry line is optional.
- **Order is rejected:** Check the broker's minimum stop distance, volume limits, trading session, available margin, and whether Algo Trading is enabled. Read the status message and the Experts/Journal tabs.
- **Calculated lots are zero:** The target risk may be too small for the symbol's minimum volume, or the SL distance/price data may be invalid.
- **No positions are closed or orders deleted:** Confirm that the trades belong to the current symbol and use the configured magic number.
- **No sound is played:** Check **InpSLTPAlert**, the sound filename, and MetaTrader 5's sound settings.

## Support and source

- **Repository:** [MoneyManagementEA on GitHub](https://github.com/amirr0z/MoneyManagementEA)
- **Issues and bug reports:** [Open an issue](https://github.com/amirr0z/MoneyManagementEA/issues)
