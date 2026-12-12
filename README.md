# StuperTranslate

Understand Spanish speakers in your group in WoW Forever. A rough English translation appears right under each Spanish message, and you can reply in Spanish with one command.

WoW addons can't use the internet, so this uses its own dictionary of everyday and gamer Spanish: about 2,800 words, 31,000 verb forms and 570 common phrases, including slang like `q`, `xq`, `tmb`, `porfa`, `ntp` and `jaja`. It also catches common misspellings, so `cervesa`, `me lammo Sam` or `nesesito aiuda` still come through as "beer", "my name is Sam" and "I need help". People's names are left alone. The translations are rough but quick. When one isn't clear, use **Copy** and paste the message into Google Translate.

It knows **Mexican slang** too: `qué onda`, `wey`, `carnal`, `chido`, `qué padre`, `neta`, `no mames`, `aguas`, `sale`, `ni modo`, `al rato`, `de volada`, `ahorita`, `chela`, `lana`, `me vale`, `te rifaste`, `ponte las pilas` and a few hundred more. They're in `Slang.lua`, which is easy to add to.

## What it looks like

```
[Party] [Juan Perez]: necesitamos un tanque para la mazmorra
   » we need a tank for the dungeon
[Party] [Maria Lopez]: esperen que no tengo mana
   » wait that I'm out of mana
```

It translates party, raid, instance, guild, whispers and /say. Messages already in English are left alone.

## Commands

| Command | What it does |
|---|---|
| `/tr` | Opens the **Translator window**: recent Spanish messages with their translations and a **Copy** button each, plus a box to translate anything you type, either way. English typed there gets a **Send** button. |
| `/tr <text>` | Translates Spanish to English, or English to Spanish, just for you. |
| `/es <english>` | Posts a Spanish version to your instance, raid or party chat, or /say when you're solo. Example: `/es wait for me, one sec` posts `espérenme, un segundo`. |
| `/esg <english>` | Posts the Spanish version to guild chat. |
| `/esp <english>` | Previews the Spanish version without sending it. |
| `/tr copy` | Opens the last Spanish message ready to copy with Ctrl+C. |
| `/tr on` / `/tr off` | Turns the translations under chat messages on or off. |
| `/tr channels` | Also translates General, Trade and LFG. Off by default. |
| `/tr mine` | Also translates your own messages. Off by default. |

It's also in **AddonHub**.

## Good to know

- **Replies are built with real Spanish grammar**: verbs are conjugated for who's doing them, nouns get the right el/la and adjectives match, so `/es hi my name is tim` posts "hola me llamo tim" and `/es can someone summon me?` posts "¿Alguien puede invocarme?". Short, plain English still works best.
- Messages it only partly understands (under half the words) aren't translated, so you don't get nonsense. Use `/tr copy` for those.
- In instances and combat, the game sometimes hides chat text from addons. Those messages can't be translated until combat ends.

## Install

Put the `StuperTranslate` folder in:
```
World of Warcraft\_forever_\Interface\AddOns
```
then **fully restart the game** (a `/reload` isn't enough for a new addon).
