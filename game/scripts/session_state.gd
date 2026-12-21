class_name SessionState
extends RefCounted

## Tiny carry-between-scenes holder. Scene changes drop all instance state, so
## the coins earned (shop → closing) and which shop is open (title → shop, and
## the next title, which picks a different one) ride here as statics. Kept deliberately minimal — v1
## saves nothing to disk (see docs/DESIGN.md: no saved progress).

static var last_till: int = 0
## A theme id from data/themes.json; "" until the title has picked one.
static var theme_id: String = ""
