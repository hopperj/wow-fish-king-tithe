# How the addon works

The [artwork notes](artwork/README.md) live outside the install folder. The ZIP includes three [WoW TGA textures](https://warcraft.wiki.gg/wiki/TGA_files) in `GuildTithe/Art`.

[GuildTithe.toc](../GuildTithe/GuildTithe.toc) targets Forever interface `16001` and declares [per-character saved variables](https://warcraft.wiki.gg/wiki/Saved_Variables). [GuildTithe.lua](../GuildTithe/GuildTithe.lua) reads the initial [wallet balance](https://warcraft.wiki.gg/wiki/GetMoney) at login. [PLAYER_MONEY](https://warcraft.wiki.gg/wiki/PLAYER_MONEY) reports a change without an amount or source. Comparing balances can miss offsetting transactions in the same update.

[Ledger.lua](../GuildTithe/Ledger.lua) maintains separate counters and goal baselines. It uses the server's [daily](https://warcraft.wiki.gg/wiki/API%3AC_DateAndTime.GetSecondsUntilDailyReset) and [weekly](https://warcraft.wiki.gg/wiki/API%3AC_DateAndTime.GetSecondsUntilWeeklyReset) schedules. [Loot.lua](../GuildTithe/Loot.lua) reads localized [coin loot messages](https://warcraft.wiki.gg/wiki/CHAT_MSG_MONEY). Unrecognized messages can undercount loot. [Quest rewards](https://warcraft.wiki.gg/wiki/QUEST_TURNED_IN) come directly from the quest event.

[Transactions.lua](../GuildTithe/Transactions.lua) uses [secure post-hooks](https://warcraft.wiki.gg/wiki/API%3Ahooksecurefunc) on `DepositGuildBankMoney` and `BuyTrainerService`. It matches each request to a wallet debit in the same frame or within five seconds while the bank or trainer stays open. A `WithdrawGuildBankMoney` hook cancels a matching wallet gain in the same frame or on the next balance change within five seconds of the request. No withdrawal amount goes into saved data. Delayed or mixed transactions and custom interfaces that bypass the hooks can be missed.

[Items.lua](../GuildTithe/Items.lua) matches a decrease in carried bags to an increase of the same item in the open guild bank tab within one second. Either update can arrive first. Reverse changes clear pending matches. Switching tabs, closing the bank or reading an incomplete inventory resets the baseline. Concurrent changes to the same item can mask a deposit or cause a false match.

Prices are per unit in copper. Custom overrides precede local TSM. Missing quotes can fall back to a cached guild quote or a pending query with a provisional Auctionator or vendor price. A matched reply reprices the existing entries and respects period serials and later manual edits. Both `paid` and `itemPaid` include item donations, so only gold donations offset wallet expenses.

On upgrade, [Ledger.lua](../GuildTithe/Ledger.lua) removes 0.11.0 withdrawal rows and corrects lifetime, period and goal balances once. Automatic entries have sequence numbers. Older manual adjustments lack these markers, so the upgrade uses the saved balance and item sequence at each boundary. If several manual entries cancel out exactly at a reset, the shortest matching history is used to avoid giving credit twice.

[GuildPrices.lua](../GuildTithe/GuildPrices.lua) sends `1|Q/P|project.realm.faction|serverTime|token|itemID|M/B/R|copper` under `FishTitheP1` on GUILD. Q has zero copper. P uses the original TSM read time. H, the historical response, uses the dispatch time in the header and appends `|originalReadTime|originalReader`. Older clients ignore H. The message age check applies to the header. A historical read must be positive and no later than dispatch. Direct reports derive their origin from WoW. Historical attribution is self-reported and can be incorrect. No personal overrides, transfer amounts or ledger fields are published.

A Share peer prefers local TSM and delays historical replies to allow live responses first. It only sends in response to a Q. A matching token is required for automatic repricing. Matching replies compete by original read time over 20 seconds. Each repricing uses the existing ledger serial. Queue capacity is 30, with at most one dispatch per second. Per-character `GuildTitheDB.pricing.reports` stores the latest observation per original reader partitioned by guild, project, realm, faction, source and item. The book is bounded to 1,000 keys and 32 readers per key. Session state is cleared on mode, source and guild changes.

[Training.lua](../GuildTithe/Training.lua) checks the [trainer type](https://warcraft.wiki.gg/wiki/API%3AC_Trainer.GetTrainerType) and [price](https://warcraft.wiki.gg/wiki/API_GetTrainerServiceCost). It looks for a class tab in the player's [spellbook](https://warcraft.wiki.gg/wiki/API%3AC_SpellBook.FindSpellBookSlotForSpell) or a matching trainer category. For newly learned spells it can also match a [spell learned event](https://warcraft.wiki.gg/wiki/LEARNED_SPELL_IN_SKILL_LINE). Unrecognized purchases stay in **Other costs**.

## Testing

Run `lua5.1 tests/ledger.lua`, `lua5.1 tests/guild-prices.lua` and `lua5.1 tests/guild-ui.lua` separately from the repository root. The latter two simulate clients and UI calls. With wowlua, Python 3 and Forever installed, run `sh tests/run-forever.sh` for the original game UI tests. Also verify the two-player flow described in the guide on live clients.

For a live check, compare **Tithe Settings** before and after learning a class spell. **Class spells** should increase by the price, **Other costs** should stay the same and all three income figures should fall by that price. Your next bank deposit should appear once in **Blood Offerings** and reduce each outstanding tithe. Run `/reload` and verify that the same entry and totals remain.

For items, deposit one flask into a loaded tab, set its price to 1g, then deposit a stack of three. Expect two entries worth a combined 4g. Confirm that net income stays unchanged, moving a stack between slots adds no credit and the saved price survives `/reload`. Repeat with **Use auto** and check the price source. Take one flask out and confirm no new entry, guild price query or change in tribute.

## Packaging

Work from a clone to include the tests and source artwork. Only `GuildTithe/` goes into WoW. Keep its directory name, manifest name and texture paths in sync.

The repository ZIP uses [archive rules](../.gitattributes) to omit development files. To package the addon alone from a committed version, run the following command at the repository root.

```sh
git archive --format=zip --output=GuildTithe.zip HEAD GuildTithe
```

Extract the archive into an empty directory. Check that `GuildTithe/GuildTithe.toc` sits directly inside the addon folder and that every Lua file listed in the manifest and all three textures are present.
