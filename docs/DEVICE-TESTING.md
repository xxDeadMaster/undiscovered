# Device testing checklist

Install **Undiscovered Dev** (`UNDISCOVERED-dev-unsigned-ipa`). It sits beside the normal app and keeps its own
data. Tap the hammer on Explore to open the developer tools.

## Fog

- [ ] The whole map is fogged at first, and place names stay readable
- [ ] **Zoom to cell**, then **Discover center**: fog fades over one hexagon and the satellite map shows through
- [ ] The opening matches the orange outline exactly
- [ ] **Discover center** again: nothing animates and the count stays the same
- [ ] **Discover region**: all cells fade together, with no lines between them
- [ ] Openings stay on the same streets while panning, zooming, rotating and tilting (two fingers up)
- [ ] The north button appears after rotating or tilting, and straightens the map
- [ ] Hybrid, Satellite and Standard styles all show the fog
- [ ] With Reduce Motion on in iOS Settings, cells open without a fade

## Data

- [ ] "Test data" shows on the map whenever test cells are visible
- [ ] My World, Profile and Achievements stay at zero
- [ ] Turn off **Show test discoveries**: the openings disappear. Turn it on: they return
- [ ] **Mark visited** raises Visited by one and not Discovered
- [ ] Close the app fully and reopen it. Turn on test discoveries: they are still there
- [ ] **Reset test data** closes every opening

## Performance

- [ ] **Add 1,000 cells**, then pan and pinch quickly for 30 seconds
- [ ] **Add 10,000 cells** and repeat. Note your iPhone model and any stutter, blank tiles or heat
- [ ] Zoom from street level to the whole world and back several times

## Location

- [ ] Allow location. The blue dot shows above the fog, and walking does not open it: that is Phase 3

## Normal app

- [ ] Installing over the earlier version keeps your name
- [ ] There is no hammer button
