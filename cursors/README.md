# Material Design Rounded Dark Cursors
# Author: Arteffect10520 (DeviantArt: https://www.deviantart.com/artefact10520/art/Material-Design-Rounded-Dark-Cursors-966666334)
#
# These cursor binaries are NOT redistributed in this repository because their
# redistribution license is unclear. Install them yourself, then apply the
# scheme with the steps below.

## 1. Download

Download the "Material Design Rounded Dark Cursors" pack from the author's
DeviantArt page (search: "Material Design Rounded Dark Cursors Arteffect10520"),
or from any mirror you trust.

## 2. Install

1. Extract the pack.
2. Copy the cursor folder to:
   C:\Windows\Material Design Rounded Dark Cursors
3. Open Settings > Bluetooth & devices > Mouse > Additional mouse settings.
4. Go to the "Pointers" tab, choose "Browse...", and select the `.cur` / `.ani`
   files below (or pick the included "Install.inf" and choose the scheme).

## 3. Tint mapping used by this rice

| Windows role   | File            |
| -------------- | --------------- |
| Normal Select  | pointer.cur     |
| Help Select    | help.cur        |
| Working/Busy   | busy.ani        |
| Working background | working.ani |
| Precision      | precision.cur   |
| Text Select    | beam.cur        |
| Handwriting    | handwriting.cur |
| Unavailable    | unavailable.cur |
| Vertical Resize| vert.cur        |
| Horizontal Resize | horz.cur     |
| Diagonal Resize 1 | dgn1.cur     |
| Diagonal Resize 2 | dgn2.cur     |
| Move           | move.cur        |
| Alternate Select | alternate.cur |
| Link Select    | link.cur        |
| Pin            | pin.cur         |
| Person         | person.cur      |

## 4. Apply via .reg (optional)

After copying the files, save the block below as `cursors.reg` and run it, then
log out and back in:

```
Windows Registry Editor Version 5.00

[HKEY_CURRENT_USER\Control Panel\Cursors]
"Scheme"="Material Design Rounded Dark Cursors"
"Arrow"="C:\\Windows\\Material Design Rounded Dark Cursors\\pointer.cur"
"Help"="C:\\Windows\\Material Design Rounded Dark Cursors\\help.cur"
"AppStarting"="C:\\Windows\\Material Design Rounded Dark Cursors\\working.ani"
"Wait"="C:\\Windows\\Material Design Rounded Dark Cursors\\busy.ani"
"Crosshair"="C:\\Windows\\Material Design Rounded Dark Cursors\\precision.cur"
"IBeam"="C:\\Windows\\Material Design Rounded Dark Cursors\\beam.cur"
"NWPen"="C:\\Windows\\Material Design Rounded Dark Cursors\\handwriting.cur"
"No"="C:\\Windows\\Material Design Rounded Dark Cursors\\unavailable.cur"
"SizeAll"="C:\\Windows\\Material Design Rounded Dark Cursors\\move.cur"
"SizeNS"="C:\\Windows\\Material Design Rounded Dark Cursors\\vert.cur"
"SizeWE"="C:\\Windows\\Material Design Rounded Dark Cursors\\horz.cur"
"SizeNWSE"="C:\\Windows\\Material Design Rounded Dark Cursors\\dgn1.cur"
"SizeNESW"="C:\\Windows\\Material Design Rounded Dark Cursors\\dgn2.cur"
"UpArrow"="C:\\Windows\\Material Design Rounded Dark Cursors\\alternate.cur"
"Hand"="C:\\Windows\\Material Design Rounded Dark Cursors\\link.cur"
"Pin"="C:\\Windows\\Material Design Rounded Dark Cursors\\pin.cur"
"Person"="C:\\Windows\\Material Design Rounded Dark Cursors\\person.cur"
```
