# Architecture

## Layers

```
Features (views, view models)
   | protocols and plain values only
Core services (discovery, map, tracking, achievements, statistics, location)
   | repository protocols
LocalStore (the only code that touches SwiftData)
```

- **Models** are plain `Sendable` structs. Database classes are separate and end in `Record`.
- **`LocalStore`** is one actor implementing every repository. It does all reads and writes one at a time, away
  from the main thread, and undoes a change completely if it fails.
- **`AppDependencies`** is the only place concrete types are chosen. There are no singletons.
- **`TrackingState.resolve`** is the only place tracking status is decided. The UI cannot show "Exploring" unless
  a recorder accepted a session.

## Decisions worth knowing

| Decision | Reason |
| --- | --- |
| `MKMapView`, not SwiftUI's `Map` | `Map` cannot host a custom overlay renderer, which the fog needs |
| Unlock state comes from the unlock date | Two stored fields could contradict each other |
| Stats are recalculated from records, then cached | Totals cannot drift from the real data |
| Only completed journeys count toward totals | An unfinished journey's distance is still changing |
| World Traveler needs two countries | The first country is the one you start in |
| A failed database open shows an error | Falling back to temporary storage would lose data silently |
| Uniqueness instead of database indexes | SwiftData's `#Index` needs iOS 18; unique IDs are already looked up efficiently |

## Discovery and fog

```
DiscoveryEngine  --events-->  MapCoordinator  -->  FogLayer  -->  MapKit tiles
   |        \-- events -->  ExploreViewModel (numbers)
LocalStore
```

- **`DiscoveryEngine`** is an actor holding every stored cell's state in memory. Changes are saved first, then
  announced once per batch. It knows nothing about GPS or maps.
- **`FogLayer`** draws one overlay covering the world. MapKit asks for visible tiles only, off the main thread,
  and caches them. Because drawing uses map coordinates, MapKit keeps the fog aligned by itself.
- **`FogCellIndex`** finds the cells near a tile without scanning all of them. Cells become
  plain squares below 8 points and merged dots below 2, so cost depends on the screen and not on the size of the history.
- **A reveal** opens the permanent fog at once under a temporary overlay that fades. Only that overlay's opacity
  changes per frame. Batches over 500 cells, and devices with Reduce Motion, skip the fade.
- **`DiscoveryConfiguration`** holds every setting: resolution, fog, animation, limits and caches.

Discovered and visited are separate. `visitCount` 0 means discovered. This fits the Phase 1 database unchanged,
so no migration is needed.

### Changing the resolution

Each H3 ID contains its resolution. After a change, stored cells keep opening the fog at their original size. A
small cell inside a discovered large one already counts as discovered. The reverse, a large cell discovered over
stored small ones, would count their shared area twice, so convert stored cells before lowering the resolution.

### Test data

Developer tools compile only with the `DEVELOPER_TOOLS` flag. They write to a second database through a second
engine, and mark each cell `developmentTest`, which statistics ignore. The build fails if the tools reach the
production app.

## Connecting Phase 3: GPS

1. Implement `LocationSampleProviding` for GPS readings and `BackgroundLocationAuthorizing` for Always access.
2. Implement `SessionRecorderProtocol` and pass it to `AppDependencies.live(store:testStore:recorder:)`.
3. For each validated reading, call `engine.grid.cells(along:resolution:)` with the last two positions, then
   `engine.discover(_:type:journeyID:)`, then `markVisited(_:)` where the visit rules are met.
4. The map, animation and Explore numbers update by themselves. Screens in other tabs reload when opened.
5. `refreshStats()` reads every cell. Before histories reach tens of thousands, update totals incrementally.
6. A session interrupted by the app closing is not restored yet. Unfinished journeys are stored with their
   status, so the recorder can find and resume or complete them.

## Changing the database

Shipped versions must keep their shape. Copy the current records into a frozen `SchemaV1`, add `SchemaV2`, and
add a stage to `DatabaseMigrationPlan`.

Cloud sync can wrap `LocalStore` behind the same protocols. Apple's automatic CloudKit sync does not support
unique attributes, so it would need its own store.
