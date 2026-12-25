# Using the Blood Shrine

[Installation](../README.md#install-or-update) · [Income](#how-income-works) · [Commands](#commands)

Click the **crowned Fish King** on the minimap to open or close the panel. The icon starts on the lower-left edge. Drag it around the rim to choose a spot for this character. Your choice survives tithe resets and new tracking periods.

You can also type `/shrine` or `/tithe`. Drag the panel to move it or press Escape to close it.

![The King's Ledger with sample daily, weekly and total figures](screenshots/overview.png)

## The King's Ledger

The Fish King calls your earnings **Your catch**. Your guild bank deposits are **Tribute paid**. The remaining balance is **Tithe owed**. The King delivers his verdict beneath the ledger based on your **Total**.

| Tide | What it covers |
| --- | --- |
| Daily | Since WoW's most recent daily reset |
| Weekly | Since WoW's most recent weekly reset |
| Total | Since tracking began or you started a new tracking period |

Each payment counts toward all three tides. Read the rows separately. In the preview, the character earned 38g 65s in net income today. At 10%, the daily tithe is 3g 86s 50c. Paying 1g leaves **2g 86s 50c**. That same payment reduces the weekly and total balances by 1g each. Extra payments carry forward within each active period.

**Royal pardons.** Click **Reset** beside a tide, then confirm. That tithe starts at zero and uses only income and payments from that point, even when you change the rate or income basis. The pardon also clears any extra credit for that tide. Your other balances, earnings and payment history stay intact. **Reset all tithes** does the same for all three at once.

## Tithe Settings

- **The King's tithe** starts at 10% of gross income. Set a rate from 0 to 100 with up to two decimal places. Click an [income row](screenshots/settings.png) to choose what the King taxes. At 0%, the ledger tracks earnings and deposits with no tithe due.
- **Show tithe owed** controls the remaining balance and the King's demands. Turn it off for [a quieter ledger](screenshots/quiet.png). Turn it back on to see your balances again.
- **Bank reminders** start off. Enable them for a private demand when you open the guild bank with a total still owed. Hiding the balance also silences reminders.

## Blood Offerings

![Blood Offerings with simulated guild bank deposits](screenshots/donations.png)

Open **Blood Offerings** for your lifetime tribute and a list of deposits, newest first. Use **Older scroll** and **Newer scroll** to browse. Each entry shows its local date, time, amount and source. Versions before 0.3 saved only a combined donation amount, shown as **Previous total**.

Deposit gold normally through the bank dialog or drag coins into the guild bank. Leave it open until the private receipt appears. The shrine starts with your own deposits while the addon is running. It does not import past bank logs.

If a gift is missing, check **Blood Offerings** before adding it with `/tithe paid 2g 5s`. This records a manual entry at the time of the correction. It can reclassify up to the amount in **Other costs**. During the bank visit the addon blocks manual entries matching a pending or automatically counted deposit.

### Item offerings

Wait for the guild bank tab to load, then deposit the item and keep that tab open until your receipt appears. A flask worth **1g** pays **1g** toward each outstanding tithe. A stack of four pays **4g**. The King takes no percentage of a gift. **Gold in**, **Gold out** and **Other costs** stay the same.

A manual unit price takes priority, followed by local TSM. In Query and Share modes the shrine can use the newest saved TSM report immediately and check for a newer price. If none is available it records Auctionator's estimate or the vendor value while waiting. **Set price** indicates an unpriced item. A strictly newer reply can update the pending entry in place. A manual edit or skip cancels that entry's pending adjustment. Select **Use guild price** to apply an available report or ask for one on a particular entry.

1. Open **Blood Offerings** with `/tithe offerings`. Hover over an item for the price source and value per unit.
2. Click the item and enter the price of **one** unit, such as `1g`. Choose **Save price** to recalculate that entry and remember the price for future deposits and withdrawals on this character. Other past entries keep their recorded prices.
3. Choose **Use auto** to forget the saved price and recalculate the selected gift automatically. Enter `0c` and save to skip a single gift while keeping your saved price.

![Setting the price per flask for a stack of four](screenshots/appraisal.png)

The shrine matches opposite quantity changes across your bags and the open tab within one second. Wait for a loaded tab and a receipt before switching tabs or closing the bank. Concurrent changes to the same item can mask a transfer or cause a false match. Nothing is imported from past bank logs. Check **Blood Offerings** first. Use `/tithe item 4g` for a missed deposit or `/tithe withdraw 4g` for a missed withdrawal, specifying the **whole stack value**. Undo the last manual adjustment with `/tithe undo`.

### Guild prices and withdrawals

Open **Guild prices** or type `/tithe prices`. The selected modes and sources are underlined. A withdrawal deducts its full value from your character's tribute, allowing negative net tribute. For example, deposit 10 units worth 2s each, then withdraw 4 at the same value. Net tribute is 12s. Click **New withdrawals** to log future withdrawals without changing tribute. Recorded transfers keep the policy active at the time. Gold withdrawals and other characters' transfers are outside this feature.

| Mode | Behavior |
| --- | --- |
| Off | No communication. Local TSM can still price items. |
| Receive only | Save guild reports passively. Click **Use guild price** on a transfer to apply a saved value. |
| Query | Use saved TSM prices and ask for updates. Never answer queries. |
| Share | Also answer matching requests from local TSM or your newest saved report. Keep answers to guild requests you heard. |

Both players need this build, the same guild, market and source. Select **DBMarket** for a weighted estimate, **DBRecent** for the latest snapshot estimate or **DBMinBuyout** for the snapshot minimum. TSM data may be stale. Guild responses are self-reported. Use Query or Share only in a guild you trust. The addon never sends amounts owed, balances, stack sizes or transfer directions. Guild members with compatible listeners can see the item ID, sender and request time.

### Saved prices and offline readers

Select an item ID in **Guild prices** and hover over **Saved prices** for the latest observation per original reader, ordered by time. Click it to print the same list privately. The timestamp is when that player read TSM. The TSM snapshot itself may be older. Hover over a transfer in **Blood Offerings** to see the original reader, date and any relay.

With a missing local TSM price, the best saved report applies immediately in Query or Share mode. A guild lookup can improve the estimate during the next 20 seconds. A newer read wins even if its price is lower. Equal times keep the current value. Later checks do not revalue completed entries. Requests for the same item are grouped and limited to one per minute.

Each character saves prices separately by guild, market, item and TSM source. The book keeps up to 32 readers per item and 1,000 item/source combinations across guilds, evicting older data at capacity. No age cutoff applies, so check dates on rarely traded items. Changing modes or reloading clears pending messages. Saved reports survive. Earlier versions had no persistent guild price book. Recording starts with this version.

**Test with three guildmates**

1. On Y with TSM and X without TSM, select **Share** and **DBMarket**. Have X enter `4306` and click **Check guild price**. Verify Y's price and read time on X.
2. Have Y go offline and X run `/reload`. X must remain online in Share mode.
3. On Z without TSM, select **Query** or **Share** with the same source and check `4306`. Z should see Y's original price and date via X, unless Z has a newer price. Try a Silk Cloth deposit or withdrawal and inspect the tooltip.
4. If everyone holding a saved price is offline, Z keeps its existing estimate. The addon has no central server and cannot query an offline client.

## Who is the Fish King?

Open **The Fish King** or type `/shrine king` to see the crowned tyrant and read the fate of Saltbell. You can visit this page with the balance hidden. Reading the story leaves your ledger unchanged.

![The Fish King's portrait, full title and the legend of Saltbell](screenshots/king.png)

## How income works

**Class spell training comes out of earnings before your rate applies.** Earn 10g and spend 2g learning a class spell, and the shrine uses 8g. At 10%, that gives you a tithe of **80s**. A 30s bank offering brings the remaining tithe to **50s**.

| Basis | What counts |
| --- | --- |
| Gross income | All money received, minus excluded transfers and class spell costs |
| Net income | Gross income minus **Other costs**. Class spells are already deducted. Guild bank offerings reduce the tithe separately. |
| Loot + quests | Your share of looted coins plus quest cash rewards, minus class spell costs |

Open [Tithe Settings](screenshots/settings.png) to check **Class spells**. The shrine automatically recognizes class spells and rank upgrades bought from a trainer. Riding, profession training and pet skills stay outside this category. Leave the trainer open until your money and spellbook update.

If a spell was missed, enter its price and click **Mark spell cost**, or type `/shrine spells 2g`. This moves the amount from **Other costs** to **Class spells** and leaves net income unchanged. Each period can only use spending recorded in that period. Older versions saved spending without identifying spell purchases, so past costs need a manual correction.

Gifts, alt transfers, refunds and withdrawals can look like income. In **Tithe Settings**, enter an amount like `2g 5s` and click **Exclude transfer** to remove it from gross and net income. **Undo edit** reverses the latest manual correction or exclusion and preserves automatic deposits.

The addon rounds down to whole copper on the running tithe, so small rewards add up. A loss or extra donation leaves zero remaining. Changing the rate applies it to income since the start of each tithe.

## Commands

All commands work with either `/shrine` or `/tithe`.

| Command | Action |
| --- | --- |
| `/shrine` | Open or close the panel |
| `/shrine offerings` | Open the offering history |
| `/shrine king` | Open the Fish King's story |
| `/tithe donations` or `/tithe settings` | Open that tab |
| `/tithe status` | Show all three periods privately |
| `/tithe daily`, `/tithe weekly`, `/tithe total` | Show one period |
| `/tithe goals off`, `/tithe reminders off` | Hide the tithe owed or silence reminders. Use `on` to restore. |
| `/tithe rate 7.5` | Set a personal rate of 7.5% |
| `/tithe basis net` | Select `gross`, `net` or `loot` |
| `/tithe paid 2g 5s` | Correct a missed gold deposit |
| `/tithe item 4g` | Add the total value of a missed item deposit |
| `/tithe withdraw 4g` | Deduct a missed item withdrawal |
| `/tithe prices` | Configure guild prices and the withdrawal policy |
| `/shrine spells 2g` | Mark a missed class spell purchase |
| `/tithe exclude 50s` | Exclude a receipt |
| `/tithe undo` | Reverse the last manual entry once |
| `/tithe reset daily` | Show a confirmation for `daily`, `weekly`, `total` or `all` |
| `/tithe reset confirm` | Start a new tracking period immediately. Clears current earnings and period totals, keeping settings, lifetime donations and history. |
| `/tithe help` | Show command help |
