# Changelog

## 1.0.7

- With a current NoRushFlow, the report window uses its new Inter font, which includes Cyrillic, also on Russian clients.

## 1.0.6

- With NoRushFlow loaded, the report window now follows the design of its menus: Aurora, Aurora Dark or Gold on Retail, and the standard Blizzard look on Forever. Without NoRushFlow it keeps its own look.

## 1.0.5

- Use the Aurora / Aurora Dark look and the Barlow font when NoRushFlow is loaded.
- Added the Retail interface 12.1.7 (120107) alongside 12.1.5.

## 1.0.4

- Capture handled Lua errors explicitly reported by cooperating addons, including AzerothBuddyUI layout import failures.
- Save these errors with their source and stack trace using the existing redaction, counting, and report history.

## 1.0.3

- Update development and release documentation. Error capture behavior is unchanged.

## 1.0.2

- Record blocked and forbidden interface actions in diagnostic reports, including the addon and requested function when provided by WoW.
- Count repeated blocks and capture them independently of the Lua error handler and Blizzard error popups.

## 1.0.1

- Avoid redrawing the error counter when its value has not changed; error capture and occurrence counts are unchanged.
- Add Wago project metadata and CurseForge package configuration, with stronger release package validation.

## 1.0.0

- Added standalone Lua error capture for WoW Retail and WoW Forever.
- Added local storage for up to 50 distinct errors with stack traces and occurrence counts.
- Added the `/br` window for creating, copying, and clearing diagnostic reports.
- Added a draggable minimap button that opens the report window, remembers its position, and turns red while errors are saved.
- Fixed a font argument that could interrupt window creation in Retail and Forever.
- Included client and addon versions and addon enablement in the report.
- Added English and German interface text.
