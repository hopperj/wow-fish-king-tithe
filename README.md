# The Fish King's Blood Shrine

> “I own the sea. You fish by my leave.”

The Fish King demands his tithe. This World of Warcraft Forever addon tracks your earnings, counts gold and items deposited in the guild bank as tribute and shows what the Crown still claims. You set the rate. Each character's ledger stays private, and the shrine never moves gold or items or posts in guild chat.

## Guild price edition · 0.11.0

Install this build on participating characters. Open **Guild prices** or type `/tithe prices`. Communication starts off. Choose **Share** to request and answer prices, even without TSM. Choose **Query** to request prices without replying. Use the same TSM source, normally **DBMarket**. Enter `4306` to check Silk Cloth. Hover over **Saved prices** for each player's latest TSM read.

A character without TSM can answer from saved prices when the original reader goes offline. The original reader and timestamp travel with the price. A newer report can correct a pending entry during its 20-second request window. Older or equal reports leave it alone. The timestamp records when a player read TSM. TSM's underlying data may be older.

**Withdrawals deduct full item value** from your own tribute, even when this increases the amount owed. Choose **Log only** on the pricing page before withdrawing to record future withdrawals without a deduction. Items never change wallet income. Only item IDs and price information are exchanged, along with identifiers and timing for matching requests. No personal balances or transaction records are transmitted. See the [player guide](docs/guide.md) for details.

## Install or update

1. Quit WoW Forever. Extract the matching guild build or use this source tree.
2. Copy the entire `GuildTithe` folder into `World of Warcraft/_forever_/Interface/AddOns/`. When updating, back up your prior folder first.
3. At character selection, enable **The Fish King's Blood Shrine** under **AddOns**. Log in and click the **crowned Fish King** on the lower-left edge of your minimap or type **`/tithe`**.

If the addon doesn't appear, check that the folder looks like this. Extra folders such as `wow-fish-king-tithe-main` or a second `GuildTithe` between `AddOns` and the manifest will prevent WoW from finding it.

```text
World of Warcraft/
└── _forever_/
    └── Interface/
        └── AddOns/
            └── GuildTithe/
                ├── GuildTithe.toc
                ├── Art/
                └── (eight Lua files)
```

## Paying the Fish King

Click the Fish King to open or close the shrine. Drag the icon around the minimap if it covers another button. Its position is saved for each character.

Open **Tithe Settings** to choose a percentage and compare gross income, net income, and loot plus quests. The King's cut starts at **10% of gross income**. Class spell costs come out first. Earn 10g and spend 2g learning a class spell, and the King demands 80s.

Deposit gold at the guild bank as usual. A 30s deposit brings the tithe down to **50s**. Each payment counts toward the daily, weekly and total figures in **The King's Ledger**. Open **Blood Offerings** to see your history.

**The King takes flasks, too.** A flask worth 1g pays off 1g of tithe. A stack of five pays off 5g. Click an item in **Blood Offerings** to edit its price. Saved prices take priority over local TSM, an enabled guild lookup, Auctionator and vendor prices.

For a quieter shrine, turn off **Show tithe owed**. Bank reminders start off, and you can reset any tithe without losing your payment history.

![The King's Ledger showing sample daily, weekly and total figures](https://raw.githubusercontent.com/hopperj/wow-fish-king-tithe/main/docs/screenshots/overview.png)

## Who is the Fish King?

**Fish King. King of all Fish, crustaceans, and invertebrates. Lord of the ocean, the sea, and the lake. First of his name.**

At his coronation, the moon surrendered the tides. A million crabs struck their claws against the seabed, and the bells of every drowned city rang.

Open **The Fish King** tab or type `/shrine king` to learn [what happened to Saltbell](https://github.com/hopperj/wow-fish-king-tithe/blob/main/docs/addon-description.md#who-is-the-fish-king) when the city paid one copper short.

## Quick commands

| Command | What it does |
| --- | --- |
| `/shrine` or `/tithe` | Open or close the panel |
| `/shrine offerings` | View donations |
| `/shrine settings` | Change the rate or income basis |
| `/shrine king` | Read the Fish King's full title and the fate of Saltbell |
| `/shrine status` | Show your three totals privately |
| `/shrine help` | List common commands |

**Version 0.9.0** targets Forever interface `16001`. The addon has been tested in an emulator. Live game verification is still pending. [Development and testing](https://github.com/hopperj/wow-fish-king-tithe/blob/main/docs/development.md)
