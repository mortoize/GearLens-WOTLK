# Shared data and memory

InspectData reads gear and talents once through the shared queue. GearLens uses the snapshot to calculate a result tied to its input fingerprint and formula version. A new snapshot, relevant profession report or model version can require a new calculation. Looking up a score does not change the inspect timestamp.

Guild snapshots and eligible results can be saved in InspectData. A group guest's data is temporary, and a displayed outsider's data is limited to the current view. GearLens keeps no second persistent guild database. GRM can show the stored score separately from note GS. PlayerAlias can read the existing score for new chat messages.

GearLens decodes item data on demand and works with bounded caches. Advice and ranking are working data, not saved item history. The packed storage statistic in /ec > InspectData measures archive payload. It does not include all memory used by decoded records, item data or interface frames.
