# Architecture

## Layers

```
Features (views, view models)
   | protocols and plain values only
Core services (tracking, achievements, statistics, location, map)
   | repository protocols
LocalStore (the only code that touches SwiftData)
```

- **Models** are plain `Sendable` structs. Database classes are separate and end in `Record`.
- **`LocalStore`** is one actor implementing every repository. It does all reads and writes one at a time, away
  from the main thread, and undoes a change completely if it fails.
- **`AppDependencies`** is the only place concrete types are chosen. There are no singletons.
- **`TrackingState.resolve`** is the only place tracking status is decided. The UI cannot show "Exploring" unless
  an engine accepted a session.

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

## Connecting Phase 2: fog

1. Implement `GeographicCellIndexing` with H3.
2. Implement `MapOverlayLayer` with the fog overlay and its renderer. It is told when the visible area changes.
3. Call `attach(_:)` on the `MapCoordinator` that `ExploreViewModel` owns (its initializer accepts one).

## Connecting Phase 3: discovery

1. Implement `LocationSampleProviding` for GPS readings and `BackgroundLocationAuthorizing` for Always access.
2. Implement `DiscoveryEngineProtocol`, writing through `DiscoveryRepository` and `JourneyRepository`.
3. Pass it to `AppDependencies.live(store:engine:)`. The session button, status and achievements then work.
4. Listen to `events` to refresh screens while a session runs. Today screens reload when their tab opens.
5. `refreshStats()` reads every cell. Before histories reach tens of thousands, update totals incrementally.
6. A session interrupted by the app closing is not restored yet. Unfinished journeys are stored with their
   status, so the engine can find and resume or complete them.

## Changing the database

Shipped versions must keep their shape. Copy the current records into a frozen `SchemaV1`, add `SchemaV2`, and
add a stage to `DatabaseMigrationPlan`.

Cloud sync can wrap `LocalStore` behind the same protocols. Apple's automatic CloudKit sync does not support
unique attributes, so it would need its own store.
