# Host loss fails the level; no host migration

One phone is the authoritative Host. If it drops (battery, crash, backgrounding), the Level fails for everyone and restarts from the last Checkpoint, using the Checkpoint state mirrored to every client; any phone may become Host for the restart. We rejected live host migration because it is large, bug-prone work, and Breathers already give natural, cheap recovery points.
