class_name RestockActivity
extends BinsActivity

## "Let's put these away." (docs/specs/M3-4.md): a delivery crate, two or three
## shelves with picture tags, one thing at a time. Trains the `sort` skill.


func id() -> String: return "restock"
func skill() -> String: return "sort"
func job_name() -> String: return "restock"
func line() -> String: return "activity_restock"
func done_line() -> String: return "done_restock"
func picture() -> String: return "card_restock"
func host() -> String: return "shopkeeper"
