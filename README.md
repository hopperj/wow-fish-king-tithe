# The Fish King's Blood Shrine

*Give as the tide allows.*

A World of Warcraft Forever addon that tracks your gold and guild bank donations. Each character has a private ledger. You choose your own goal, and the shrine never moves gold or posts in guild chat.

**[Download the ZIP](https://github.com/hopperj/wow-tithe/archive/refs/heads/main.zip)** · [Player guide](https://github.com/hopperj/wow-tithe/blob/main/docs/guide.md) · [All commands](https://github.com/hopperj/wow-tithe/blob/main/docs/guide.md#commands)

## Install or update

1. Quit WoW Forever. Download the ZIP above or choose **Code → Download ZIP** on GitHub.
2. Unzip it and open `wow-tithe-main`. Copy **only the `GuildTithe` folder** into `World of Warcraft/_forever_/Interface/AddOns/`. Keep its name and everything inside it. When updating, replace the previous `GuildTithe` folder.
3. At character selection, enable **The Fish King's Blood Shrine** under **AddOns**. Log in and click the **crowned Fish King** on the lower-left edge of your minimap or type **`/tithe`**.

If the addon doesn't appear, check that the folder looks like this. Extra folders such as `wow-tithe-main` or a second `GuildTithe` between `AddOns` and the manifest will prevent WoW from finding it.

```text
World of Warcraft/
└── _forever_/
    └── Interface/
        └── AddOns/
            └── GuildTithe/
                ├── GuildTithe.toc
                ├── Art/
                └── (six Lua files)
```

## Your first offering

Click the Fish King to open or close the shrine. Drag the icon around the minimap if it covers another button. Its position is saved for each character.

Open **Settings** to choose a percentage and compare gross income, net income, and loot plus quests. The default is **10% of gross income**. Class spell costs come out before the percentage applies. Earn 10g and spend 2g learning a class spell, and your goal is 80s.

Deposit gold at the guild bank as usual. A 30s deposit brings that 80s goal down to **50s**. The same gift counts toward your daily, weekly and total goals. Open **Offerings** to see your history.

Turn off **Show goals** to keep just the earnings and donation history. Bank reminders start off, and you can reset any goal without losing a single offering.

![The Shrine showing sample daily, weekly and total figures](https://raw.githubusercontent.com/hopperj/wow-tithe/main/docs/screenshots/overview.png)

## Quick commands

| Command | What it does |
| --- | --- |
| `/shrine` or `/tithe` | Open or close the panel |
| `/shrine offerings` | View donations |
| `/shrine settings` | Change the rate or income basis |
| `/shrine status` | Show your three totals privately |
| `/shrine help` | List common commands |

**Version 0.6.0** targets Forever interface `16001`. The addon has been tested in an emulator. Live game verification is still pending. [Development and testing](https://github.com/hopperj/wow-tithe/blob/main/docs/development.md)
