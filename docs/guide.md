# Using the Blood Shrine

[Installation](../README.md#install-or-update) · [Income](#how-income-works) · [Commands](#commands)

Click the **crowned Fish King** on the minimap to open or close the panel. The icon starts on the lower-left edge. Drag it around the rim to choose a spot for this character. Your choice survives goal resets and new tracking periods.

You can also type `/shrine` or `/tithe`. Drag the panel to move it or press Escape to close it.

![The Shrine with sample daily, weekly and total figures](screenshots/overview.png)

## Play at your own pace

- **Show goals** hides or reveals how much is left toward your goal. Turn it off to see [earnings and donations only](screenshots/quiet.png). You can bring goals back at any time.
- **Bank reminders** start off. If you turn them on, opening the guild bank shows a private summary of your total goal. Hiding goals also silences reminders.
- **Settings** lets you choose your own rate and [compare three income sources](screenshots/settings.png). The starting rate is 10% of gross income. Enter any rate from 0 to 100 with up to two decimal places. At 0%, the addon tracks gifts without setting a target.

## Your contributions

**The Shrine** shows what you've earned and offered in each period. **To goal** is the amount left for that period. One gift counts toward every active period, so there's no need to add the three figures together.

| Period | What it covers |
| --- | --- |
| Daily | Since WoW's most recent daily reset |
| Weekly | Since WoW's most recent weekly reset |
| Total | Since tracking began or you started a new tracking period |

For example, in the preview, the character earned 38g 65s in net income today. At 10%, the daily goal is 3g 86s 50c. Giving 1g leaves **2g 86s 50c** toward that goal. The same gift also reduces the weekly and total balances by 1g. Extra donations carry forward within each active goal.

**Start fresh whenever you like.** Click **Reset** beside a period, then confirm. Its goal starts at zero and uses only new income and donations from that point, including when you change your rate or income basis. This also restarts any extra credit for that goal. The other goals, earnings, donation totals and history stay intact. **Reset all goals** does the same for all three at once.

## Offerings

![Donation history with simulated bank deposits](screenshots/donations.png)

Open **Offerings** for the lifetime total and a list of gifts, newest first. Use **Older** and **Newer** to browse. Each entry shows its local date, time, amount and source. Upgrading from Guild Tithe 0.3 preserves your history and goals. Versions before 0.3 saved only a combined donation amount, shown as **Previous total**.

Deposit gold normally through the bank dialog or drag coins into the guild bank. Leave it open until the private receipt appears. Only your own gold deposits count. The addon does not import past bank logs or assign a gold value to items.

If a gift is missing, check **Offerings** before adding it with `/tithe paid 2g 5s`. This records a manual entry at the time of the correction. It can reclassify up to the amount in **Other costs**. During the bank visit the addon blocks manual entries matching a pending or automatically counted deposit.

## How income works

**Class spell training comes out of earnings before your rate applies.** Earn 10g and spend 2g learning a class spell, and the shrine uses 8g. At 10%, that gives you a goal of **80s**. A 30s bank offering brings the remaining goal to **50s**.

| Basis | What counts |
| --- | --- |
| Gross income | All money received, minus excluded transfers and class spell costs |
| Net income | Gross income minus **Other costs**. Class spells are already deducted. Guild bank offerings reduce the goal separately. |
| Loot + quests | Your share of looted coins plus quest cash rewards, minus class spell costs |

Open [Settings](screenshots/settings.png) to check **Class spells**. The shrine automatically recognizes class spells and rank upgrades bought from a trainer. Riding, profession training and pet skills stay outside this category. Leave the trainer open until your money and spellbook update.

If a spell was missed, enter its price and click **Mark spell cost**, or type `/shrine spells 2g`. This moves the amount from **Other costs** to **Class spells** and leaves net income unchanged. Each period can only use spending recorded in that period. Older versions saved spending without identifying spell purchases, so past costs need a manual correction.

Gifts, alt transfers, refunds and withdrawals can look like income. On **Settings**, enter an amount like `2g 5s` and click **Exclude transfer** to remove it from gross and net income. **Undo edit** reverses the latest manual correction or exclusion and preserves automatic deposits.

The addon rounds down to whole copper on the running target, so small rewards add up. A loss or extra donation leaves zero remaining. Changing the rate applies it to income since the start of each goal.

## Commands

All commands work with either `/shrine` or `/tithe`.

| Command | Action |
| --- | --- |
| `/shrine` | Open or close the panel |
| `/shrine offerings` | Open the offering history |
| `/tithe donations` or `/tithe settings` | Open that tab |
| `/tithe status` | Show all three periods privately |
| `/tithe daily`, `/tithe weekly`, `/tithe total` | Show one period |
| `/tithe goals off`, `/tithe reminders off` | Hide goals or silence reminders. Use `on` to restore. |
| `/tithe rate 7.5` | Set a personal rate of 7.5% |
| `/tithe basis net` | Select `gross`, `net` or `loot` |
| `/tithe paid 2g 5s` | Correct a missed donation |
| `/shrine spells 2g` | Mark a missed class spell purchase |
| `/tithe exclude 50s` | Exclude a receipt |
| `/tithe undo` | Reverse the last manual entry once |
| `/tithe reset daily` | Show a confirmation for `daily`, `weekly`, `total` or `all` |
| `/tithe reset confirm` | Start a new tracking period immediately. Clears current earnings and period totals, keeping settings, lifetime donations and history. |
| `/tithe help` | Show command help |
