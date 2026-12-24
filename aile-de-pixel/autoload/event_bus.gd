extends Node
## EventBus : signaux globaux du jeu.

signal level_started(level_id: int)
signal landing_scored(softness: float, stars: int)
signal plane_crashed(cause: String)
