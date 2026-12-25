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

The shrine checks your saved price for that item first. Otherwise it uses the last price available from Auctionator, then the vendor sell price. Auctionator is optional. If neither price is available, the offering appears with **Set price** and earns credit when you price it.

1. Open **Blood Offerings** with `/tithe offerings`. Hover over an item for the price source and value per unit.
2. Click the item, enter the price of **one** unit, such as `1g`, and choose **Save price**. The shrine recalculates that gift and remembers the price for future deposits of the same item on this character. Other past gifts keep their recorded prices.
3. Choose **Use auto** to forget the saved price and recalculate the selected gift automatically. Enter `0c` and save to skip a single gift while keeping your saved price.

![Setting the price per flask for a stack of four](screenshots/appraisal.png)

The shrine matches items leaving your bags with items entering the open bank tab. Switching tabs or closing the bank immediately can cause a missed entry. Unrelated changes to the same item at the same time can also look like a deposit. Check your history first. For a missing item deposit, use `/tithe item 4g` to credit the **whole stack** at the time of the correction. Use `/tithe undo` to reverse that manual entry. To change a recorded item's price, click its row again.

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
| `/shrine spells 2g` | Mark a missed class spell purchase |
| `/tithe exclude 50s` | Exclude a receipt |
| `/tithe undo` | Reverse the last manual entry once |
| `/tithe reset daily` | Show a confirmation for `daily`, `weekly`, `total` or `all` |
| `/tithe reset confirm` | Start a new tracking period immediately. Clears current earnings and period totals, keeping settings, lifetime donations and history. |
| `/tithe help` | Show command help |
